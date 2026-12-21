import Foundation
import WatchConnectivity

/// Syncs Discord SSO session credentials from iPhone to the paired Apple Watch via WatchConnectivity.
final class WatchSessionBridge: NSObject, WCSessionDelegate, @unchecked Sendable {
    private let keychain: KeychainStore

    init(keychain: KeychainStore) {
        self.keychain = keychain
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }

    func syncCredentials(_ credentials: SavedCredentials?) {
        guard WCSession.isSupported() else {
            return
        }
        let session = WCSession.default
        guard session.activationState == .activated else {
            return
        }
        let context = makePayload(credentials)
        try? session.updateApplicationContext(context)
    }

    private func makePayload(_ credentials: SavedCredentials?) -> [String: Any] {
        guard let credentials, let data = try? JSONEncoder().encode(credentials) else {
            return ["signedOut": true]
        }
        return [
            "signedOut": false,
            "credentials": data,
        ]
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        if activationState == .activated {
            syncCredentials(keychain.load())
        }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func session(
        _ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void
    ) {
        if message["action"] as? String == "syncCredentials" {
            replyHandler(makePayload(keychain.load()))
        } else {
            replyHandler([:])
        }
    }
}
