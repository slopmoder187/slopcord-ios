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
                        HStack(spacing: 12) {
                            MetricTile(label: "Active Jobs", value: "\(status.activeJobs.count)", tint: .green)
                            MetricTile(label: "Goals", value: "\(status.activeGoals.count)", tint: .purple)
                            MetricTile(label: "Queued", value: "\(status.queuedMessages)", tint: .accentColor)
                        }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    }

                    if let sys = status.system {
                        Section("Host Vitals") {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(String(format: "CPU %.1f%% (%d cores)", sys.cpuPercent, sys.cores))
                                            .font(.subheadline.weight(.semibold))
                                        if sys.load.count >= 3 {
                                            Text(
                                                String(
                                                    format: "Load %.2f / %.2f / %.2f",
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
                                            .frame(width: 96, height: 28)
                                    }
                                }

                                VitalsBar(
                                    label: "Memory",
                                    detail:
                                        "\(SlopcordFormat.bytes(sys.memUsed)) / \(SlopcordFormat.bytes(sys.memTotal))",
                                    fraction: sys.memTotal > 0 ? Double(sys.memUsed) / Double(sys.memTotal) : 0
                                )
                                VitalsBar(
                                    label: "Disk /",
                                    detail:
                                        "\(SlopcordFormat.bytes(sys.diskUsed)) / \(SlopcordFormat.bytes(sys.diskTotal))",
                                    fraction: sys.diskTotal > 0 ? Double(sys.diskUsed) / Double(sys.diskTotal) : 0
                                )

                                HStack {
                                    Text("Net ↓ \(SlopcordFormat.rate(sys.rxRate))")
                                    Spacer()
                                    Text("↑ \(SlopcordFormat.rate(sys.txRate))")
                                }
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)

                                Text(
                                    "Host up \(SlopcordFormat.duration(sys.hostUptimeSecs)) · Bot up \(SlopcordFormat.duration(status.uptimeSeconds))"
                                )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    if !status.activeJobs.isEmpty {
                        Section("Running Jobs") {
                            ForEach(status.activeJobs) { job in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text("#\(job.id) · \(SlopcordFormat.agentName(job.agent)) (\(job.project))")
                                            .font(.subheadline.weight(.semibold))
                                        Spacer()
                                        if let tid = job.threadId {
                                            Button(role: .destructive) {
                                                Task { await store.stopSession(id: tid) }
                                            } label: {
                                                Image(systemName: "stop.circle.fill")
                                                    .foregroundStyle(.red)
                                            }
                                            .buttonStyle(.plain)
                                            .accessibilityLabel("Stop job")
                                        }
                                    }
                                    Text(job.lastStep ?? job.prompt)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                    Text(
                                        "\(SlopcordFormat.duration(job.runningForSeconds)) · \(job.steps) steps · \(SlopcordFormat.tokens(job.usage.total)) tok"
                                    )
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }

                if !store.agents.isEmpty {
                    Section("Agents") {
                        ForEach(store.agents) { agent in
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(agent.installed ? Color.green : Color.secondary.opacity(0.4))
                                    .frame(width: 9, height: 9)
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(agent.name)
                                            .font(.subheadline.weight(.semibold))
                                        if agent.isDefault {
                                            BadgePill(text: "Default", tint: .accentColor)
                                        }
                                    }
                                    Text(
                                        agent.installed
                                            ? "\(agent.models.count) model(s) · \(agent.defaultModel ?? "auto")"
                                            : "Not installed"
                                    )
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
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

private struct MetricTile: View {
    let label: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(tint)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct VitalsBar: View {
    let label: String
    let detail: String
    let fraction: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.caption.weight(.medium))
                Spacer()
                Text(detail)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: min(max(fraction, 0), 1))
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
