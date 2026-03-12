import Foundation
import Combine

enum DownloadState: Equatable {
    case idle
    case downloading
    case success
    case error(String)
}

@MainActor
final class VideoDownloadViewModel: ObservableObject {

    @Published var state: DownloadState = .idle
    @Published var progress: Double = 0
    @Published var statusMessage: String?
    @Published var downloadHistory: [DownloadRecord] = []

    private let extractor = VideoExtractorService()
    private let downloader = VideoDownloadService()
    private var progressCancellable: AnyCancellable?

    init() {
        loadHistory()
        // Observe downloader progress
        progressCancellable = downloader.$progress
            .receive(on: RunLoop.main)
            .sink { [weak self] value in
                self?.progress = value
            }
    }

    // MARK: - Download

    func startDownload(urlString: String) {
        guard state != .downloading else { return }

        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        state = .downloading
        statusMessage = nil
        progress = 0

        Task {
            do {
                statusMessage = "Extraction du lien vidéo..."
                let videoURL = try await extractor.resolveVideoURL(from: trimmed)

                statusMessage = "Téléchargement en cours..."
                let localURL = try await downloader.download(from: videoURL)

                statusMessage = "Sauvegarde dans Photos..."
                try await downloader.saveToPhotos(videoURL: localURL)

                // Record success
                if let platform = SocialPlatform.detect(from: trimmed) {
                    let record = DownloadRecord(
                        originalURL: trimmed,
                        platform: platform,
                        downloadedAt: Date(),
                        filename: localURL.lastPathComponent
                    )
                    downloadHistory.insert(record, at: 0)
                    saveHistory()
                }

                state = .success
                statusMessage = "Vidéo sauvegardée dans votre galerie Photos !"

                // Reset after delay
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                if state == .success {
                    state = .idle
                    statusMessage = nil
                }

            } catch let error as VideoDownloadError {
                state = .error(error.localizedDescription)
                statusMessage = error.localizedDescription
            } catch {
                state = .error(error.localizedDescription)
                statusMessage = "Erreur : \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Helpers

    func canDownload(_ urlString: String) -> Bool {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let url = URL(string: trimmed), url.scheme != nil else { return false }
        return SocialPlatform.detect(from: trimmed) != nil
    }

    func detectedPlatform(from urlString: String) -> SocialPlatform? {
        guard !urlString.isEmpty else { return nil }
        return SocialPlatform.detect(from: urlString)
    }

    func cancelDownload() {
        downloader.cancel()
        state = .idle
        statusMessage = nil
        progress = 0
    }

    // MARK: - History persistence

    private func saveHistory() {
        if let data = try? JSONEncoder().encode(downloadHistory) {
            UserDefaults.standard.set(data, forKey: "downloadHistory")
        }
    }

    private func loadHistory() {
        guard let data = UserDefaults.standard.data(forKey: "downloadHistory"),
              let records = try? JSONDecoder().decode([DownloadRecord].self, from: data) else { return }
        downloadHistory = records
    }

    func clearHistory() {
        downloadHistory.removeAll()
        saveHistory()
    }
}
