import Foundation

public struct AuthConfig: Codable, Sendable, Equatable {
    public let discordClientId: String
    public let oauthConfigured: Bool
    public let hasClientSecret: Bool
    public let pkceSupported: Bool
    public let publicUrl: String
    public let authorizePath: String
    public let redirectUri: String?
    public let appCallbackScheme: String
    public let version: String
}

public struct DiscordUser: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let username: String
    public let globalName: String?
    public let avatar: String?
    public let avatarUrl: String?

    public var displayName: String {
        if let globalName, !globalName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return globalName
        }
        return username
    }

    public init(
        id: String,
        username: String,
        globalName: String? = nil,
        avatar: String? = nil,
        avatarUrl: String? = nil
    ) {
        self.id = id
        self.username = username
        self.globalName = globalName
        self.avatar = avatar
        self.avatarUrl = avatarUrl
    }
}

public struct AuthTokenResponse: Codable, Sendable, Equatable {
    public let accessToken: String
    public let tokenType: String
    public let expiresAt: Int64
    public let user: DiscordUser
}

public struct DmLoginStartResponse: Codable, Sendable, Equatable {
    public let requestId: String
    public let pollSecret: String
    public let code: String
    public let expiresAt: Int64
}

public struct DmLoginPollResponse: Codable, Sendable, Equatable {
    public let status: String
    public let accessToken: String?
    public let tokenType: String?
    public let expiresAt: Int64?
    public let user: DiscordUser?
}

public struct UserPrefs: Codable, Sendable, Equatable {
    public var agent: String?
    public var models: [String: String?]?
    public var effort: String?

    public init(agent: String? = nil, models: [String: String?]? = nil, effort: String? = nil) {
        self.agent = agent
        self.models = models
        self.effort = effort
    }
}

public struct AuthMeResponse: Codable, Sendable, Equatable {
    public let user: DiscordUser
    public let expiresAt: Int64
    public let activeSessions: Int
    public let prefs: UserPrefs
}

public struct TokenUsage: Codable, Sendable, Equatable {
    public let input: Int64
    public let output: Int64
    public let cacheRead: Int64
    public let cacheWrite: Int64
    public let reasoning: Int64

    public var total: Int64 { input + output + cacheRead + cacheWrite }

    public init(
        input: Int64 = 0,
        output: Int64 = 0,
        cacheRead: Int64 = 0,
        cacheWrite: Int64 = 0,
        reasoning: Int64 = 0
    ) {
        self.input = input
        self.output = output
        self.cacheRead = cacheRead
        self.cacheWrite = cacheWrite
        self.reasoning = reasoning
    }
}

public struct ToolCall: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let summary: String
    public let status: String
}

public struct Subagent: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let parentId: String?
    public let name: String
    public let status: String
    public let activity: String?
    public let activities: [String]?
    public let tools: [ToolCall]?
    public let narration: [String]?
}

public struct JobSummary: Codable, Sendable, Equatable, Identifiable {
    public let id: Int
    public let agent: String
    public let model: String?
    public let effort: String?
    public let project: String
    public let workingDir: String
    public let user: String
    public let sessionId: String?
    public let threadId: String?
    public let goalKey: String?
    public let startTime: Int64
    public let steps: Int
    public let live: Bool
    public let steers: Int
    public let lastStep: String?
    public let runningForSeconds: Int64
    public let prompt: String
    public let usage: TokenUsage
    public let contextTokens: Int64?
    public let contextWindow: Int64?
    public let subagents: [Subagent]
}

public struct GoalSummary: Codable, Sendable, Equatable, Identifiable {
    public var id: String { key }
    public let key: String
    public let goal: String
    public let agent: String
    public let model: String?
    public let round: Int
    public let maxRounds: Int
    public let remaining: String
    public let status: String
    public let durationSeconds: Int64
    public let error: String?
    public let usage: TokenUsage
    public let waitingUntil: Int64?
    public let waitingReason: String?
}

public struct SystemSnapshot: Codable, Sendable, Equatable {
    public let cpuPercent: Double
    public let cores: Int
    public let load: [Double]
    public let memTotal: Int64
    public let memUsed: Int64
    public let swapTotal: Int64
    public let swapUsed: Int64
    public let hostUptimeSecs: Int64
    public let diskTotal: Int64
    public let diskUsed: Int64
    public let interfaces: [String]
    public let rxRate: Double
    public let txRate: Double
    public let rxTotal: Int64
    public let txTotal: Int64
    public let cpuHistory: [Double]
    public let netHistory: [Double]
}

public struct StatusResponse: Codable, Sendable, Equatable {
    public let version: String
    public let uptimeSeconds: Int64
    public let draining: Bool
    public let defaultAgent: String
    public let activeJobs: [JobSummary]
    public let activeGoals: [GoalSummary]
    public let heldThreads: Int
    public let queuedMessages: Int
    public let scheduledTasks: Int
    public let system: SystemSnapshot?
}

public struct HoldInfo: Codable, Sendable, Equatable {
    public let until: Int64
    public let kind: String
    public let reason: String
}

public struct LastRun: Codable, Sendable, Equatable {
    public let jobId: Int
    public let agent: String
    public let model: String?
    public let effort: String?
    public let status: String
    public let durationSeconds: Int64
    public let steps: Int
    public let usage: TokenUsage
    public let error: String?
    public let at: Int64
}

public struct SessionSummary: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let agent: String
    public let model: String?
    public let effort: String?
    public let project: String?
    public let workingDir: String?
    public let lastPrompt: String?
    public let lastUser: String?
    public let updatedAt: Int64
    public let status: String
    public let busy: Bool
    public let queueLength: Int
    public let activeJob: JobSummary?
    public let activeGoal: GoalSummary?
    public let hold: HoldInfo?
    public let lastRun: LastRun?
}

