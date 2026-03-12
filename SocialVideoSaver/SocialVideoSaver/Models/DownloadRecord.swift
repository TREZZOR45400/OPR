import Foundation

struct DownloadRecord: Identifiable, Codable {
    var id = UUID()
    let originalURL: String
    let platform: SocialPlatform
    let downloadedAt: Date
    let filename: String
    var thumbnailData: Data?

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "fr_FR")
        return formatter.string(from: downloadedAt)
    }
}
