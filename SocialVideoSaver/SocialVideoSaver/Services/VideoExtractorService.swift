import Foundation

/// Extracts the direct video URL from social media page HTML
final class VideoExtractorService {

    // MARK: - Public API

    /// Resolves a social media share URL to a direct video URL
    func resolveVideoURL(from urlString: String) async throws -> URL {
        let platform = SocialPlatform.detect(from: urlString)
        guard let platform else {
            throw VideoDownloadError.unsupportedPlatform
        }

        // Step 1: Resolve any short redirects (vm.tiktok.com, fb.watch, etc.)
        let resolvedURL = try await resolveRedirects(urlString: urlString)

        // Step 2: Platform-specific extraction
        switch platform {
        case .tiktok:
            return try await extractTikTokVideo(from: resolvedURL)
        case .instagram:
            return try await extractInstagramVideo(from: resolvedURL)
        case .facebook:
            return try await extractFacebookVideo(from: resolvedURL)
        }
    }

    // MARK: - Redirect resolution

    private func resolveRedirects(urlString: String) async throws -> URL {
        guard let url = URL(string: urlString) else {
            throw VideoDownloadError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(UserAgents.mobile, forHTTPHeaderField: "User-Agent")
        request.httpMethod = "HEAD"

        let config = URLSessionConfiguration.default
        config.httpMaximumConnectionsPerHost = 5
        let session = URLSession(configuration: config)

        let (_, response) = try await session.data(for: URLRequest(url: url))
        return (response as? HTTPURLResponse).flatMap { URL(string: $0.url?.absoluteString ?? "") } ?? url
    }

    // MARK: - TikTok extraction

    private func extractTikTokVideo(from url: URL) async throws -> URL {
        let html = try await fetchHTML(url: url, userAgent: UserAgents.tiktok)

        // TikTok embeds video URLs in JSON-LD or meta tags
        if let videoURL = extractFromJSONLD(html: html, key: "contentUrl") {
            return videoURL
        }
        if let videoURL = extractMetaProperty(html: html, property: "og:video:secure_url") {
            return videoURL
        }
        if let videoURL = extractMetaProperty(html: html, property: "og:video") {
            return videoURL
        }
        // Try to find video src in page data
        if let videoURL = extractVideoSrcPattern(html: html, patterns: TikTokPatterns.videoURLPatterns) {
            return videoURL
        }

        throw VideoDownloadError.videoNotFound
    }

    // MARK: - Instagram extraction

    private func extractInstagramVideo(from url: URL) async throws -> URL {
        // Use embed URL for easier parsing
        let embedURLString = buildInstagramEmbedURL(from: url)
        let fetchURL = embedURLString.flatMap { URL(string: $0) } ?? url

        let html = try await fetchHTML(url: fetchURL, userAgent: UserAgents.instagram)

        if let videoURL = extractFromJSONLD(html: html, key: "contentUrl") {
            return videoURL
        }
        if let videoURL = extractMetaProperty(html: html, property: "og:video") {
            return videoURL
        }
        if let videoURL = extractVideoSrcPattern(html: html, patterns: InstagramPatterns.videoURLPatterns) {
            return videoURL
        }

        throw VideoDownloadError.videoNotFound
    }

    // MARK: - Facebook extraction

    private func extractFacebookVideo(from url: URL) async throws -> URL {
        let html = try await fetchHTML(url: url, userAgent: UserAgents.facebook)

        if let videoURL = extractMetaProperty(html: html, property: "og:video:secure_url") {
            return videoURL
        }
        if let videoURL = extractMetaProperty(html: html, property: "og:video") {
            return videoURL
        }
        if let videoURL = extractVideoSrcPattern(html: html, patterns: FacebookPatterns.videoURLPatterns) {
            return videoURL
        }

        throw VideoDownloadError.videoNotFound
    }

    // MARK: - HTML fetching

    private func fetchHTML(url: URL, userAgent: String) async throws -> String {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
                         forHTTPHeaderField: "Accept")
        request.setValue("fr-FR,fr;q=0.9,en-US;q=0.8,en;q=0.7", forHTTPHeaderField: "Accept-Language")
        request.setValue("1", forHTTPHeaderField: "Upgrade-Insecure-Requests")

        let session = URLSession.shared
        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw VideoDownloadError.fetchFailed
        }

