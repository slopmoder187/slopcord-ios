import Foundation
import Observation
import SlopcordKit
import WatchConnectivity
import WatchKit

@MainActor
@Observable
final class WatchStore {
    var signedIn = false
    var user: DiscordUser?
    var serverURL: String = PKCEAuth.defaultServerURL
    var sessions: [SessionSummary] = []
    var activeDetail: SessionDetail?
    var status: StatusResponse?
    var goalMode = false
    var busy = false
    var lastTranscript: String?
    var statusMessage: String?
    #if DEBUG
        var isDemoMode = false
        var demoInitialTab = 0
    #endif

    let recorder = VoiceRecorder()

    private let keychain = WatchKeychainStore()
    private let tokenBox: WatchTokenBox
    private var api: SlopcordAPI
    private var connectivityDelegate: WatchConnectivityReceiver?

    init() {
        let box = WatchTokenBox()
        self.tokenBox = box
        self.api = SlopcordAPI(baseURL: PKCEAuth.defaultServerURL) { box.current }
    }

    func bootstrap() async {
        #if DEBUG
            if applyDemoModeIfRequested() {
                return
            }
        #endif
        if let saved = keychain.load() {
            applyCredentials(saved)
        }
        if WCSession.isSupported() {
            let receiver = WatchConnectivityReceiver { [weak self] data, signedOut in
                Task { @MainActor in
                    await self?.applySyncedPayload(data: data, signedOut: signedOut)
                }
            }
            self.connectivityDelegate = receiver
            let session = WCSession.default
            session.delegate = receiver
            session.activate()
            let existing = session.receivedApplicationContext
            if !existing.isEmpty {
                let data = existing["credentials"] as? Data
                let signedOut = existing["signedOut"] as? Bool ?? false
                await applySyncedPayload(data: data, signedOut: signedOut)
            }
        }
        if signedIn {
            await refreshAll()
        } else {
            requestSyncFromPhone()
        }
    }

    func requestSyncFromPhone() {
        guard WCSession.isSupported() else {
            statusMessage = "WatchConnectivity unavailable"
            return
        }
        let session = WCSession.default
        guard session.isReachable else {
            statusMessage = "Open Slopcord on iPhone to sync Discord SSO"
            return
        }
        session.sendMessage(["action": "syncCredentials"]) { [weak self] reply in
            let data = reply["credentials"] as? Data
            let signedOut = reply["signedOut"] as? Bool ?? false
            Task { @MainActor in
                await self?.applySyncedPayload(data: data, signedOut: signedOut)
            }
        } errorHandler: { [weak self] err in
            Task { @MainActor in
                self?.statusMessage = err.localizedDescription
            }
        }
    }

    private func applySyncedPayload(data: Data?, signedOut: Bool) async {
        if signedOut {
            keychain.clear()
            tokenBox.current = nil
            signedIn = false
            user = nil
            sessions = []
            status = nil
            statusMessage = "Signed out from iPhone"
            return
        }
        guard let data, let creds = try? JSONDecoder().decode(WatchSavedCredentials.self, from: data) else {
            return
        }
        keychain.save(creds)
        applyCredentials(creds)
        WKInterfaceDevice.current().play(.success)
        await refreshAll()
    }

    private func applyCredentials(_ creds: WatchSavedCredentials) {
        tokenBox.current = creds.accessToken
        serverURL = creds.serverURL
        user = creds.user
        signedIn = true
        let box = tokenBox
        api = SlopcordAPI(baseURL: creds.serverURL) { box.current }
    }

    func refreshAll() async {
        #if DEBUG
            if isDemoMode { return }
        #endif
        guard signedIn else { return }
        do {
            async let sess = api.listSessions(limit: 20)
            async let st = api.getStatus()
            sessions = try await sess
            status = try await st
        } catch {
            handleError(error)
        }
    }

    func loadSession(id: String) async {
        #if DEBUG
            if isDemoMode { return }
        #endif
        guard signedIn else { return }
        do {
            activeDetail = try await api.getSession(id: id)
        } catch {
            handleError(error)
        }
    }

