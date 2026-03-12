import Foundation

enum VideoDownloadError: LocalizedError {
    case invalidURL
    case unsupportedPlatform
    case fetchFailed
    case videoNotFound
    case downloadFailed
    case saveFailed
    case photoLibraryAccessDenied

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "L'URL fournie n'est pas valide."
        case .unsupportedPlatform:
            return "Cette plateforme n'est pas supportée. Utilisez TikTok, Instagram ou Facebook."
        case .fetchFailed:
            return "Impossible de charger la page. Vérifiez votre connexion."
        case .videoNotFound:
            return "Vidéo introuvable. La vidéo est peut-être privée ou le lien a expiré."
        case .downloadFailed:
            return "Le téléchargement a échoué. Réessayez."
        case .saveFailed:
            return "Impossible de sauvegarder la vidéo dans Photos."
        case .photoLibraryAccessDenied:
            return "Accès à la galerie Photos refusé. Autorisez l'accès dans Réglages."
        }
    }
}
