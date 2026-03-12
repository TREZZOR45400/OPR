import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = VideoDownloadViewModel()
    @State private var urlText = ""
    @State private var showHistory = false

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [Color("BackgroundTop"), Color("BackgroundBottom")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "video.badge.checkmark")
                            .font(.system(size: 56, weight: .light))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.pink, .purple, .blue],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Text("Social Video Saver")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("TikTok · Instagram · Facebook")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.7))
                    }
                    .padding(.top, 20)

                    // Platform pills
                    HStack(spacing: 12) {
                        PlatformPill(name: "TikTok", icon: "music.note", color: .black)
                        PlatformPill(name: "Instagram", icon: "camera", color: .purple)
                        PlatformPill(name: "Facebook", icon: "person.2", color: .blue)
                    }

                    // URL Input Card
                    VStack(spacing: 16) {
                        HStack {
                            Image(systemName: "link")
                                .foregroundColor(.secondary)
                            TextField("Collez le lien de la vidéo ici...", text: $urlText)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                                .keyboardType(.URL)
                                .foregroundColor(.primary)
                            if !urlText.isEmpty {
                                Button {
                                    urlText = ""
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(14)
                        .background(Color(.systemBackground).opacity(0.95))
                        .cornerRadius(14)
                        .shadow(color: .black.opacity(0.1), radius: 8, y: 4)

                        // Paste button
                        Button {
                            if let clipboard = UIPasteboard.general.string {
                                urlText = clipboard
                            }
                        } label: {
                            HStack {
                                Image(systemName: "doc.on.clipboard")
                                Text("Coller depuis le presse-papier")
                            }
                            .font(.footnote.weight(.medium))
                            .foregroundColor(.white.opacity(0.85))
                        }

                        // Download button
                        Button {
                            viewModel.startDownload(urlString: urlText)
                        } label: {
                            HStack(spacing: 10) {
                                if viewModel.state == .downloading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.9)
                                } else {
                                    Image(systemName: "arrow.down.circle.fill")
                                        .font(.title3)
                                }
                                Text(viewModel.state == .downloading ? "Téléchargement..." : "Télécharger la vidéo")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                viewModel.canDownload(urlText)
                                    ? LinearGradient(colors: [.pink, .purple], startPoint: .leading, endPoint: .trailing)
                                    : LinearGradient(colors: [.gray.opacity(0.5), .gray.opacity(0.5)], startPoint: .leading, endPoint: .trailing)
                            )
                            .foregroundColor(.white)
                            .cornerRadius(16)
                            .shadow(color: .pink.opacity(0.4), radius: 10, y: 5)
                        }
                        .disabled(!viewModel.canDownload(urlText) || viewModel.state == .downloading)
                    }
                    .padding(.horizontal, 20)

                    // Progress / Status
                    if viewModel.state == .downloading {
                        DownloadProgressView(progress: viewModel.progress)
                            .padding(.horizontal, 20)
                    }

                    // Result message
                    if let message = viewModel.statusMessage {
                        StatusBanner(message: message, isSuccess: viewModel.state == .success)
                            .padding(.horizontal, 20)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    // Detected platform indicator
                    if let platform = viewModel.detectedPlatform(from: urlText) {
                        DetectedPlatformView(platform: platform)
                            .transition(.scale.combined(with: .opacity))
                    }

                    Spacer()

                    // History button
                    Button {
                        showHistory = true
                    } label: {
                        HStack {
                            Image(systemName: "clock.arrow.circlepath")
                            Text("Historique des téléchargements")
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.white.opacity(0.8))
                        .padding(.vertical, 10)
                        .padding(.horizontal, 20)
                        .background(Color.white.opacity(0.15))
                        .cornerRadius(20)
                    }
                    .padding(.bottom, 30)
                }
            }
            .navigationBarHidden(true)
            .animation(.spring(response: 0.4), value: viewModel.state)
            .animation(.spring(response: 0.3), value: urlText)
        }
        .sheet(isPresented: $showHistory) {
            DownloadHistoryView(history: viewModel.downloadHistory)
        }
    }
}

// MARK: - Sub-components

struct PlatformPill: View {
    let name: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.caption)
            Text(name)
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.2))
        .foregroundColor(.white)
        .cornerRadius(20)
    }
}

struct DownloadProgressView: View {
    let progress: Double

    var body: some View {
        VStack(spacing: 8) {
            ProgressView(value: progress)
                .progressViewStyle(LinearProgressViewStyle(tint: .pink))
                .scaleEffect(x: 1, y: 2)
            Text("\(Int(progress * 100))%")
                .font(.caption.weight(.medium))
                .foregroundColor(.white)
        }
        .padding(16)
        .background(Color.white.opacity(0.15))
        .cornerRadius(12)
    }
}

struct StatusBanner: View {
    let message: String
    let isSuccess: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: isSuccess ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundColor(isSuccess ? .green : .orange)
            Text(message)
                .font(.subheadline.weight(.medium))
                .foregroundColor(.white)
                .multilineTextAlignment(.leading)
            Spacer()
        }
        .padding(14)
        .background(Color.white.opacity(0.18))
        .cornerRadius(12)
    }
}

struct DetectedPlatformView: View {
    let platform: SocialPlatform

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: platform.icon)
            Text("Plateforme détectée : \(platform.displayName)")
                .font(.caption.weight(.semibold))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(platform.color.opacity(0.4))
        .cornerRadius(20)
    }
}

#Preview {
    ContentView()
}
