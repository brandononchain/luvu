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
                        MomentRow(moment: moment)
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
            .onChange(of: session.sharedLifeRevision) { _, _ in
                Task { await load() }
            }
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
            let sourceData = try? await item.loadTransferable(type: Data.self),
            let image = UIImage(data: sourceData),
            let jpeg = image.jpegData(compressionQuality: 0.86)
        else { return }

        uploadingPhoto = true
        defer {
            uploadingPhoto = false
            photoSelection = nil
        }

        do {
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
        } catch {}
    }
}

private struct MomentRow: View {
    let moment: Moment

    @State private var signedURL: URL?
    private let repository = SharedLifeRepository()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let signedURL {
                AsyncImage(url: signedURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(height: 180)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    case .failure:
                        photoPlaceholder
                    case .empty:
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 120)
                    @unknown default:
                        photoPlaceholder
                    }
                }
            } else if moment.kind == .photo {
                photoPlaceholder
            }

            Text(moment.title ?? moment.kind.rawValue.capitalized)
                .font(.headline)

            if let body = moment.body {
                Text(body)
            }

            Text(moment.happenedAt.formatted(date: .abbreviated, time: .omitted))
                .font(.caption)
                .foregroundStyle(LuvuTheme.textSecondary)
        }
        .padding(.vertical, 6)
        .task(id: moment.assetPath) {
            guard let path = moment.assetPath else { return }
            signedURL = try? await repository.signedMomentURL(path: path)
        }
    }

    private var photoPlaceholder: some View {
        Image(systemName: "photo.fill")
            .font(.system(size: 28))
            .foregroundStyle(LuvuTheme.mauve)
            .frame(maxWidth: .infinity, minHeight: 120)
            .background(LuvuTheme.dustyRose.opacity(0.16))
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