        return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) ?? ""
    }

    // MARK: - HTML parsing helpers

    private func extractFromJSONLD(html: String, key: String) -> URL? {
        let pattern = #"<script[^>]*type="application/ld\+json"[^>]*>([\s\S]*?)</script>"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
              let range = Range(match.range(at: 1), in: html) else { return nil }

        let jsonString = String(html[range])
        guard let data = jsonString.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let value = json[key] as? String else { return nil }

        return URL(string: value)
    }

    private func extractMetaProperty(html: String, property: String) -> URL? {
        let pattern = #"<meta[^>]*property=["']?\#(NSRegularExpression.escapedPattern(for: property))["']?[^>]*content=["']([^"']+)["']"#
        let patternAlt = #"<meta[^>]*content=["']([^"']+)["'][^>]*property=["']?\#(NSRegularExpression.escapedPattern(for: property))["']?"#

        for p in [pattern, patternAlt] {
            if let regex = try? NSRegularExpression(pattern: p, options: .caseInsensitive),
               let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
               let range = Range(match.range(at: 1), in: html) {
                let urlString = String(html[range])
                    .replacingOccurrences(of: "&amp;", with: "&")
                if let url = URL(string: urlString) { return url }
            }
        }
        return nil
    }

    private func extractVideoSrcPattern(html: String, patterns: [String]) -> URL? {
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { continue }
            if let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
               match.numberOfRanges > 1,
               let range = Range(match.range(at: 1), in: html) {
                let urlString = String(html[range])
                    .replacingOccurrences(of: "\\u002F", with: "/")
                    .replacingOccurrences(of: "\\u0026", with: "&")
                    .replacingOccurrences(of: "&amp;", with: "&")
                    .replacingOccurrences(of: "\\/", with: "/")
                if let url = URL(string: urlString) { return url }
            }
        }
        return nil
    }

    private func buildInstagramEmbedURL(from url: URL) -> String? {
        let path = url.path
        // /p/CODE/ or /reel/CODE/ or /tv/CODE/
        let pattern = #"/(p|reel|tv)/([A-Za-z0-9_-]+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: path, range: NSRange(path.startIndex..., in: path)),
              let range = Range(match.range(at: 2), in: path) else { return nil }
        let code = String(path[range])
        return "https://www.instagram.com/p/\(code)/embed/"
    }
}

// MARK: - Pattern constants

private enum TikTokPatterns {
    static let videoURLPatterns = [
        #""playAddr":"(https://[^"]+\.mp4[^"]*)"#,
        #""downloadAddr":"(https://[^"]+\.mp4[^"]*)"#,
        #"\"video_url\":\"(https://[^\"]+)\""#,
        #"src="(https://v[0-9]+-webapp\.tiktok\.com[^"]+)""#,
    ]
}

private enum InstagramPatterns {
    static let videoURLPatterns = [
        #""video_url":"(https://[^"]+\.mp4[^"]*)"#,
        #"<video[^>]*src="([^"]+\.mp4[^"]*)"#,
        #"<source[^>]*src="([^"]+\.mp4[^"]*)"#,
    ]
}

private enum FacebookPatterns {
    static let videoURLPatterns = [
        #"sd_src:"(https://[^"]+\.mp4[^"]*)"#,
        #"hd_src:"(https://[^"]+\.mp4[^"]*)"#,
        #""playable_url":"(https://[^"]+\.mp4[^"]*)"#,
        #""playable_url_quality_hd":"(https://[^"]+\.mp4[^"]*)"#,
        #"<source[^>]*src="([^"]+\.mp4[^"]*)"#,
    ]
}

private enum UserAgents {
    static let mobile = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
    static let tiktok = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) TikTok/26.2.0 like Mobile/15E148"
    static let instagram = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Instagram/303.0.0.0 Mobile/15E148"
    static let facebook = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) FBIOS/407.0.0.0 Mobile/15E148"
}
