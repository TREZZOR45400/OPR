import SwiftUI

struct DownloadHistoryView: View {
    let history: [DownloadRecord]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Group {
                if history.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        Text("Aucun téléchargement")
                            .font(.title3.weight(.semibold))
                            .foregroundColor(.secondary)
                        Text("Vos vidéos téléchargées apparaîtront ici.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(history) { record in
                            HistoryRow(record: record)
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Historique")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct HistoryRow: View {
    let record: DownloadRecord

    var body: some View {
        HStack(spacing: 12) {
            // Platform icon
            ZStack {
                Circle()
                    .fill(record.platform.color.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: record.platform.icon)
                    .foregroundColor(record.platform.color)
                    .font(.system(size: 18))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(record.platform.displayName)
                    .font(.subheadline.weight(.semibold))
                Text(record.originalURL)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(record.formattedDate)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
                .font(.title3)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    DownloadHistoryView(history: [
        DownloadRecord(
            originalURL: "https://www.tiktok.com/@user/video/123456789",
            platform: .tiktok,
            downloadedAt: Date(),
            filename: "video_1.mp4"
        ),
        DownloadRecord(
            originalURL: "https://www.instagram.com/reel/AbCdEfGhI/",
            platform: .instagram,
            downloadedAt: Date().addingTimeInterval(-3600),
            filename: "video_2.mp4"
        )
    ])
}
