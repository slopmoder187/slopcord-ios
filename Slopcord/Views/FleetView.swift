import SlopcordKit
import SwiftUI

struct FleetView: View {
    @Environment(AppStore.self) private var store
    @Binding var showSettings: Bool

    var body: some View {
        NavigationStack {
            List {
                if let status = store.status {
                    Section {
                        HStack(spacing: 0) {
                            SummaryStat(label: "Jobs", value: "\(status.activeJobs.count)")
                            Divider().frame(height: 28)
                            SummaryStat(label: "Goals", value: "\(status.activeGoals.count)")
                            Divider().frame(height: 28)
                            SummaryStat(label: "Queued", value: "\(status.queuedMessages)")
                        }
                        .padding(.vertical, 4)
                    }

                    if let sys = status.system {
                        Section("Host") {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(alignment: .center) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(String(format: "CPU %.1f%% · %d cores", sys.cpuPercent, sys.cores))
                                            .font(.subheadline.weight(.medium))
                                        if sys.load.count >= 3 {
                                            Text(
                                                String(
                                                    format: "load %.2f %.2f %.2f",
                                                    sys.load[0],
                                                    sys.load[1],
                                                    sys.load[2]
                                                )
                                            )
                                            .font(.caption.monospaced())
                                            .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    if sys.cpuHistory.count >= 2 {
                                        SparklineView(values: sys.cpuHistory, maxValue: 100)
                                            .frame(width: 92, height: 26)
                                    }
                                }

                                VitalsBar(
                                    label: "Memory",
                                    detail:
                                        "\(SlopcordFormat.bytes(sys.memUsed)) / \(SlopcordFormat.bytes(sys.memTotal))",
                                    fraction: sys.memTotal > 0 ? Double(sys.memUsed) / Double(sys.memTotal) : 0,
                                    tint: .accentColor
                                )
                                VitalsBar(
                                    label: "Disk /",
                                    detail:
                                        "\(SlopcordFormat.bytes(sys.diskUsed)) / \(SlopcordFormat.bytes(sys.diskTotal))",
                                    fraction: sys.diskTotal > 0 ? Double(sys.diskUsed) / Double(sys.diskTotal) : 0,
                                    tint: .teal
                                )

                                HStack {
                                    Text(
                                        "rx \(SlopcordFormat.rate(sys.rxRate)) · tx \(SlopcordFormat.rate(sys.txRate))")
                                    Spacer()
                                    Text("up \(SlopcordFormat.duration(sys.hostUptimeSecs))")
                                }
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    if !status.activeJobs.isEmpty {
                        Section("Running") {
                            ForEach(status.activeJobs) { job in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text("#\(job.id) \(SlopcordFormat.agentName(job.agent))")
                                            .font(.subheadline.weight(.medium))
                                        Text(job.project)
                                            .font(.caption.monospaced())
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        if let tid = job.threadId {
                                            Button(role: .destructive) {
                                                Task { await store.stopSession(id: tid) }
                                            } label: {
                                                Text("Stop")
                                                    .font(.caption.weight(.medium))
                                                    .foregroundStyle(.red)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    Text(job.lastStep ?? job.prompt)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    Text(
                                        "\(SlopcordFormat.duration(job.runningForSeconds)) · \(job.steps) steps · \(SlopcordFormat.tokens(job.usage.total)) tok"
                                    )
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.tertiary)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }

                if !store.agents.isEmpty {
                    Section("Agents") {
                        ForEach(store.agents) { agent in
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(agent.installed ? Color.green : Color.secondary.opacity(0.35))
                                    .frame(width: 7, height: 7)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(agent.name)
                                        .font(.subheadline.weight(.medium))
                                    Text(
                                        agent.installed
                                            ? (agent.defaultModel ?? "auto")
                                            : "not installed"
                                    )
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if agent.isDefault {
                                    Text("default")
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.plain)
            .refreshable {
                await store.refreshFleet()
            }
            .navigationTitle("Fleet")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ProfileToolbarButton(user: store.user) { showSettings = true }
                }
            }
        }
    }
}

private struct SummaryStat: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.monospacedDigit().weight(.semibold))
                .foregroundStyle(.primary)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct VitalsBar: View {
    let label: String
    let detail: String
    let fraction: Double
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(label)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(detail)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(tint.opacity(0.16))
                    Capsule()
                        .fill(tint)
                        .frame(width: geo.size.width * min(max(fraction, 0), 1))
                }
            }
            .frame(height: 5)
        }
    }
}

private struct SparklineView: View {
    let values: [Double]
    let maxValue: Double

    var body: some View {
        GeometryReader { geo in
            Path { path in
                guard values.count >= 2 else { return }
                let step = geo.size.width / CGFloat(values.count - 1)
                let top = max(maxValue, 1)
                for (idx, value) in values.enumerated() {
                    let x = CGFloat(idx) * step
                    let norm = min(max(value / top, 0), 1)
                    let y = geo.size.height - (CGFloat(norm) * geo.size.height)
                    if idx == 0 {
                        path.move(to: CGPoint(x: x, y: y))
                    } else {
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
            }
            .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
    }
}
