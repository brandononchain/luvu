import Foundation
import Combine
import Supabase
import LuvuCore

@MainActor
final class SessionStore: ObservableObject {
    enum Phase: Equatable {
        case loading
        case signedOut
        case needsPairing
        case ready
    }

    @Published var phase: Phase = .loading
    @Published var householdID: UUID?
    @Published var partnerName = "your person"
    @Published var items: [SharedItem] = []
    @Published var proposals: [SharedItemProposal] = []
    @Published var isWorking = false
    @Published var errorMessage: String?
    @Published var noticeMessage: String?
    @Published var deepLinkedItemID: UUID?
    @Published var deepLinkedPlanID: UUID?
    @Published var sharedLifeRevision = 0
    @Published var needsNewPassword = false

    private let supabase = SupabaseProvider.client
    private let memoryEngine = MemoryEngineService()
    private let temporalIntelligence = TemporalIntelligenceService()
    private var itemRealtimeTask: Task<Void, Never>?
    private var memberRealtimeTask: Task<Void, Never>?
    private var sharedLifeRealtimeTask: Task<Void, Never>?
    private var authTask: Task<Void, Never>?
    private var realtimeHouseholdID: UUID?

    func bootstrap() async {
        guard authTask == nil else { return }

        authTask = Task { [weak self] in
            guard let self else { return }
            for await (_, authSession) in await supabase.auth.authStateChanges {
                await self.handleAuthSession(authSession)
            }
        }

        if let current = supabase.auth.currentSession {
            await handleAuthSession(current)
        } else {
            phase = .signedOut
        }
    }

    func signIn(email: String, password: String) async {
        errorMessage = nil
        noticeMessage = nil

        await perform {
            try await supabase.auth.signIn(email: email, password: password)
        }
    }

    enum SignUpOutcome {
        case signedIn
        case needsEmailConfirmation
        case alreadyRegistered
        case failed
    }

    @discardableResult
    func signUp(email: String, password: String) async -> SignUpOutcome {
        errorMessage = nil
        noticeMessage = nil

        var outcome: SignUpOutcome = .failed

        await perform {
            let response = try await supabase.auth.signUp(
                email: email,
                password: password,
                redirectTo: Self.authCallbackURL
            )

            switch response {
            case .session:
                outcome = .signedIn
            case .user(let user):
                // Supabase answers a sign-up for an existing email with a
                // user that has no identities and sends no email.
                outcome = (user.identities ?? []).isEmpty
                    ? .alreadyRegistered
                    : .needsEmailConfirmation
            }
        }

        switch outcome {
        case .needsEmailConfirmation:
            noticeMessage = "Check your email and tap the confirmation link on this iPhone — it’ll bring you right back into luvu."
        case .alreadyRegistered:
            noticeMessage = "That email already has a luvu account. Sign in instead, or tap “Forgot password?” to reset it."
        case .signedIn, .failed:
            break
        }

        return outcome
    }

    /// Where Supabase email links (confirm sign-up, reset password) send people.
    /// Must be in Supabase Auth → URL Configuration → Redirect URLs.
    static let authCallbackURL = URL(string: "luvu://auth-callback")!
    private static let pendingRecoveryKey = "luvu.pendingPasswordRecovery"

    /// Emails a password-reset link that opens luvu on this iPhone.
    func sendPasswordReset(email: String) async -> Bool {
        errorMessage = nil
        noticeMessage = nil

        var sent = false
        await perform {
            try await supabase.auth.resetPasswordForEmail(
                email,
                redirectTo: Self.authCallbackURL
            )
            sent = true
        }

        if sent {
            UserDefaults.standard.set(true, forKey: Self.pendingRecoveryKey)
        }
        return sent
    }

    /// Sets a new password for the signed-in (recovering) user.
    func setNewPassword(_ newPassword: String) async -> Bool {
        errorMessage = nil
        var updated = false

        await perform {
            _ = try await supabase.auth.update(
                user: UserAttributes(password: newPassword)
            )
            updated = true
        }

        if updated {
            needsNewPassword = false
            noticeMessage = "Your password is updated. You’re signed in."
        }
        return updated
    }

