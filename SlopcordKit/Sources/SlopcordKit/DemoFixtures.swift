#if DEBUG
    import Foundation

    public struct DemoSnapshot: Sendable {
        public let user: DiscordUser
        public let prefs: UserPrefs
        public let sessions: [SessionSummary]
        public let activeDetail: SessionDetail
        public let liveEvents: [StreamEvent]
        public let status: StatusResponse
        public let agents: [AgentInfo]
        public let projects: [ProjectInfo]
        public let stats: StatsResponse
        public let tasks: [ScheduledTask]
    }

    public enum DemoFixtures {
        public static func make(nowMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) -> DemoSnapshot {
            let user = DiscordUser(
                id: "100000000000000001",
                username: "slop",
                globalName: "slop"
            )
            let prefs = UserPrefs(agent: "agy", models: nil, effort: "high")

            let liveTools: [ToolCall] = [
                ToolCall(id: "t1", name: "read_file", summary: "web/src/app.rs", status: "done"),
                ToolCall(id: "t2", name: "edit_file", summary: "web/src/sessions.rs", status: "done"),
                ToolCall(id: "t3", name: "run_command", summary: "cargo test --workspace", status: "running"),
            ]

            let liveJob = JobSummary(
                id: 42,
                agent: "agy",
                model: "gemini-3.1",
                effort: "high",
                project: "slopcord-rust",
                workingDir: "/home/slop/src/slopcord-rust",
                user: "slop",
                sessionId: "s-live",
                threadId: "s-live",
                goalKey: nil,
                startTime: nowMs - 38_000,
                steps: 6,
                live: true,
                steers: 0,
                lastStep: "Running cargo test --workspace",
                runningForSeconds: 38,
                prompt: "Verify Leptos 0.8 CSRF middleware and SSE reconnects",
                usage: TokenUsage(input: 18_400, output: 3_200, cacheRead: 19_600, cacheWrite: 0, reasoning: 2_100),
                contextTokens: 41_200,
                contextWindow: 200_000,
                subagents: []
            )

            let goalSummary = GoalSummary(
                key: "goal-ios",
                goal: "Build native iOS & Apple Watch clients with Discord SSO and verify in Xcode CI",
                agent: "claude",
                model: "opus",
                round: 2,
                maxRounds: 4,
                remaining: "Verify WatchConnectivity sync & simulator UI",
                status: "running",
                durationSeconds: 245,
                error: nil,
                usage: TokenUsage(
                    input: 42_000, output: 11_400, cacheRead: 68_000, cacheWrite: 4_200, reasoning: 6_500),
                waitingUntil: nil,
                waitingReason: nil
            )

            let liveSession = SessionSummary(
                id: "s-live",
                title: "Build Leptos 0.8 Web Portal",
                agent: "agy",
                model: "gemini-3.1",
                effort: "high",
                project: "slopcord-rust",
                workingDir: "/home/slop/src/slopcord-rust",
                lastPrompt: "Verify Leptos 0.8 CSRF middleware and SSE reconnects",
                lastUser: "slop",
                updatedAt: nowMs - 15_000,
                status: "running",
                busy: true,
                queueLength: 0,
                activeJob: liveJob,
                activeGoal: nil,
                hold: nil,
                lastRun: nil
            )

            let goalSession = SessionSummary(
                id: "s-goal",
                title: "Native iOS & Apple Watch Clients",
                agent: "claude",
                model: "opus",
                effort: "high",
                project: "slopcord-ios",
                workingDir: "/home/slop/src/slopcord-ios",
                lastPrompt: "Add Apple Watch voice recording and TTS playback",
                lastUser: "slop",
                updatedAt: nowMs - 180_000,
                status: "goal",
                busy: true,
                queueLength: 1,
                activeJob: nil,
                activeGoal: goalSummary,
                hold: nil,
                lastRun: nil
            )

            let idleSession = SessionSummary(
                id: "s-idle",
                title: "Upgrade NixOS Flake Inputs",
                agent: "codex",
                model: "gpt-5",
                effort: "medium",
                project: "nixfiles",
                workingDir: "/home/slop/src/nixfiles",
                lastPrompt: "Update nixpkgs, rebuild slopbox, and verify systemd units",
                lastUser: "slop",
                updatedAt: nowMs - 1_800_000,
                status: "idle",
                busy: false,
                queueLength: 0,
                activeJob: nil,
                activeGoal: nil,
                hold: nil,
                lastRun: LastRun(
                    jobId: 39,
                    agent: "codex",
                    model: "gpt-5",
                    effort: "medium",
                    status: "succeeded",
                    durationSeconds: 94,
                    steps: 11,
                    usage: TokenUsage(input: 12_500, output: 2_800, cacheRead: 24_000),
                    error: nil,
                    at: nowMs - 1_800_000
                )
            )

            let heldSession = SessionSummary(
                id: "s-held",
                title: "Audit Caddy Reverse Proxy Headers",
                agent: "agy",
                model: "gemini-3.1",
                effort: "medium",
                project: "nixfiles",
                workingDir: "/home/slop/src/nixfiles",
                lastPrompt: "Tighten CSP and HSTS on slopcord.freifick.net",
                lastUser: "slop",
                updatedAt: nowMs - 3_600_000,
                status: "held",
                busy: false,
                queueLength: 0,
                activeJob: nil,
                activeGoal: nil,
                hold: HoldInfo(until: nowMs + 900_000, kind: "confirm", reason: "Ready to switch nixfiles"),
                lastRun: nil
            )

            let sessions = [liveSession, goalSession, idleSession, heldSession]

            let liveJobDetail = JobDetail(
                id: 42,
                agent: "agy",
                model: "gemini-3.1",
                effort: "high",
                project: "slopcord-rust",
                status: "running",
                startTime: nowMs - 38_000,
                durationSeconds: 38,
                live: true,
                canSteer: true,
                steps: [
                    "Read web/src/app.rs",
                    "Patched SSE reconnect backoff",
                    "Running cargo test --workspace",
                ],
                tools: liveTools,
                subagents: [],
                texts: [
                    "Updated the Leptos 0.8 session stream to reconnect cleanly after proxy timeouts and verified CSRF headers on all POST routes. Running the workspace test suite now."
                ],
                thinking: ["Checking SSE event ordering and verifying __Host- cookie flags on HTTPS."],
                answer: "",
                error: nil,
                usage: liveJob.usage,
                contextTokens: 41_200,
                contextWindow: 200_000
            )

            let history: [Exchange] = [
                Exchange(
                    agent: "agy",
                    user: "slop",
                    prompt: "Wire Discord OAuth2 PKCE and live guild membership checks into the web portal",
                    answer:
                        "Implemented `/api/v1/auth/web/start` and `/callback` with `__Host-` HttpOnly session cookies, CSRF tokens, and live Discord guild + `allowedUsers` verification on every authenticated request.",
                    at: nowMs - 420_000
                ),
                Exchange(
                    agent: "agy",
                    user: "slop",
                    prompt: "Verify Leptos 0.8 CSRF middleware and SSE reconnects",
                    answer:
                        "Added exponential backoff on `/api/v1/events` and unit tests covering missing/mismatched `X-CSRF-Token` headers.",
                    at: nowMs - 95_000
                ),
            ]

            let activeDetail = SessionDetail(
                session: liveSession,
                activeJobDetail: liveJobDetail,
                queue: [],
                history: history
            )

            let liveEvents: [StreamEvent] = [
                StreamEvent(
                    kind: "tool",
                    jobId: 42,
                    sessionId: "s-live",
                    agent: "agy",
                    text: nil,
                    tool: liveTools[2],
                    subagent: nil,
                    status: "running",
                    answer: nil,
                    error: nil,
                    at: nowMs - 4_000
                )
            ]

            let system = SystemSnapshot(
                cpuPercent: 24.5,
                cores: 12,
                load: [1.42, 1.18, 0.96],
                memTotal: 34_359_738_368,
                memUsed: 12_884_901_888,
                swapTotal: 4_294_967_296,
                swapUsed: 134_217_728,
                hostUptimeSecs: 432_000,
                diskTotal: 214_748_364_800,
                diskUsed: 75_161_927_680,
                interfaces: ["ens18", "wg-dn42"],
                rxRate: 52_400,
                txRate: 18_900,
                rxTotal: 18_420_000_000,
                txTotal: 9_140_000_000,
                cpuHistory: [14, 18, 22, 19, 28, 31, 26, 24.5],
                netHistory: [24, 38, 45, 52, 41, 49, 52]
            )

            let status = StatusResponse(
                version: "0.2.0",
                uptimeSeconds: 14_160,
                draining: false,
                defaultAgent: "agy",
                activeJobs: [liveJob],
                activeGoals: [goalSummary],
                heldThreads: 1,
                queuedMessages: 1,
                scheduledTasks: 2,
                system: system
            )

            let agents: [AgentInfo] = [
                AgentInfo(
                    id: "agy",
                    name: "Antigravity",
                    installed: true,
                    isDefault: true,
                    defaultModel: "gemini-3.1",
                    efforts: ["low", "medium", "high"],
                    models: [
                        ModelInfo(id: "gemini-3.1", label: "Gemini 3.1 Pro", displayName: "Gemini 3.1 Pro"),
                        ModelInfo(id: "gemini-flash", label: "Gemini Flash", displayName: "Gemini Flash"),
                    ]
                ),
                AgentInfo(
                    id: "claude",
                    name: "Claude Code",
                    installed: true,
                    isDefault: false,
                    defaultModel: "opus",
                    efforts: ["medium", "high"],
                    models: [
                        ModelInfo(id: "opus", label: "Claude Opus", displayName: "Claude Opus"),
                        ModelInfo(id: "sonnet", label: "Claude Sonnet", displayName: "Claude Sonnet"),
                    ]
                ),
                AgentInfo(
                    id: "codex",
                    name: "Codex",
                    installed: true,
                    isDefault: false,
                    defaultModel: "gpt-5",
                    efforts: ["medium", "high"],
                    models: [
                        ModelInfo(id: "gpt-5", label: "GPT-5", displayName: "GPT-5")
                    ]
                ),
            ]

            let projects: [ProjectInfo] = [
                ProjectInfo(name: "slopcord-rust", path: "/home/slop/src/slopcord-rust"),
                ProjectInfo(name: "slopcord-ios", path: "/home/slop/src/slopcord-ios"),
                ProjectInfo(name: "slopcord-android", path: "/home/slop/src/slopcord-android"),
                ProjectInfo(name: "nixfiles", path: "/home/slop/src/nixfiles"),
            ]

            let dailyCounts: [(String, Int64)] = [
                ("Dec 10", 120_000), ("Dec 11", 185_000), ("Dec 12", 142_000), ("Dec 13", 230_000),
                ("Dec 14", 198_000), ("Dec 15", 310_000), ("Dec 16", 275_000), ("Dec 17", 215_000),
                ("Dec 18", 340_000), ("Dec 19", 290_000), ("Dec 20", 412_000), ("Dec 21", 365_000),
                ("Dec 22", 448_000), ("Dec 23", 390_000),
            ]

            let stats = StatsResponse(
                daysWindow: 30,
                runs: 148,
                botRuns: 112,
                cliSessions: 36,
                succeeded: 139,
                failed: 5,
                cancelled: 4,
                durationSeconds: 18_420,
                totalTokens: 3_920_000,
                usage: TokenUsage(
                    input: 1_180_000,
                    output: 340_000,
                    cacheRead: 2_210_000,
                    cacheWrite: 190_000,
                    reasoning: 245_000
                ),
                energyKwh: 1.42,
                oceanLiters: 2.84,
                oceanScale: "≈ 11 cups of water",
                agents: [
                    UsageBucket(
                        key: "agy", runs: 84, botRuns: 64, cliSessions: 20, totalTokens: 2_180_000, usage: TokenUsage()),
                    UsageBucket(
                        key: "claude", runs: 42, botRuns: 32, cliSessions: 10, totalTokens: 1_190_000,
                        usage: TokenUsage()),
                    UsageBucket(
                        key: "codex", runs: 22, botRuns: 16, cliSessions: 6, totalTokens: 550_000, usage: TokenUsage()),
                ],
                models: [],
                projects: [
                    UsageBucket(
                        key: "slopcord-rust", runs: 54, botRuns: 42, cliSessions: 12, totalTokens: 1_640_000,
                        usage: TokenUsage()),
                    UsageBucket(
                        key: "slopcord-ios", runs: 38, botRuns: 30, cliSessions: 8, totalTokens: 1_120_000,
                        usage: TokenUsage()),
                    UsageBucket(
                        key: "nixfiles", runs: 31, botRuns: 21, cliSessions: 10, totalTokens: 740_000,
                        usage: TokenUsage()),
                ],
                daily: dailyCounts.map { key, tok in
                    UsageBucket(key: key, runs: 10, botRuns: 8, cliSessions: 2, totalTokens: tok, usage: TokenUsage())
                }
            )

            let tasks: [ScheduledTask] = [
                ScheduledTask(
                    id: "task-hydra",
                    kind: "cron",
                    prompt: "Check Hydra evaluations for failing builds",
                    title: "Hydra CI watch",
                    channelId: "1",
                    agent: "agy",
                    model: "gemini-3.1",
                    project: "nixfiles",
                    enabled: true,
                    nextRunAt: nowMs + 1_800_000,
                    lastRunAt: nowMs - 1_800_000,
                    lastStatus: "ok",
                    lastSummary: "All 9 jobsets green",
                    runs: 42,
                    running: false,
                    pendingRun: false
                ),
                ScheduledTask(
                    id: "task-backup",
                    kind: "cron",
                    prompt: "Verify nightly NixOS backup health and disk headroom",
                    title: "Nightly disk check",
                    channelId: "1",
                    agent: "codex",
                    model: "gpt-5",
                    project: "nixfiles",
                    enabled: true,
                    nextRunAt: nowMs + 28_800_000,
                    lastRunAt: nowMs - 57_600_000,
                    lastStatus: "ok",
                    lastSummary: "65% free on /",
                    runs: 14,
                    running: false,
                    pendingRun: false
                ),
            ]

            return DemoSnapshot(
                user: user,
                prefs: prefs,
                sessions: sessions,
                activeDetail: activeDetail,
                liveEvents: liveEvents,
                status: status,
                agents: agents,
                projects: projects,
                stats: stats,
                tasks: tasks
            )
        }
    }
#endif
