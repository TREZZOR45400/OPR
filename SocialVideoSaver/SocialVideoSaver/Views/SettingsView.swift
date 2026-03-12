import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: VideoDownloadViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showClearConfirm = false

    var body: some View {
        NavigationView {
            Form {
                Section("Général") {
                    HStack {
                        Label("Version", systemImage: "info.circle")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Label("Vidéos téléchargées", systemImage: "video.fill")
                        Spacer()
                        Text("\(viewModel.downloadHistory.count)")
                            .foregroundColor(.secondary)
                    }
                }

                Section("Données") {
                    Button(role: .destructive) {
                        showClearConfirm = true
                    } label: {
                        Label("Effacer l'historique", systemImage: "trash")
                    }
                }

                Section("Autorisations") {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("Ouvrir les Réglages iOS", systemImage: "gear")
                    }
                }

                Section("À propos") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Social Video Saver")
                            .font(.headline)
                        Text("Cette application vous permet de sauvegarder des vidéos depuis TikTok, Instagram et Facebook directement dans votre galerie Photos.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Réglages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
            .confirmationDialog(
                "Effacer tout l'historique ?",
                isPresented: $showClearConfirm,
                titleVisibility: .visible
            ) {
                Button("Effacer", role: .destructive) {
                    viewModel.clearHistory()
                }
                Button("Annuler", role: .cancel) {}
            }
        }
    }
}