    private func handleAuthCallback(_ url: URL) async {
        do {
            _ = try await supabase.auth.session(from: url)

            if UserDefaults.standard.bool(forKey: Self.pendingRecoveryKey) {
                UserDefaults.standard.removeObject(forKey: Self.pendingRecoveryKey)
                needsNewPassword = true
            }
        } catch {
            errorMessage = "That link has expired or was opened on a different device. Request a new one from luvu on this iPhone."
        }
    }

    func signInWithApple(idToken: String, nonce: String) async {
        errorMessage = nil
        noticeMessage = nil

        await perform {
            _ = try await supabase.auth.signInWithIdToken(
                credentials: OpenIDConnectCredentials(
                    provider: .apple,
                    idToken: idToken,
                    nonce: nonce
                )
            )
        }
    }

    func signOut() async {
        await perform {
            try await supabase.auth.signOut()
            reset()
            phase = .signedOut
        }
    }

    func leaveHousehold() async {
        await perform {
            try await supabase.rpc("leave_household").execute()
            stopRealtime()
            householdID = nil
            items = []
            proposals = []
            partnerName = "your person"
            SharedSessionBridge.clear()
            phase = .needsPairing
        }
    }

    func deleteAccount() async {
        await perform {
            let _: DeleteAccountResponse = try await supabase.functions.invoke(
                "delete-account"
            )
            try? await supabase.auth.signOut()
            reset()
            phase = .signedOut
        }
    }

    func createHousehold(displayName: String) async -> HouseholdInviteRow? {
        await withResult {
            let rows: [HouseholdInviteRow] = try await supabase
                .rpc("create_household_with_invite", params: ["display_name": displayName])
                .execute()
                .value

            guard let invite = rows.first else {
                throw LuvuError.missingInvite
            }

            householdID = invite.householdID
            phase = .needsPairing
            startRealtime(householdID: invite.householdID)
            syncSharedSession()
            return invite
        }
    }

    func currentOrCreateInvite() async -> HouseholdInviteRow? {
        guard householdID != nil else { return nil }

        return await withResult {
            let rows: [HouseholdInviteRow] = try await supabase
                .rpc("get_or_create_household_invite")
                .execute()
                .value

            guard let invite = rows.first else {
                throw LuvuError.missingInvite
            }

            return invite
        }
    }

    func acceptInvite(code: String, displayName: String) async {
        await perform {
            let id: UUID = try await supabase
                .rpc(
                    "accept_household_invite",
                    params: [
                        "invite_code": code.uppercased(),
                        "display_name": displayName
                    ]
                )
                .execute()
                .value

            householdID = id
            try await refreshHousehold()
        }
    }

    func extract(_ text: String) async {
        guard let householdID else { return }
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

        await perform {
            let response: ExtractionResponse = try await supabase.functions.invoke(
                "extract-shared-items",
                options: FunctionInvokeOptions(
                    body: ExtractionRequest(
                        householdID: householdID,
                        sourceText: clean,
                        timeZone: TimeZone.current.identifier
                    )
                )
            )
            proposals = response.proposals
        }
    }

    func confirm(_ proposal: SharedItemProposal) async {
        guard
            let householdID,
            let userID = supabase.auth.currentUser?.id,
            let kind = proposal.kind.value,
            let title = proposal.title.value
        else { return }

        let item = SharedItem(
            householdID: householdID,
            kind: kind,
            title: title,
            assignee: proposal.assignee.value ?? .unassigned,
            dueAt: proposal.dueAt.value,
            startsAt: proposal.startsAt.value,
            locationName: proposal.locationName.value,
            createdBy: userID
        )

        await perform {
            let partnerID = try await fetchPartner()?.userID
            let record = SharedItemWriteRecord(
                item: item,
                currentUserID: userID,
                partnerUserID: partnerID
            )

            let created: SharedItemRecord = try await supabase
                .from("shared_items")
                .insert(record)
                .select()
                .single()
                .execute()
                .value

            replace(created.domain(currentUserID: userID))

            if kind == .plan {
                let plan = Plan(
                    householdID: householdID,
                    title: title,
                    notes: proposal.sourceText,
                    startsAt: proposal.startsAt.value ?? proposal.dueAt.value,
                    locationName: proposal.locationName.value,
                    createdBy: userID
                )

                try await supabase
                    .from("plans")
                    .insert(plan)
                    .execute()

                try? await memoryEngine.indexPlan(plan)

                try await supabase
                    .from("shared_items")
                    .update(
                        SharedItemPlanLinkPatch(
                            planID: plan.id
                        )
                    )
                    .eq("id", value: created.id.uuidString)
                    .execute()
            }

            if kind == .remember {
                let memory = SharedMemory(
                    householdID: householdID,
                    kind: .fact,
                    key: title,
                    value: proposal.sourceText,
                    visibility: .shared,
                    sourceLabel: "Captured and confirmed in luvu",
                    confidence: proposal.title.confidence,
                    createdBy: userID
                )
                let savedMemory: SharedMemory = try await supabase
                    .from("shared_memories")
                    .insert(memory)
                    .select()
                    .single()
                    .execute()
                    .value

                try? await memoryEngine.indexExplicitMemory(savedMemory)
            }

            proposals.removeAll { $0.id == proposal.id }
        }
    }

