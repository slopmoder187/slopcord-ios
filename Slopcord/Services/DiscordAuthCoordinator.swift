import AuthenticationServices
import Foundation
import UIKit

@MainActor
final class DiscordAuthCoordinator: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var activeSession: ASWebAuthenticationSession?

    func start(authorizeURL: URL, callbackScheme: String) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: authorizeURL,
                callback: .customScheme(callbackScheme)
            ) { [weak self] callbackURL, error in
                Task { @MainActor [weak self] in
                    self?.activeSession = nil
                }
                if let error {
                    continuation.resume(throwing: error)
                } else if let callbackURL {
                    continuation.resume(returning: callbackURL)
                } else {
                    continuation.resume(
                        throwing: NSError(
                            domain: "SlopcordAuth",
                            code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "Sign-in cancelled"]
                        )
                    )
                }
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            self.activeSession = session
            if !session.start() {
                self.activeSession = nil
                continuation.resume(
                    throwing: NSError(
                        domain: "SlopcordAuth",
                        code: -2,
                        userInfo: [NSLocalizedDescriptionKey: "Could not launch Discord sign-in"]
                    )
                )
            }
        }
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        if let window = scene?.windows.first(where: { $0.isKeyWindow }) {
            return window
        }
        if let scene {
            return ASPresentationAnchor(windowScene: scene)
        }
        return ASPresentationAnchor()
    }
}
