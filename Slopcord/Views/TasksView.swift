import SlopcordKit
import SwiftUI

struct TasksView: View {
    @Environment(AppStore.self) private var store
    @Binding var showSettings: Bool

    var body: some View {
        NavigationStack {
            List {
                if store.tasks.isEmpty {
                    ContentUnavailableView(
                        "No Tasks",
                        systemImage: "clock",
                        description: Text("Scheduled reminders and recurring jobs appear here.")
                    )
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(store.tasks) { task in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Circle()
                                    .fill(task.enabled ? Color.green : Color.secondary.opacity(0.4))
                                    .frame(width: 7, height: 7)
                                Text(task.label)
                                    .font(.body.weight(.medium))
                                    .lineLimit(1)
                                Spacer()
                                Text(task.enabled ? "active" : "paused")
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                            Text(
                                [
                                    task.kind,
                                    task.runs > 0 ? "\(task.runs) runs" : nil,
                                    task.nextRunAt.map { "next \(SlopcordFormat.relativeTime($0))" },
                                ]
                                .compactMap { $0 }
                                .joined(separator: " · ")
                            )
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            if let summary = task.lastSummary, !summary.isEmpty {
                                Text(summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        .padding(.vertical, 4)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                Task { await store.deleteTask(task) }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            Button {
                                Task { await store.toggleTaskPause(task) }
                            } label: {
                                Label(
                                    task.enabled ? "Pause" : "Resume",
                                    systemImage: task.enabled ? "pause.fill" : "play.fill"
                                )
                            }
                            .tint(.orange)
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                Task { await store.runTaskNow(task) }
                            } label: {
                                Label("Run Now", systemImage: "play.fill")
                            }
                            .tint(.primary)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .refreshable {
                await store.refreshTasks()
            }
            .navigationTitle("Tasks")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ProfileToolbarButton(user: store.user) { showSettings = true }
                }
            }
        }
    }
}
