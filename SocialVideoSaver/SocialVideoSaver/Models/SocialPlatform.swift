import SwiftUI

enum SocialPlatform: String, CaseIterable, Codable {
    case tiktok
    case instagram
    case facebook

    var displayName: String {
        switch self {
        case .tiktok: return "TikTok"
        case .instagram: return "Instagram"
        case .facebook: return "Facebook"
        }
    }

    var icon: String {
        switch self {
        case .tiktok: return "music.note.tv"
        case .instagram: return "camera.fill"
        case .facebook: return "person.2.fill"
        }
    }

    var color: Color {
        switch self {
        case .tiktok: return .black
        case .instagram: return .purple
        case .facebook: return .blue
        }
    }

    /// URL host patterns that identify the platform
    var hostPatterns: [String] {
        switch self {
        case .tiktok:
            return ["tiktok.com", "vm.tiktok.com", "vt.tiktok.com", "m.tiktok.com"]
        case .instagram:
            return ["instagram.com", "www.instagram.com", "instagr.am"]
        case .facebook:
            return ["facebook.com", "www.facebook.com", "fb.watch", "m.facebook.com", "fb.com"]
        }
    }

    static func detect(from urlString: String) -> SocialPlatform? {
        guard let url = URL(string: urlString),
              let host = url.host?.lowercased() else { return nil }
        return SocialPlatform.allCases.first { platform in
            platform.hostPatterns.contains(where: { host.contains($0) })
        }
    }
}
