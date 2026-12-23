import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

public enum SlopcordAPIError: Error, LocalizedError, Sendable, Equatable {
    case invalidURL(String)
    case unauthorized(String)
    case httpError(statusCode: Int, code: String, message: String)
    case network(String)
    case decoding(String)

    public var isUnauthorized: Bool {
        if case .unauthorized = self {
            return true
        }
        if case .httpError(let status, _, _) = self, status == 401 {
            return true
        }
        return false
    }

    public var errorDescription: String? {
        switch self {
        case .invalidURL(let url):
            return "Invalid URL: \(url)"
        case .unauthorized(let msg):
            return msg
        case .httpError(_, _, let msg):
            return msg
        case .network(let msg):
            return msg
        case .decoding(let msg):
            return msg
        }
    }
}

public enum SSEParser {
    public static func parseEventBlock(_ lines: [String], decoder: JSONDecoder = JSONDecoder()) -> StreamEvent? {
        var eventName = ""
        var dataLines: [String] = []
        for line in lines {
            if line.hasPrefix("event:") {
                eventName = line.dropFirst("event:".count).trimmingCharacters(in: .whitespaces)
            } else if line.hasPrefix("data:") {
                dataLines.append(line.dropFirst("data:".count).trimmingCharacters(in: .whitespaces))
            }
        }
        guard eventName == "job_event", !dataLines.isEmpty else {
            return nil
        }
        let joined = dataLines.joined(separator: "\n")
        guard let data = joined.data(using: .utf8) else {
            return nil
        }
        return try? decoder.decode(StreamEvent.self, from: data)
    }
}

public final class SlopcordAPI: Sendable {
    public let baseURL: String
    private let tokenProvider: @Sendable () -> String?
    private let session: URLSession

    public init(
        baseURL: String,
        session: URLSession = .shared,
        tokenProvider: @escaping @Sendable () -> String?
    ) {
        self.baseURL = PKCEAuth.normalizeServerURL(baseURL)
        self.session = session
        self.tokenProvider = tokenProvider
    }

    public func getAuthConfig() async throws -> AuthConfig {
        try await request("GET", path: "/api/v1/auth/config", authenticated: false)
    }

    private struct ExchangePayload: Encodable {
        let code: String
        let codeVerifier: String
        let deviceName: String?
    }

    public func exchangeCode(code: String, codeVerifier: String, deviceName: String) async throws -> AuthTokenResponse {
        try await request(
            "POST",
            path: "/api/v1/auth/exchange",
            body: ExchangePayload(code: code, codeVerifier: codeVerifier, deviceName: deviceName),
            authenticated: false
        )
    }

    private struct DmStartPayload: Encodable {
        let username: String
        let deviceName: String
    }

    public func dmLoginStart(username: String, deviceName: String) async throws -> DmLoginStartResponse {
        try await request(
            "POST",
            path: "/api/v1/auth/discord/dm-start",
            body: DmStartPayload(username: username, deviceName: deviceName),
            authenticated: false
        )
    }

    private struct DmPollPayload: Encodable {
        let requestId: String
        let pollSecret: String
        let flow: String
        let deviceName: String
    }

    public func dmLoginPoll(
        requestId: String,
        pollSecret: String,
        deviceName: String
    ) async throws -> DmLoginPollResponse {
        try await request(
            "POST",
            path: "/api/v1/auth/discord/dm-poll",
            body: DmPollPayload(
                requestId: requestId,
                pollSecret: pollSecret,
                flow: "native",
                deviceName: deviceName
            ),
            authenticated: false
        )
    }

    public func getMe() async throws -> AuthMeResponse {
        try await request("GET", path: "/api/v1/auth/me")
    }

    private struct PrefsPatch: Encodable {
        let agent: String?
        let model: String?
        let effort: String?
    }

    public func updatePrefs(agent: String?, model: String?, effort: String?) async throws -> UserPrefs {
        try await request(
            "PATCH",
            path: "/api/v1/auth/prefs",
            body: PrefsPatch(agent: agent, model: model, effort: effort)
        )
    }

    public func logout() async {
        struct Empty: Encodable {}
        _ = try? await requestRaw("POST", path: "/api/v1/auth/logout", bodyData: Data("{}".utf8), authenticated: true)
    }

    public func getStatus() async throws -> StatusResponse {
        try await request("GET", path: "/api/v1/status")
    }

    public func listSessions(limit: Int = 60) async throws -> [SessionSummary] {
        try await request("GET", path: "/api/v1/sessions?limit=\(limit)")
    }

    public func getSession(id: String) async throws -> SessionDetail {
        try await request("GET", path: "/api/v1/sessions/\(encodeSegment(id))")
    }

    public func createSession(_ payload: CreateSessionRequest) async throws -> CreateSessionResponse {
        try await request("POST", path: "/api/v1/sessions", body: payload)
    }

    public func sendFollowUp(sessionID: String, payload: FollowUpRequest) async throws -> FollowUpResponse {
        try await request("POST", path: "/api/v1/sessions/\(encodeSegment(sessionID))/messages", body: payload)
    }

    public func stopSession(id: String) async throws -> StopSessionResponse {
        try await request("POST", path: "/api/v1/sessions/\(encodeSegment(id))/stop", body: EmptyBody())
    }

    public func interruptSession(id: String) async throws {
        _ = try await requestRaw(
            "POST",
            path: "/api/v1/sessions/\(encodeSegment(id))/interrupt",
            bodyData: Data("{}".utf8),
            authenticated: true
        )
    }

