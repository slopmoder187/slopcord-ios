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
                        "No Scheduled Tasks",
                        systemImage: "clock.badge.checkmark",
                        description: Text("Reminders, recurring jobs, and watches appear here.")
                    )
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(store.tasks) { task in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(task.label)
                                    .font(.headline)
                                    .lineLimit(1)
                                Spacer()
                                BadgePill(
                                    text: task.enabled ? "Active" : "Paused",
                                    tint: task.enabled ? .green : .orange
                                )
                            }
                            HStack(spacing: 6) {
                                BadgePill(text: task.kind, tint: .secondary)
                                if task.runs > 0 {
                                    BadgePill(text: "\(task.runs) runs", tint: .accentColor)
                                }
                            }
                            if let summary = task.lastSummary, !summary.isEmpty {
                                Text(summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            if let next = task.nextRunAt {
                                Text("Next: \(SlopcordFormat.relativeTime(next))")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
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
                                Label("Run Now", systemImage: "bolt.fill")
                            }
                            .tint(.accentColor)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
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
