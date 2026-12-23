import Foundation
import Observation
import SlopcordKit
import UIKit

@MainActor
@Observable
final class AppStore {
    var initializing = true
    var signedIn = false
    var signingIn = false
    var discordUsername = ""
    var dmChallengeCode: String?
    var serverURL: String
    var authConfig: AuthConfig?
    var authError: String?
    var user: DiscordUser?
    var prefs = UserPrefs()
    var sessions: [SessionSummary] = []
    var activeDetail: SessionDetail?
    var liveEvents: [StreamEvent] = []
    var status: StatusResponse?
    var agents: [AgentInfo] = []
    var projects: [ProjectInfo] = []
    var stats: StatsResponse?
    var statsDays: Int? = 30
    var tasks: [ScheduledTask] = []
    var bannerMessage: String?
    var busyAction = false
    #if DEBUG
        var isDemoMode = false
        var demoInitialTab = 0
        var demoOpenSessionID: String?
    #endif

    private let keychain = KeychainStore()
    private let watchBridge: WatchSessionBridge
    private let authCoordinator = DiscordAuthCoordinator()
    private var tokenBox = TokenBox()
    private var api: SlopcordAPI
    private var pendingLogin: PendingLogin?
    private var dmPollTask: Task<Void, Never>?
    private var sseTask: Task<Void, Never>?

    init() {
        let initialURL = keychain.lastServerURL()
        self.serverURL = initialURL
        self.watchBridge = WatchSessionBridge(keychain: keychain)
        let box = TokenBox()
        self.tokenBox = box
        self.api = SlopcordAPI(baseURL: initialURL) { box.current }
    }

    private func configureServer(_ raw: String) {
        let norm = PKCEAuth.normalizeServerURL(raw)
        serverURL = norm
        keychain.saveServerURL(norm)
        let box = tokenBox
        api = SlopcordAPI(baseURL: norm) { box.current }
    }

    func probeServer() async {
        configureServer(serverURL)
        do {
            authConfig = try await api.getAuthConfig()
            authError = nil
        } catch {
            authConfig = nil
            authError = error.localizedDescription
        }
    }

    func restoreSession() async {
        #if DEBUG
            if applyDemoModeIfRequested() {
                return
            }
        #endif
        guard let saved = keychain.load() else {
            initializing = false
            signedIn = false
            await probeServer()
            return
        }
        tokenBox.current = saved.accessToken
        configureServer(saved.serverURL)
        do {
            let me = try await api.getMe()
            user = me.user
            prefs = me.prefs
            signedIn = true
            initializing = false
            watchBridge.syncCredentials(saved)
            await refreshAll()
        } catch let err as SlopcordAPIError where err.isUnauthorized {
            keychain.clear()
            watchBridge.syncCredentials(nil)
            tokenBox.current = nil
            signedIn = false
            initializing = false
            authError = err.localizedDescription
        } catch {
            user = saved.user
            signedIn = true
            initializing = false
            bannerMessage = "Server unreachable: \(error.localizedDescription)"
        }
    }