    func complete(_ item: SharedItem) async {
        guard let userID = supabase.auth.currentUser?.id else { return }

        isWorking = true
        defer { isWorking = false }

        do {
            let patch = SharedItemCompletionPatch(
                status: .completed,
                completedAt: .now
            )

            let updated: SharedItemRecord = try await supabase
                .from("shared_items")
                .update(patch)
                .eq("id", value: item.id.uuidString)
                .select()
                .single()
                .execute()
                .value

            replace(updated.domain(currentUserID: userID))

            _ = try? await memoryEngine.distill(
                householdID: item.householdID,
                sourceType: "shared_item",
                sourceID: item.id,
                sourceText: [
                    "Completed shared item.",
                    "Kind: \(item.kind.rawValue).",
                    "Title: \(item.title).",
                    item.locationName.map { "Location: \($0)." }
                ]
                .compactMap { $0 }
                .joined(separator: " ")
            )

            await temporalIntelligence.observe(item: item)
        } catch {
            if let payload = try? JSONEncoder().encode(item.id) {
                try? await OfflineMutationQueue.shared.enqueue(
                    PendingMutation(
                        operation: .completeSharedItem,
                        resourceID: item.id,
                        payload: payload
                    )
                )
            }

            var optimistic = item
            optimistic.status = .completed
            optimistic.updatedAt = .now
            replace(optimistic)
            errorMessage = "Saved offline. luvu will sync this when you're connected again."
        }
    }

    func refreshHousehold() async throws {
        guard let userID = supabase.auth.currentUser?.id else {
            reset()
            phase = .signedOut
            return
        }

        let current: UUID? = try await supabase
            .rpc("current_household_id")
            .execute()
            .value

        guard let current else {
            householdID = nil
            items = []
            partnerName = "your person"
            phase = .needsPairing
            stopRealtime()
            SharedSessionBridge.clear()
            return
        }

        householdID = current
        await replayOfflineMutations()

        let rows: [SharedItemRecord] = try await supabase
            .from("shared_items")
            .select()
            .eq("household_id", value: current.uuidString)
            .order("updated_at", ascending: false)
            .execute()
            .value

        items = rows.map { $0.domain(currentUserID: userID) }

        if let partner = try await fetchPartner() {
            partnerName = partner.displayName
            phase = .ready
        } else {
            partnerName = "your person"
            phase = .needsPairing
        }

        syncSharedSession()
        startRealtime(householdID: current)
    }

    func handle(url: URL) {
        if url.scheme == Self.authCallbackURL.scheme, url.host == Self.authCallbackURL.host {
            Task { await handleAuthCallback(url) }
            return
        }

        guard let link = LuvuDeepLink(url: url) else { return }
        switch link {
        case .sharedItem(let id):
            deepLinkedItemID = id
        case .plan(let id):
            deepLinkedPlanID = id
        case .capture:
            break
        }
    }

