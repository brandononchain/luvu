import PhotosUI
import SwiftUI
import LuvuCore

struct MomentsView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var moments: [Moment] = []
    @State private var note = ""
    @State private var photoSelection: PhotosPickerItem?
    @State private var uploadingPhoto = false

    private let repository = SharedLifeRepository()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        TextField("Leave a little note…", text: $note)
                        Button("Add") { Task { await addNote() } }
                            .disabled(note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                Section("Your shared story") {
                    ForEach(moments) { moment in
                        HStack(alignment: .top, spacing: 12) {
                            if moment.kind == .photo {
                                Image(systemName: "photo.fill")
                                    .frame(width: 42, height: 42)
                                    .background(LuvuTheme.dustyRose.opacity(0.2))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(moment.title ?? moment.kind.rawValue.capitalized)
                                    .font(.headline)
                                if let body = moment.body { Text(body) }
                                Text(moment.happenedAt.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(LuvuTheme.textSecondary)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(LuvuTheme.ivory)
            .navigationTitle("Moments")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    PhotosPicker(selection: $photoSelection, matching: .images) {
                        if uploadingPhoto {
                            ProgressView()
                        } else {
                            Image(systemName: "photo.badge.plus")
                        }
                    }
                }
            }
            .onChange(of: photoSelection) { _, item in
                guard let item else { return }
                Task { await addPhoto(item) }
            }
            .task { await load() }
        }
    }

    private func load() async {
        guard let householdID = session.householdID else { return }
        moments = (try? await repository.moments(householdID: householdID)) ?? []
    }

    private func addNote() async {
        guard
            let householdID = session.householdID,
            let userID = SupabaseProvider.client.auth.currentUser?.id
        else { return }

        let moment = Moment(
            householdID: householdID,
            kind: .note,
            title: "A little note",
            body: note,
            createdBy: userID
        )

        do {
            try await repository.createMoment(moment)
            note = ""
            await load()
        } catch {}
    }

    private func addPhoto(_ item: PhotosPickerItem) async {
        guard
            let householdID = session.householdID,
            let userID = SupabaseProvider.client.auth.currentUser?.id,
            let data = try? await item.loadTransferable(type: Data.self)
        else { return }

        uploadingPhoto = true
        defer {
            uploadingPhoto = false
            photoSelection = nil
        }

        do {
            let path = try await repository.uploadMomentPhoto(
                householdID: householdID,
                data: data
            )

            try await repository.createMoment(
                Moment(
                    householdID: householdID,
                    kind: .photo,
                    title: "A shared moment",
                    assetPath: path,
                    createdBy: userID
                )
            )
            await load()
        } catch {}
    }
}