    func startDmSignIn() async {
        let trimmed = discordUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            authError = "Enter your Discord username."
            return
        }
        configureServer(serverURL)
        cancelDmSignIn()
        signingIn = true
        authError = nil
        let device = UIDevice.current.name
        do {
            let started = try await api.dmLoginStart(username: trimmed, deviceName: device)
            dmChallengeCode = started.code
            signingIn = false
            dmPollTask = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(2))
                    if Task.isCancelled { break }
                    guard let self else { return }
                    do {
                        let poll = try await self.api.dmLoginPoll(
                            requestId: started.requestId,
                            pollSecret: started.pollSecret,
                            deviceName: device
                        )
                        switch poll.status {
                        case "approved":
                            guard let token = poll.accessToken, let exp = poll.expiresAt, let u = poll.user else {
                                self.dmChallengeCode = nil
                                self.authError = "Sign-in response incomplete."
                                return
                            }
                            self.dmChallengeCode = nil
                            self.tokenBox.current = token
                            let creds = SavedCredentials(
                                serverURL: self.serverURL,
                                accessToken: token,
                                expiresAt: exp,
                                user: u
                            )
                            self.keychain.save(creds)
                            self.watchBridge.syncCredentials(creds)
                            self.user = u
                            self.signedIn = true
                            self.authError = nil
                            await self.refreshAll()
                            return
                        case "denied":
                            self.dmChallengeCode = nil
                            self.authError = "Sign-in denied in Discord."
                            return
                        case "expired":
                            self.dmChallengeCode = nil
                            self.authError = "Sign-in request expired. Try again."
                            return
                        default:
                            continue
                        }
                    } catch {
                        self.dmChallengeCode = nil
                        self.authError = error.localizedDescription
                        return
                    }
                }
            }
        } catch {
            signingIn = false
            dmChallengeCode = nil
            authError = error.localizedDescription
        }
    }

    func cancelDmSignIn() {
        dmPollTask?.cancel()
        dmPollTask = nil
        dmChallengeCode = nil
    }

    func signInWithDiscord() async {
        configureServer(serverURL)
        let pending = PKCEAuth.createPendingLogin(serverURL: serverURL)
        guard let authorizeURL = PKCEAuth.buildAuthorizeURL(pending: pending) else {
            authError = "Invalid server URL"
            return
        }
        pendingLogin = pending
        signingIn = true
        authError = nil

        do {
            let callbackURL = try await authCoordinator.start(
                authorizeURL: authorizeURL,
                callbackScheme: PKCEAuth.callbackScheme
            )
            await finishCallback(callbackURL)
        } catch {
            signingIn = false
            pendingLogin = nil
            let ns = error as NSError
            if ns.domain == "com.apple.AuthenticationServices.WebAuthenticationSession" && ns.code == 1 {
                return
            }
            authError = error.localizedDescription
        }
    }

    func handleDeepLink(_ url: URL) async {
        guard url.scheme == PKCEAuth.callbackScheme else {
            return
        }
        await finishCallback(url)
    }

    private func finishCallback(_ url: URL) async {
        guard let pending = pendingLogin else {
            return
        }
        pendingLogin = nil
        switch PKCEAuth.parseCallback(url: url, expectedState: pending.state) {
        case .failure(_, let desc):
            signingIn = false
            authError = desc
        case .success(let code):
            do {
                let device = UIDevice.current.name
                let res = try await api.exchangeCode(
                    code: code,
                    codeVerifier: pending.codeVerifier,
                    deviceName: device
                )
                tokenBox.current = res.accessToken
                let creds = SavedCredentials(
                    serverURL: pending.serverURL,
                    accessToken: res.accessToken,
                    expiresAt: res.expiresAt,
                    user: res.user
                )
                keychain.save(creds)
                watchBridge.syncCredentials(creds)
                user = res.user
                signedIn = true
                signingIn = false
                authError = nil
                await refreshAll()
            } catch {
                signingIn = false
                authError = error.localizedDescription
            }
        }
    }

    func signOut() async {
        stopEventStream()
        await api.logout()
        keychain.clear()
        watchBridge.syncCredentials(nil)
        tokenBox.current = nil
        signedIn = false
        user = nil
        sessions = []
        activeDetail = nil
        status = nil
        stats = nil
        tasks = []
        await probeServer()
    }

    func refreshAll() async {
        async let s = refreshSessions()
        async let f = refreshFleet()
        async let p = refreshProjects()
        async let a = refreshStats(days: statsDays)
        async let t = refreshTasks()
        _ = await (s, f, p, a, t)
    }

    func refreshSessions() async {
        #if DEBUG
            if isDemoMode { return }
        #endif
        do {
            sessions = try await api.listSessions()
        } catch {
            handleError(error)
        }
    }

    func refreshFleet() async {
        #if DEBUG
            if isDemoMode { return }
        #endif
        do {
            async let st = api.getStatus()
            async let ag = api.listAgents()
            status = try await st
            agents = try await ag
        } catch {
            handleError(error)
        }
    }

    func refreshProjects() async {
        #if DEBUG
            if isDemoMode { return }
        #endif
        do {
            projects = try await api.listProjects()
        } catch {
            handleError(error)
        }
    }

    func refreshStats(days: Int?) async {
        statsDays = days
        #if DEBUG
            if isDemoMode { return }
        #endif
        do {
            stats = try await api.getStats(days: days)
        } catch {
            handleError(error)
        }
    }

    func refreshTasks() async {
        #if DEBUG
            if isDemoMode { return }
        #endif
        do {
            tasks = try await api.listTasks()
        } catch {
            handleError(error)
        }
    }

    func loadSessionDetail(id: String) async {
        #if DEBUG
            if isDemoMode { return }
        #endif
        do {
            activeDetail = try await api.getSession(id: id)
        } catch {
            handleError(error)
        }
    }

    func startEventStream(sessionID: String) {
        #if DEBUG
            if isDemoMode { return }
        #endif
        stopEventStream()
        liveEvents = []
        sseTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                do {
                    let req = try self.api.eventsURLRequest(sessionID: sessionID)
                    let (bytes, response) = try await URLSession.shared.bytes(for: req)
                    guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                        try await Task.sleep(for: .seconds(3))
                        continue
                    }
                    var block: [String] = []
                    for try await line in bytes.lines {
                        if Task.isCancelled { break }
                        if line.isEmpty {
                            if !block.isEmpty {
                                if let ev = SSEParser.parseEventBlock(block) {
                                    self.liveEvents.append(ev)
                                    if self.liveEvents.count > 120 {
                                        self.liveEvents.removeFirst(self.liveEvents.count - 120)
                                    }
                                    if ["start", "finish", "tool", "subagent", "message", "error"].contains(ev.kind) {
                                        await self.loadSessionDetail(id: sessionID)
                                    }
                                }
                                block.removeAll(keepingCapacity: true)
                            }
                        } else if !line.hasPrefix(":") {
                            block.append(line)
                        }
                    }
                } catch {
                    if Task.isCancelled { break }
                    try? await Task.sleep(for: .seconds(3))
                }
            }
        }
    }

    func stopEventStream() {
        sseTask?.cancel()
        sseTask = nil
    }

    func createSession(
        prompt: String,
        agent: String?,
        model: String?,
        effort: String?,
        project: String?,
        goal: Bool,
        maxRounds: Int?
    ) async -> String? {
        busyAction = true
        defer { busyAction = false }
        do {
            let res = try await api.createSession(
                CreateSessionRequest(
                    prompt: prompt.trimmingCharacters(in: .whitespacesAndNewlines),
                    agent: agent,
                    model: model,
                    effort: effort,
                    project: project,
                    goal: goal,
                    maxRounds: goal ? maxRounds : nil
                )
            )
            await refreshSessions()
            return res.sessionId
        } catch {
            handleError(error)
            return nil
        }
    }

    func sendFollowUp(sessionID: String, prompt: String) async {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        busyAction = true
        defer { busyAction = false }
        do {
            let res = try await api.sendFollowUp(sessionID: sessionID, payload: FollowUpRequest(prompt: trimmed))
            switch res.steered {
            case "live":
                bannerMessage = "Steered live agent"
            case "nextRound":
                bannerMessage = "Added note for next round"
            case "continued":
                bannerMessage = "Resumed held session"
            default:
                bannerMessage = res.queued > 0 ? "Queued (\(res.queued) pending)" : "Sent"
            }
            await loadSessionDetail(id: sessionID)
        } catch {
            handleError(error)
        }
    }

    func stopSession(id: String) async {
        do {
            _ = try await api.stopSession(id: id)
            bannerMessage = "Session stopped"
            await loadSessionDetail(id: id)
            await refreshSessions()
            await refreshFleet()
        } catch {
            handleError(error)
        }
    }

    func interruptSession(id: String) async {
        do {
            try await api.interruptSession(id: id)
            bannerMessage = "Interrupted to process queue"
            await loadSessionDetail(id: id)
        } catch {
            handleError(error)
        }
    }

    func switchModel(sessionID: String, agent: String?, model: String?, effort: String?) async {
        do {
            let res = try await api.switchModel(
                sessionID: sessionID,
                payload: SwitchModelRequest(agent: agent, model: model, effort: effort)
            )
            bannerMessage = "Switched to \(SlopcordFormat.agentName(res.agent))"
            await loadSessionDetail(id: sessionID)
            await refreshSessions()
        } catch {
            handleError(error)
        }
    }

    func savePrefs(agent: String?, effort: String?) async {
        do {
            prefs = try await api.updatePrefs(agent: agent, model: nil, effort: effort)
            bannerMessage = "Preferences saved"
        } catch {
            handleError(error)
        }
    }

    func toggleTaskPause(_ task: ScheduledTask) async {
        do {
            if task.enabled {
                try await api.pauseTask(id: task.id)
            } else {
                try await api.resumeTask(id: task.id)
            }
            await refreshTasks()
        } catch {
            handleError(error)
        }
    }

    func runTaskNow(_ task: ScheduledTask) async {
        do {
            try await api.runTaskNow(id: task.id)
            bannerMessage = "Queued immediate run"
            await refreshTasks()
        } catch {
            handleError(error)
        }
    }

    func deleteTask(_ task: ScheduledTask) async {
        do {
            try await api.deleteTask(id: task.id)
            await refreshTasks()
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
            prefs = demo.prefs
            sessions = demo.sessions
            activeDetail = demo.activeDetail
            liveEvents = demo.liveEvents
            status = demo.status
            agents = demo.agents
            projects = demo.projects
            stats = demo.stats
            tasks = demo.tasks
            switch screen {
            case "detail", "chat":
                demoInitialTab = 0
                demoOpenSessionID = demo.activeDetail.session.id
            case "fleet":
                demoInitialTab = 1
                demoOpenSessionID = nil
            case "stats":
                demoInitialTab = 2
                demoOpenSessionID = nil
            case "tasks":
                demoInitialTab = 3
                demoOpenSessionID = nil
            default:
                demoInitialTab = 0
                demoOpenSessionID = nil
            }
            signedIn = true
            initializing = false
            return true
        }
    #endif

    private func handleError(_ error: Error) {
        if let apiErr = error as? SlopcordAPIError, apiErr.isUnauthorized {
            stopEventStream()
            keychain.clear()
            tokenBox.current = nil
            signedIn = false
            authError = "Your session expired. Sign in with Discord again."
            return
        }
        bannerMessage = error.localizedDescription
    }
}

private final class TokenBox: @unchecked Sendable {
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