    func submitTextPrompt(_ prompt: String, sessionID: String? = nil) async {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        busy = true
        defer { busy = false }
        lastTranscript = trimmed
        do {
            if let sessionID {
                let res = try await api.sendFollowUp(
                    sessionID: sessionID,
                    payload: FollowUpRequest(prompt: trimmed)
                )
                statusMessage = res.steered == "live" ? "Steered live!" : "Sent"
                WKInterfaceDevice.current().play(.success)
                await loadSession(id: sessionID)
            } else {
                let res = try await api.createSession(
                    CreateSessionRequest(prompt: trimmed, goal: goalMode, maxRounds: goalMode ? 5 : nil)
                )
                statusMessage = goalMode ? "Goal started: \(res.title)" : "Started: \(res.title)"
                WKInterfaceDevice.current().play(.success)
                await refreshAll()
            }
        } catch {
            WKInterfaceDevice.current().play(.failure)
            handleError(error)
        }
    }

    func toggleVoiceRecording(sessionID: String? = nil) async {
        if recorder.isRecording {
            guard let audio = recorder.stopRecording(), !audio.isEmpty else {
                statusMessage = "No audio captured"
                return
            }
            await transcribeAndSend(audioData: audio, sessionID: sessionID)
        } else {
            _ = await recorder.startRecording()
        }
    }

    private func transcribeAndSend(audioData: Data, sessionID: String?) async {
        busy = true
        statusMessage = "Transcribing…"
        do {
            let res = try await api.transcribeAudio(data: audioData, contentType: "audio/wav")
            let text = res.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
            if !res.sttAvailable {
                busy = false
                statusMessage = "Whisper STT unavailable — use Dictate"
                WKInterfaceDevice.current().play(.failure)
                return
            }
            guard !text.isEmpty else {
                busy = false
                statusMessage = "Couldn't hear speech"
                WKInterfaceDevice.current().play(.failure)
                return
            }
            busy = false
            await submitTextPrompt(text, sessionID: sessionID)
        } catch {
            busy = false
            WKInterfaceDevice.current().play(.failure)
            handleError(error)
        }
    }

    func readAloud(_ text: String) async {
        let clipped = String(text.prefix(600))
        guard !clipped.isEmpty else { return }
        if recorder.isPlaying {
            recorder.stopPlayback()
            return
        }
        busy = true
        defer { busy = false }
        do {
            let mp3 = try await api.synthesizeSpeech(text: clipped)
            recorder.playAudio(mp3)
        } catch {
            handleError(error)
        }
    }

    func stopSession(id: String) async {
        do {
            _ = try await api.stopSession(id: id)
            statusMessage = "Stopped"
            WKInterfaceDevice.current().play(.notification)
            await loadSession(id: id)
            await refreshAll()
        } catch {
            handleError(error)
        }
    }

    #if DEBUG
        private func applyDemoModeIfRequested() -> Bool {
            let args = ProcessInfo.processInfo.arguments
            guard let idx = args.firstIndex(of: "--demo-screen"), idx + 1 < args.count else {
                return false
            }
            let screen = args[idx + 1].lowercased()
            let demo = DemoFixtures.make()
            isDemoMode = true
            user = demo.user
            sessions = demo.sessions
            activeDetail = demo.activeDetail
            status = demo.status
            lastTranscript = "Check Hydra CI status and summarize failures"
            switch screen {
            case "sessions":
                demoInitialTab = 1
            case "fleet":
                demoInitialTab = 2
            default:
                demoInitialTab = 0
            }
            signedIn = true
            return true
        }
    #endif

    private func handleError(_ error: Error) {
        if let apiErr = error as? SlopcordAPIError, apiErr.isUnauthorized {
            keychain.clear()
            tokenBox.current = nil
            signedIn = false
            statusMessage = "Session expired — sign in on iPhone"
            return
        }
        statusMessage = error.localizedDescription
    }
}

private final class WatchConnectivityReceiver: NSObject, WCSessionDelegate, @unchecked Sendable {
    let onContext: @Sendable (Data?, Bool) -> Void

    init(onContext: @escaping @Sendable (Data?, Bool) -> Void) {
        self.onContext = onContext
    }

    private func deliver(_ ctx: [String: Any]) {
        guard !ctx.isEmpty else { return }
        let data = ctx["credentials"] as? Data
        let signedOut = ctx["signedOut"] as? Bool ?? false
        onContext(data, signedOut)
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        if activationState == .activated {
            deliver(session.receivedApplicationContext)
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        deliver(applicationContext)
    }
}

private final class WatchTokenBox: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: String?

    var current: String? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return storage
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            storage = newValue
        }
    }
}
