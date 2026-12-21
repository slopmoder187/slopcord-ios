import Foundation

public enum SlopcordFormat {
    public static func tokens(_ n: Int64) -> String {
        let d = Double(n)
        if n < 1_000 {
            return "\(n)"
        }
        if n < 1_000_000 {
            return String(format: "%.1fk", d / 1e3)
        }
        if n < 1_000_000_000 {
            return String(format: "%.1fM", d / 1e6)
        }
        return String(format: "%.2fB", d / 1e9)
    }

    public static func bytes(_ b: Int64) -> String {
        let d = Double(b)
        if b < 1_000 {
            return "\(b) B"
        }
        if b < 1_000_000 {
            return String(format: "%.1f kB", d / 1e3)
        }
        if b < 1_000_000_000 {
            return String(format: "%.1f MB", d / 1e6)
        }
        if b < 1_000_000_000_000 {
            return String(format: "%.1f GB", d / 1e9)
        }
        return String(format: "%.2f TB", d / 1e12)
    }

    public static func rate(_ bytesPerSecond: Double) -> String {
        let bits = bytesPerSecond * 8.0
        if bits < 1e3 {
            return "\(Int64(bits)) bit/s"
        }
        if bits < 1e6 {
            return String(format: "%.1f kbit/s", bits / 1e3)
        }
        if bits < 1e9 {
            return String(format: "%.1f Mbit/s", bits / 1e6)
        }
        return String(format: "%.2f Gbit/s", bits / 1e9)
    }

    public static func duration(_ seconds: Int64) -> String {
        if seconds < 60 {
            return "\(seconds)s"
        }
        let mins = seconds / 60
        let secs = seconds % 60
        if mins < 60 {
            return "\(mins)m \(secs)s"
        }
        let hours = mins / 60
        let remMins = mins % 60
        if hours < 24 {
            return "\(hours)h \(remMins)m"
        }
        let days = hours / 24
        return "\(days)d \(hours % 24)h"
    }

    public static func relativeTime(_ epochMs: Int64, nowMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000))
        -> String
    {
        guard epochMs > 0 else {
            return ""
        }
        let diff = (nowMs - epochMs) / 1000
        if diff < 0 {
            return "in \(duration(-diff))"
        }
        if diff < 45 {
            return "just now"
        }
        if diff < 3600 {
            return "\(diff / 60)m ago"
        }
        if diff < 86_400 {
            return "\(diff / 3600)h ago"
        }
        return "\(diff / 86_400)d ago"
    }

    public static func agentName(_ id: String) -> String {
        switch id.lowercased() {
        case "agy":
            return "Antigravity"
        case "claude":
            return "Claude Code"
        case "codex":
            return "Codex CLI"
        case "pi":
            return "Pi"
        case "free":
            return "FreeLLMAPI"
        case "maki":
            return "Maki"
        case "opencode":
            return "OpenCode"
        default:
            return id
        }
    }
}
