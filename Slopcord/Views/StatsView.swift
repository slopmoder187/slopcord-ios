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
                        Text("7 Days").tag(7)
                        Text("30 Days").tag(30)
                        Text("All Time").tag(0)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .onChange(of: windowDays) { _, newValue in
                        Task {
                            await store.refreshStats(days: newValue == 0 ? nil : newValue)
                        }
                    }
                }

                if let stats = store.stats {
                    Section("Overview") {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(SlopcordFormat.tokens(stats.totalTokens))
                                        .font(.title.bold())
                                        .foregroundStyle(Color.accentColor)
                                    Text("Total tokens · \(stats.runs) runs")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(String(format: "%.2f L", stats.oceanLiters))
                                        .font(.title3.weight(.semibold))
                                    Text(String(format: "%.2f kWh", stats.energyKwh))
                                        .font(.caption.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                            }

                            let totalIn = stats.usage.input + stats.usage.cacheRead + stats.usage.cacheWrite
                            let cachePct = totalIn > 0 ? Double(stats.usage.cacheRead) * 100.0 / Double(totalIn) : 0
                            Text(
                                String(
                                    format: "In %@ · Out %@ · Cache %.0f%% · Thinking %@",
                                    SlopcordFormat.tokens(stats.usage.input),
                                    SlopcordFormat.tokens(stats.usage.output),
                                    cachePct,
                                    SlopcordFormat.tokens(stats.usage.reasoning)
                                )
                            )
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)

                            if !stats.oceanScale.isEmpty {
                                Text(stats.oceanScale)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    if !stats.daily.isEmpty {
                        Section("14-Day Token Pulse") {
                            let maxTok = max(stats.daily.map(\.totalTokens).max() ?? 1, 1)
                            VStack(spacing: 8) {
                                HStack(alignment: .bottom, spacing: 4) {
                                    ForEach(stats.daily) { day in
                                        let ratio = max(Double(day.totalTokens) / Double(maxTok), 0.06)
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .fill(Color.accentColor)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 68 * ratio)
                                    }
                                }
                                .frame(height: 72, alignment: .bottom)
                                HStack {
                                    Text(stats.daily.first?.key ?? "")
                                    Spacer()
                                    Text(stats.daily.last?.key ?? "")
                                }
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    if !stats.agents.isEmpty {
                        Section("By Agent") {
                            BreakdownRows(buckets: stats.agents, total: stats.totalTokens)
                        }
                    }

                    if !stats.projects.isEmpty {
                        Section("Top Projects") {
                            BreakdownRows(buckets: Array(stats.projects.prefix(6)), total: stats.totalTokens)
                        }
                    }
                } else {
                    ContentUnavailableView(
                        "No Stats Loaded",
                        systemImage: "chart.bar.xaxis",
                        description: Text("Pull to refresh usage statistics.")
                    )
                    .listRowBackground(Color.clear)
                }
            }
            .listStyle(.insetGrouped)
            .refreshable {
                await store.refreshStats(days: windowDays == 0 ? nil : windowDays)
            }
            .navigationTitle("Stats")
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
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(SlopcordFormat.agentName(bucket.key))
                        .font(.subheadline)
                        .lineLimit(1)
                    Spacer()
                    Text("\(SlopcordFormat.tokens(bucket.totalTokens)) (\(Int(share * 100))%)")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: share)
            }
            .padding(.vertical, 2)
        }
    }
}