public struct JobDetail: Codable, Sendable, Equatable, Identifiable {
    public let id: Int
    public let agent: String
    public let model: String?
    public let effort: String?
    public let project: String
    public let status: String
    public let startTime: Int64
    public let durationSeconds: Int64
    public let live: Bool
    public let canSteer: Bool
    public let steps: [String]
    public let tools: [ToolCall]
    public let subagents: [Subagent]
    public let texts: [String]
    public let thinking: [String]
    public let answer: String
    public let error: String?
    public let usage: TokenUsage
    public let contextTokens: Int64?
    public let contextWindow: Int64?
}

public struct Exchange: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "\(at)-\(prompt.hashValue)" }
    public let agent: String
    public let user: String?
    public let prompt: String
    public let answer: String
    public let at: Int64
}

public struct QueueItem: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "\(at ?? 0)-\(prompt.hashValue)" }
    public let kind: String
    public let prompt: String
    public let agent: String?
    public let model: String?
    public let at: Int64?
}

public struct SessionDetail: Codable, Sendable, Equatable {
    public let session: SessionSummary
    public let activeJobDetail: JobDetail?
    public let queue: [QueueItem]
    public let history: [Exchange]
}

public struct CreateSessionRequest: Codable, Sendable {
    public let prompt: String
    public let agent: String?
    public let model: String?
    public let effort: String?
    public let project: String?
    public let goal: Bool
    public let maxRounds: Int?

    public init(
        prompt: String,
        agent: String? = nil,
        model: String? = nil,
        effort: String? = nil,
        project: String? = nil,
        goal: Bool = false,
        maxRounds: Int? = nil
    ) {
        self.prompt = prompt
        self.agent = agent
        self.model = model
        self.effort = effort
        self.project = project
        self.goal = goal
        self.maxRounds = maxRounds
    }
}

public struct CreateSessionResponse: Codable, Sendable, Equatable {
    public let sessionId: String
    public let title: String
    public let agent: String
    public let model: String?
    public let effort: String?
    public let project: String
    public let jobId: Int?
    public let goalKey: String?
    public let queued: Int
}

public struct FollowUpRequest: Codable, Sendable {
    public let prompt: String
    public let agent: String?
    public let model: String?
    public let effort: String?

    public init(prompt: String, agent: String? = nil, model: String? = nil, effort: String? = nil) {
        self.prompt = prompt
        self.agent = agent
        self.model = model
        self.effort = effort
    }
}

public struct FollowUpResponse: Codable, Sendable, Equatable {
    public let sessionId: String
    public let jobId: Int?
    public let queued: Int
    public let steered: String?
    public let round: Int?
    public let canInterrupt: Bool
    public let why: String?
}

public struct SwitchModelRequest: Codable, Sendable {
    public let agent: String?
    public let model: String?
    public let effort: String?

    public init(agent: String? = nil, model: String? = nil, effort: String? = nil) {
        self.agent = agent
        self.model = model
        self.effort = effort
    }
}

public struct SwitchModelResponse: Codable, Sendable, Equatable {
    public let agent: String
    public let model: String?
    public let effort: String?
    public let status: String
}

public struct StopSessionResponse: Codable, Sendable, Equatable {
    public let stoppedJob: Bool
    public let stoppedGoal: Bool
    public let cancelledHold: Bool
    public let clearedQueue: Int
}

public struct ModelInfo: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let label: String
    public let displayName: String
}

public struct AgentInfo: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let installed: Bool
    public let isDefault: Bool
    public let defaultModel: String?
    public let efforts: [String]
    public let models: [ModelInfo]
}

public struct ProjectInfo: Codable, Sendable, Equatable, Identifiable {
    public var id: String { name }
    public let name: String
    public let path: String
}

public struct UsageBucket: Codable, Sendable, Equatable, Identifiable {
    public var id: String { key }
    public let key: String
    public let runs: Int64
    public let botRuns: Int64
    public let cliSessions: Int64
    public let totalTokens: Int64
    public let usage: TokenUsage
}

public struct StatsResponse: Codable, Sendable, Equatable {
    public let daysWindow: Int?
    public let runs: Int64
    public let botRuns: Int64
    public let cliSessions: Int64
    public let succeeded: Int64
    public let failed: Int64
    public let cancelled: Int64
    public let durationSeconds: Int64
    public let totalTokens: Int64
    public let usage: TokenUsage
    public let energyKwh: Double
    public let oceanLiters: Double
    public let oceanScale: String
    public let agents: [UsageBucket]
    public let models: [UsageBucket]
    public let projects: [UsageBucket]
    public let daily: [UsageBucket]
}

public struct ScheduledTask: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let kind: String
    public let prompt: String
    public let title: String?
    public let channelId: String
    public let agent: String
    public let model: String?
    public let project: String?
    public let enabled: Bool
    public let nextRunAt: Int64?
    public let lastRunAt: Int64?
    public let lastStatus: String?
    public let lastSummary: String?
    public let runs: Int
    public let running: Bool?
    public let pendingRun: Bool?

    public var label: String {
        if let title, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return title
        }
        return String(prompt.prefix(48))
    }
}

public struct StreamEvent: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "\(at)-\(jobId)-\(kind)" }
    public let kind: String
    public let jobId: Int
    public let sessionId: String?
    public let agent: String
    public let text: String?
    public let tool: ToolCall?
    public let subagent: Subagent?
    public let status: String?
    public let answer: String?
    public let error: String?
    public let at: Int64
}

public struct APIErrorBody: Codable, Sendable {
    public let error: String
    public let message: String
}

public struct TranscribeResponse: Codable, Sendable, Equatable {
    public let transcript: String
    public let sttAvailable: Bool
    public let engine: String
}