    private func replayOfflineMutations() async {
        let pending = await OfflineMutationQueue.shared.all()

        for mutation in pending where mutation.attempts < 5 {
            do {
                switch mutation.operation {
                case .completeSharedItem:
                    let itemID = try JSONDecoder().decode(UUID.self, from: mutation.payload)
                    try await supabase
                        .from("shared_items")
                        .update(
                            SharedItemCompletionPatch(
                                status: .completed,
                                completedAt: .now
                            )
                        )
                        .eq("id", value: itemID.uuidString)
                        .execute()

                    if let householdID,
                       let userID = supabase.auth.currentUser?.id {
                        try? await supabase
                            .from("mutation_receipts")
                            .upsert(
                                MutationReceiptRecord(
                                    idempotencyKey: mutation.id,
                                    householdID: householdID,
                                    userID: userID,
                                    operation: mutation.operation.rawValue,
                                    resourceID: itemID
                                ),
                                onConflict: "idempotency_key"
                            )
                            .execute()
                    }

                    try await OfflineMutationQueue.shared.acknowledge(mutation.id)

                case .createMoment, .createMemory:
                    // These operations are reserved for the next offline writer path.
                    try await OfflineMutationQueue.shared.recordFailure(mutation.id)
                }
            } catch {
                try? await OfflineMutationQueue.shared.recordFailure(mutation.id)
            }
        }
    }

    private func fetchPartner() async throws -> HouseholdMemberRow? {
        guard
            let householdID,
            let userID = supabase.auth.currentUser?.id
        else { return nil }

        let members: [HouseholdMemberRow] = try await supabase
            .from("household_members")
            .select("household_id,user_id,display_name,joined_at")
            .eq("household_id", value: householdID.uuidString)
            .execute()
            .value

        return members.first { $0.userID != userID }
    }

    private func handleAuthSession(_ authSession: Session?) async {
        guard authSession != nil else {
            reset()
            phase = .signedOut
            return
        }

        do {
            try await refreshHousehold()
        } catch {
            errorMessage = error.localizedDescription
            phase = .needsPairing
        }
    }

    private func syncSharedSession() {
        guard
            let householdID,
            let current = supabase.auth.currentSession
        else {
            SharedSessionBridge.clear()
            return
        }

        let snapshot = SharedSessionSnapshot(
            userID: current.user.id,
            householdID: householdID,
            partnerName: partnerName
        )
        try? SharedSessionBridge.write(snapshot)
    }

    private func startRealtime(householdID: UUID) {
        guard realtimeHouseholdID != householdID else { return }
        stopRealtime()
        realtimeHouseholdID = householdID

        itemRealtimeTask = Task { [weak self] in
            guard let self else { return }

            let channel = supabase.channel("items-\(householdID.uuidString)")
            let changes = await channel.postgresChange(
                AnyAction.self,
                schema: "public",
                table: "shared_items",
                filter: .eq("household_id", value: householdID.uuidString)
            )

            await channel.subscribe()

            for await _ in changes {
                guard !Task.isCancelled else { break }
                try? await self.refreshHousehold()
            }

            await supabase.removeChannel(channel)
        }

        memberRealtimeTask = Task { [weak self] in
            guard let self else { return }

            let channel = supabase.channel("members-\(householdID.uuidString)")
            let changes = await channel.postgresChange(
                AnyAction.self,
                schema: "public",
                table: "household_members",
                filter: .eq("household_id", value: householdID.uuidString)
            )

            await channel.subscribe()

            for await _ in changes {
                guard !Task.isCancelled else { break }
                try? await self.refreshHousehold()
            }

            await supabase.removeChannel(channel)
        }

        sharedLifeRealtimeTask = Task { [weak self] in
            guard let self else { return }

            let channel = supabase.channel("shared-life-\(householdID.uuidString)")
            let planChanges = await channel.postgresChange(
                AnyAction.self,
                schema: "public",
                table: "plans",
                filter: .eq("household_id", value: householdID.uuidString)
            )
            let itemChanges = await channel.postgresChange(
                AnyAction.self,
                schema: "public",
                table: "plan_items",
                filter: .eq("household_id", value: householdID.uuidString)
            )
            let memoryChanges = await channel.postgresChange(
                AnyAction.self,
                schema: "public",
                table: "shared_memories",
                filter: .eq("household_id", value: householdID.uuidString)
            )
            let momentChanges = await channel.postgresChange(
                AnyAction.self,
                schema: "public",
                table: "moments",
                filter: .eq("household_id", value: householdID.uuidString)
            )

            await channel.subscribe()

            await withTaskGroup(of: Void.self) { group in
                group.addTask {
                    for await _ in planChanges {
                        guard !Task.isCancelled else { break }
                        await self.bumpSharedLifeRevision()
                    }
                }
                group.addTask {
                    for await _ in itemChanges {
                        guard !Task.isCancelled else { break }
                        await self.bumpSharedLifeRevision()
                    }
                }
                group.addTask {
                    for await _ in memoryChanges {
                        guard !Task.isCancelled else { break }
                        await self.bumpSharedLifeRevision()
                    }
                }
                group.addTask {
                    for await _ in momentChanges {
                        guard !Task.isCancelled else { break }
                        await self.bumpSharedLifeRevision()
                    }
                }
            }

            await supabase.removeChannel(channel)
        }
    }

