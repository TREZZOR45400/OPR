import Foundation
import Photos

/// Downloads a video from a direct URL and saves it to the Photos library
final class VideoDownloadService: NSObject, ObservableObject {

    @Published var progress: Double = 0

    private var progressObservation: NSKeyValueObservation?
    private var downloadTask: URLSessionDownloadTask?

    func download(from url: URL) async throws -> URL {
        let tempURL = try await performDownload(from: url)
        return tempURL
    }

    func saveToPhotos(videoURL: URL) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                guard status == .authorized || status == .limited else {
                    continuation.resume(throwing: VideoDownloadError.photoLibraryAccessDenied)
                    return
                }
                PHPhotoLibrary.shared().performChanges {
                    PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: videoURL)
                } completionHandler: { success, error in
                    if success {
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: error ?? VideoDownloadError.saveFailed)
                    }
                }
            }
        }
    }

    func cancel() {
        downloadTask?.cancel()
        downloadTask = nil
    }

    // MARK: - Private

    private func performDownload(from url: URL) async throws -> URL {
        let tempDirectory = FileManager.default.temporaryDirectory
        let filename = "video_\(UUID().uuidString).mp4"
        let destinationURL = tempDirectory.appendingPathComponent(filename)

        return try await withCheckedThrowingContinuation { continuation in
            let session = URLSession(configuration: .default, delegate: nil, delegateQueue: nil)
            var request = URLRequest(url: url)
            request.setValue(
                "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
                forHTTPHeaderField: "User-Agent"
            )

            let task = session.downloadTask(with: request) { [weak self] tempURL, _, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let tempURL else {
                    continuation.resume(throwing: VideoDownloadError.downloadFailed)
                    return
                }
                do {
                    if FileManager.default.fileExists(atPath: destinationURL.path) {
                        try FileManager.default.removeItem(at: destinationURL)
                    }
                    try FileManager.default.moveItem(at: tempURL, to: destinationURL)
                    continuation.resume(returning: destinationURL)
                } catch {
                    continuation.resume(throwing: error)
                }
            }

            // Observe progress
            progressObservation = task.progress.observe(\.fractionCompleted) { [weak self] progress, _ in
                DispatchQueue.main.async {
                    self?.progress = progress.fractionCompleted
                }
            }

            downloadTask = task
            task.resume()
        }
    }
}