    public func switchModel(sessionID: String, payload: SwitchModelRequest) async throws -> SwitchModelResponse {
        try await request("PATCH", path: "/api/v1/sessions/\(encodeSegment(sessionID))/model", body: payload)
    }

    public func listAgents(refresh: Bool = false) async throws -> [AgentInfo] {
        try await request("GET", path: refresh ? "/api/v1/agents?refresh=true" : "/api/v1/agents")
    }

    public func listProjects() async throws -> [ProjectInfo] {
        try await request("GET", path: "/api/v1/projects")
    }

    public func getStats(days: Int? = 30) async throws -> StatsResponse {
        let path = days.map { "/api/v1/stats?days=\($0)" } ?? "/api/v1/stats"
        return try await request("GET", path: path)
    }

    public func listTasks() async throws -> [ScheduledTask] {
        try await request("GET", path: "/api/v1/tasks")
    }

    public func pauseTask(id: String) async throws {
        _ = try await requestRaw(
            "POST",
            path: "/api/v1/tasks/\(encodeSegment(id))/pause",
            bodyData: Data("{}".utf8),
            authenticated: true
        )
    }

    public func resumeTask(id: String) async throws {
        _ = try await requestRaw(
            "POST",
            path: "/api/v1/tasks/\(encodeSegment(id))/resume",
            bodyData: Data("{}".utf8),
            authenticated: true
        )
    }

    public func runTaskNow(id: String) async throws {
        _ = try await requestRaw(
            "POST",
            path: "/api/v1/tasks/\(encodeSegment(id))/run",
            bodyData: Data("{}".utf8),
            authenticated: true
        )
    }

    public func deleteTask(id: String) async throws {
        _ = try await requestRaw(
            "DELETE", path: "/api/v1/tasks/\(encodeSegment(id))", bodyData: nil, authenticated: true)
    }

    public func transcribeAudio(data: Data, contentType: String = "audio/wav") async throws -> TranscribeResponse {
        let raw = try await requestRaw(
            "POST",
            path: "/api/v1/voice/transcribe",
            bodyData: data,
            authenticated: true,
            contentType: contentType
        )
        do {
            return try JSONDecoder().decode(TranscribeResponse.self, from: raw)
        } catch {
            throw SlopcordAPIError.decoding("Failed to decode transcript: \(error.localizedDescription)")
        }
    }

    private struct TTSRequest: Encodable {
        let text: String
    }

    public func synthesizeSpeech(text: String) async throws -> Data {
        let encoded = try JSONEncoder().encode(TTSRequest(text: text))
        return try await requestRaw(
            "POST",
            path: "/api/v1/voice/tts",
            bodyData: encoded,
            authenticated: true,
            accept: "audio/mpeg"
        )
    }

    public func eventsURLRequest(sessionID: String? = nil) throws -> URLRequest {
        let path: String
        if let sessionID {
            path = "/api/v1/events?session_id=\(encodeSegment(sessionID))"
        } else {
            path = "/api/v1/events"
        }
        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw SlopcordAPIError.invalidURL("\(baseURL)\(path)")
        }
        guard let token = tokenProvider(), !token.isEmpty else {
            throw SlopcordAPIError.unauthorized("Not signed in")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return req
    }

    private struct EmptyBody: Encodable {}

    private func request<T: Decodable>(
        _ method: String,
        path: String,
        authenticated: Bool = true
    ) async throws -> T {
        let data = try await requestRaw(method, path: path, bodyData: nil, authenticated: authenticated)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw SlopcordAPIError.decoding("Failed to decode response: \(error.localizedDescription)")
        }
    }

    private func request<B: Encodable, T: Decodable>(
        _ method: String,
        path: String,
        body: B,
        authenticated: Bool = true
    ) async throws -> T {
        let encoded = try JSONEncoder().encode(body)
        let data = try await requestRaw(method, path: path, bodyData: encoded, authenticated: authenticated)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw SlopcordAPIError.decoding("Failed to decode response: \(error.localizedDescription)")
        }
    }

    private func requestRaw(
        _ method: String,
        path: String,
        bodyData: Data?,
        authenticated: Bool,
        contentType: String = "application/json; charset=utf-8",
        accept: String = "application/json"
    ) async throws -> Data {
        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw SlopcordAPIError.invalidURL("\(baseURL)\(path)")
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 30
        req.setValue(accept, forHTTPHeaderField: "Accept")
        if authenticated {
            guard let token = tokenProvider(), !token.isEmpty else {
                throw SlopcordAPIError.unauthorized("Not signed in")
            }
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let bodyData {
            req.httpBody = bodyData
            req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: req)
        } catch {
            throw SlopcordAPIError.network(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            throw SlopcordAPIError.network("Unexpected non-HTTP response")
        }
        if (200...299).contains(http.statusCode) {
            return data
        }
        let body = try? JSONDecoder().decode(APIErrorBody.self, from: data)
        let message = body?.message ?? "Server returned HTTP \(http.statusCode)"
        if http.statusCode == 401 {
            throw SlopcordAPIError.unauthorized(message)
        }
        throw SlopcordAPIError.httpError(
            statusCode: http.statusCode,
            code: body?.error ?? "http_\(http.statusCode)",
            message: message
        )
    }

    private func encodeSegment(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? value
    }
}