    private func stopRealtime() {
        itemRealtimeTask?.cancel()
        memberRealtimeTask?.cancel()
        sharedLifeRealtimeTask?.cancel()
        itemRealtimeTask = nil
        memberRealtimeTask = nil
        sharedLifeRealtimeTask = nil
        realtimeHouseholdID = nil
    }

    private func bumpSharedLifeRevision() {
        sharedLifeRevision &+= 1
    }

    private func replace(_ item: SharedItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
        } else {
            items.insert(item, at: 0)
        }
    }

    private func reset() {
        stopRealtime()
        householdID = nil
        items = []
        proposals = []
        partnerName = "your person"
        deepLinkedItemID = nil
        deepLinkedPlanID = nil
        SharedSessionBridge.clear()
    }

    private func perform(_ operation: () async throws -> Void) async {
        isWorking = true
        defer { isWorking = false }

        do {
            try await operation()
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }

    private func withResult<T>(_ operation: () async throws -> T) async -> T? {
        isWorking = true
        defer { isWorking = false }

        do {
            return try await operation()
        } catch {
            errorMessage = friendlyMessage(for: error)
            return nil
        }
    }

    private func friendlyMessage(for error: Error) -> String {
        let raw = error.localizedDescription
        let lower = raw.lowercased()

        if lower.contains("invalid login credentials") || lower.contains("invalid credentials") {
            return "That email and password don’t match. Try again."
        }

        if lower.contains("should be different") {
            return "Choose a password you haven’t used for luvu before."
        }

        if lower.contains("email not confirmed") {
            return "Confirm your email first, then come back and sign in."
        }

        if lower.contains("user already registered") || lower.contains("already been registered") {
            return "That email already has a luvu account. Try signing in instead."
        }

        if lower.contains("network") || lower.contains("offline") || lower.contains("internet") {
            return "luvu couldn’t reach the internet. Check your connection and try again."
        }

        if lower.contains("rate limit") || lower.contains("too many requests") {
            return "Too many attempts in a short time. Give it a moment and try again."
        }

        if lower.contains("apple") || lower.contains("id token") || lower.contains("nonce") {
            return "Apple sign in couldn’t be completed. Try again, or use email while we reconnect Apple."
        }

        return raw
    }
}

struct HouseholdInviteRow: Codable, Sendable {
    let householdID: UUID
    let inviteCode: String
    let expiresAt: Date

    enum CodingKeys: String, CodingKey {
        case householdID = "household_id"
        case inviteCode = "invite_code"
        case expiresAt = "expires_at"
    }
}

struct HouseholdMemberRow: Codable, Sendable {
    let householdID: UUID
    let userID: UUID
    let displayName: String
    let joinedAt: Date

    enum CodingKeys: String, CodingKey {
        case householdID = "household_id"
        case userID = "user_id"
        case displayName = "display_name"
        case joinedAt = "joined_at"
    }
}

private struct SharedItemPlanLinkPatch: Encodable {
    let planID: UUID

    enum CodingKeys: String, CodingKey {
        case planID = "plan_id"
    }
}

private struct SharedItemCompletionPatch: Encodable {
    let status: SharedItemStatus
    let completedAt: Date

    enum CodingKeys: String, CodingKey {
        case status
        case completedAt = "completed_at"
    }
}

private struct MutationReceiptRecord: Encodable {
    let idempotencyKey: UUID
    let householdID: UUID
    let userID: UUID
    let operation: String
    let resourceID: UUID?

    enum CodingKeys: String, CodingKey {
        case idempotencyKey = "idempotency_key"
        case householdID = "household_id"
        case userID = "user_id"
        case operation
        case resourceID = "resource_id"
    }
}

private struct DeleteAccountResponse: Decodable {
    let deleted: Bool
}

enum LuvuError: LocalizedError {
    case missingInvite

    var errorDescription: String? {
        switch self {
        case .missingInvite:
            return "luvu could not create an invite."
        }
    }
}
