import SlopcordKit
import SwiftUI

struct StatsView: View {
    @Environment(AppStore.self) private var store
    @Binding var showSettings: Bool
    @State private var windowDays: Int = 30

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Window", selection: $windowDays) {
                        Text("7d").tag(7)
                        Text("30d").tag(30)
                        Text("All").tag(0)
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden)
                    .onChange(of: windowDays) { _, newValue in
                        Task {
                            await store.refreshStats(days: newValue == 0 ? nil : newValue)
                        }
                    }
                }

                if let stats = store.stats {
                    Section("Summary") {
                        let totalIn = stats.usage.input + stats.usage.cacheRead + stats.usage.cacheWrite
                        let cachePct = totalIn > 0 ? Double(stats.usage.cacheRead) * 100.0 / Double(totalIn) : 0
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(SlopcordFormat.tokens(stats.totalTokens))
                                    .font(.title2.monospacedDigit().weight(.semibold))
                                Text("tokens")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(stats.runs) runs")
                                    .font(.subheadline.monospaced())
                                    .foregroundStyle(.secondary)
                            }

                            Text(
                                String(
                                    format: "in %@ · out %@ · cache %.0f%% · est %.2f kWh",
                                    SlopcordFormat.tokens(stats.usage.input),
                                    SlopcordFormat.tokens(stats.usage.output),
                                    cachePct,
                                    stats.energyKwh
                                )
                            )
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }

                    if !stats.daily.isEmpty {
                        Section("Daily tokens") {
                            let maxTok = max(stats.daily.map(\.totalTokens).max() ?? 1, 1)
                            VStack(spacing: 8) {
                                HStack(alignment: .bottom, spacing: 4) {
                                    ForEach(stats.daily) { day in
                                        let ratio = max(Double(day.totalTokens) / Double(maxTok), 0.05)
                                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                                            .fill(Color.accentColor.opacity(0.85))
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 58 * ratio)
                                    }
                                }
                                .frame(height: 62, alignment: .bottom)
                                HStack {
                                    Text(stats.daily.first?.key ?? "")
                                    Spacer()
                                    Text(stats.daily.last?.key ?? "")
                                }
                                .font(.caption2.monospaced())
                                .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    if !stats.agents.isEmpty {
                        Section("By agent") {
                            BreakdownRows(buckets: stats.agents, total: stats.totalTokens)
                        }
                    }

                    if !stats.projects.isEmpty {
                        Section("By project") {
                            BreakdownRows(buckets: Array(stats.projects.prefix(6)), total: stats.totalTokens)
                        }
                    }
                } else {
                    ContentUnavailableView(
                        "No Stats",
                        systemImage: "chart.bar",
                        description: Text("Pull to refresh usage data.")
                    )
                    .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .refreshable {
                await store.refreshStats(days: windowDays == 0 ? nil : windowDays)
            }
            .navigationTitle("Usage")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ProfileToolbarButton(user: store.user) { showSettings = true }
                }
            }
        }
    }
}

private struct BreakdownRows: View {
    let buckets: [UsageBucket]
    let total: Int64

    var body: some View {
        let denom = max(Double(total), 1)
        ForEach(buckets) { bucket in
            let share = min(max(Double(bucket.totalTokens) / denom, 0), 1)
            HStack {
                Text(SlopcordFormat.agentName(bucket.key))
                    .font(.subheadline)
                    .lineLimit(1)
                Spacer()
                Text(SlopcordFormat.tokens(bucket.totalTokens))
                    .font(.subheadline.monospacedDigit())
                Text("\(Int(share * 100))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 36, alignment: .trailing)
            }
        }
    }
}
