import PhotosUI
import SwiftUI
import UIKit
import LuvuCore

struct MomentsView: View {
    @EnvironmentObject private var session: SessionStore

    @State private var moments: [Moment] = []
    @State private var note = ""
    @State private var photoSelection: PhotosPickerItem?
    @State private var uploadingPhoto = false
    @State private var loading = false

    private let repository = SharedLifeRepository()

    var body: some View {
        NavigationStack {
            LuvuPage {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top) {
                        LuvuSectionHeader(
                            title: "Moments",
                            detail: "The little things you’ll want to remember later."
                        )

                        Spacer()

                        PhotosPicker(selection: $photoSelection, matching: .images) {
                            ZStack {
                                Circle()
                                    .fill(LuvuTheme.oat.opacity(0.58))
                                    .frame(width: 44, height: 44)

                                if uploadingPhoto {
                                    ProgressView()
                                        .tint(LuvuTheme.cocoa)
                                } else {
                                    Image(systemName: "photo.badge.plus")
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundStyle(LuvuTheme.cocoa)
                                }
                            }
                        }
                        .disabled(uploadingPhoto)
                    }
                    .padding(.top, 18)

                    noteComposer

                    if loading && moments.isEmpty {
                        ProgressView()
                            .tint(LuvuTheme.cocoa)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 34)
                    } else if moments.isEmpty {
                        LuvuEmptyState(
                            icon: "photo.on.rectangle",
                            title: "Your story starts here.",
                            message: "Leave a note or add a photo. Moments stay between the two of you."
                        )
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(moments) { moment in
                                MomentRow(moment: moment)
                            }
                        }
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .onChange(of: photoSelection) { _, item in
                guard let item else { return }
                Task { await addPhoto(item) }
            }
            .task { await load() }
            .refreshable { await load() }
            .onChange(of: session.sharedLifeRevision) { _, _ in
                Task { await load() }
            }
        }
    }

    private var noteComposer: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Leave a little note")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)

                TextField(
                    "Something funny, sweet, or worth keeping…",
                    text: $note,
                    axis: .vertical
                )
                .lineLimit(2...5)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(LuvuTheme.ivory)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                Button {
                    Task { await addNote() }
                } label: {
                    HStack {
                        Text("Save moment")
                        Spacer()
                        Image(systemName: "heart")
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 48)
                    .background(LuvuTheme.cocoa)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.luvuPress)
                .disabled(cleanNote.isEmpty)
            }
        }
    }

    private var cleanNote: String {
        note.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func load() async {
        guard let householdID = session.householdID else { return }
        loading = true
        defer { loading = false }

        do {
            moments = try await repository.moments(householdID: householdID)
        } catch {
            session.errorMessage = "Couldn’t load your moments. \(error.localizedDescription)"
        }
    }

    private func addNote() async {
        guard
            !cleanNote.isEmpty,
            let householdID = session.householdID,
            let userID = SupabaseProvider.client.auth.currentUser?.id
        else { return }

        let moment = Moment(
            householdID: householdID,
            kind: .note,
            title: "A little note",
            body: cleanNote,
            createdBy: userID
        )

        do {
            try await repository.createMoment(moment)
            note = ""
            await load()
        } catch {
            session.errorMessage = "Couldn’t save that moment. \(error.localizedDescription)"
        }
    }

    private func addPhoto(_ item: PhotosPickerItem) async {
        uploadingPhoto = true
        defer {
            uploadingPhoto = false
            photoSelection = nil
        }

        guard
            let householdID = session.householdID,
            let userID = SupabaseProvider.client.auth.currentUser?.id
        else {
            session.errorMessage = "Your luvu session isn’t ready yet."
            return
        }

        do {
            guard
                let sourceData = try await item.loadTransferable(type: Data.self),
                let image = UIImage(data: sourceData),
                let jpeg = image.jpegData(compressionQuality: 0.86)
            else {
                session.errorMessage = "That photo couldn’t be prepared. Try another one."
                return
            }

            let path = try await repository.uploadMomentPhoto(
                householdID: householdID,
                data: jpeg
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
        } catch {
            session.errorMessage = "Couldn’t add that photo. \(error.localizedDescription)"
        }
    }
}

private struct MomentRow: View {
    let moment: Moment

    @State private var signedURL: URL?
    private let repository = SharedLifeRepository()

    var body: some View {
        LuvuCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                if let signedURL {
                    AsyncImage(url: signedURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(height: 220)
                                .frame(maxWidth: .infinity)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                        case .failure:
                            photoPlaceholder

                        case .empty:
                            ProgressView()
                                .tint(LuvuTheme.cocoa)
                                .frame(maxWidth: .infinity, minHeight: 140)

                        @unknown default:
                            photoPlaceholder
                        }
                    }
                } else if moment.kind == .photo {
                    photoPlaceholder
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text(moment.title ?? moment.kind.rawValue.capitalized)
                        .font(.system(size: 16.5, weight: .semibold))
                        .foregroundStyle(LuvuTheme.cocoa)

                    if let body = moment.body, !body.isEmpty {
                        Text(body)
                            .font(.system(size: 15))
                            .foregroundStyle(LuvuTheme.cocoa)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text(moment.happenedAt.formatted(date: .abbreviated, time: .omitted))
                        .font(.system(size: 12))
                        .foregroundStyle(LuvuTheme.textSecondary)
                }
            }
        }
        .task(id: moment.assetPath) {
            guard let path = moment.assetPath else { return }
            signedURL = try? await repository.signedMomentURL(path: path)
        }
    }

    private var photoPlaceholder: some View {
        Image(systemName: "photo.fill")
            .font(.system(size: 28))
            .foregroundStyle(LuvuTheme.mauve)
            .frame(maxWidth: .infinity, minHeight: 140)
            .background(LuvuTheme.dustyRose.opacity(0.13))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
