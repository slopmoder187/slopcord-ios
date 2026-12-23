import SlopcordKit
import SwiftUI

private enum SessionFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case active = "Active"
    case goals = "Goals"
    case idle = "Idle"

    var id: String { rawValue }
}

struct SessionsView: View {
    @Environment(AppStore.self) private var store
    @Binding var showSettings: Bool
    @State private var searchText = ""
    @State private var filter: SessionFilter = .all
    @State private var showNewSession = false
    @State private var navigationPath: [String] = []

    private var filteredSessions: [SessionSummary] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.sessions.filter { session in
            let matchesFilter: Bool =
                switch filter {
                case .all:
                    true
                case .active:
                    session.busy || session.hold != nil
                case .goals:
                    session.activeGoal != nil || session.status == "goal"
                case .idle:
                    !session.busy && session.hold == nil
                }
            let matchesQuery =
                q.isEmpty
                || session.title.lowercased().contains(q)
                || session.agent.lowercased().contains(q)
                || (session.project?.lowercased().contains(q) ?? false)
                || (session.lastPrompt?.lowercased().contains(q) ?? false)
            return matchesFilter && matchesQuery
        }
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            List {
                if filteredSessions.isEmpty {
                    ContentUnavailableView(
                        store.sessions.isEmpty ? "No Sessions" : "No Matches",
                        systemImage: "terminal",
                        description: Text("Start a new session with +.")
                    )
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(filteredSessions) { session in
                        NavigationLink(value: session.id) {
                            SessionRow(session: session)
                        }
                        .swipeActions(edge: .trailing) {
                            if session.busy || session.hold != nil {
                                Button(role: .destructive) {
                                    Task { await store.stopSession(id: session.id) }
                                } label: {
                                    Label("Stop", systemImage: "stop.fill")
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.plain)
            .searchable(text: $searchText, prompt: "Search")
            .refreshable {
                await store.refreshSessions()
            }
            .navigationTitle("Sessions")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ProfileToolbarButton(user: store.user) {
                        showSettings = true
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Menu {
                        Picker("Filter", selection: $filter) {
                            ForEach(SessionFilter.allCases) { item in
                                Text(item.rawValue).tag(item)
                            }
                        }
                    } label: {
                        Image(
                            systemName: filter == .all
                                ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                    }
                    .accessibilityLabel("Filter sessions")

                    Button {
                        showNewSession = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("New session")
                }
            }
            .navigationDestination(for: String.self) { sessionID in
                SessionDetailView(sessionID: sessionID)
                    .toolbarVisibility(.hidden, for: .tabBar)
            }
            .sheet(isPresented: $showNewSession) {
                NewSessionSheet { createdID in
                    showNewSession = false
                    navigationPath.append(createdID)
                }
                .environment(store)
            }
            #if DEBUG
                .task {
                    if store.isDemoMode, let id = store.demoOpenSessionID, navigationPath.isEmpty {
                        try? await Task.sleep(for: .milliseconds(350))
                        if navigationPath.isEmpty {
                            navigationPath = [id]
                        }
                    }
                }
            #endif
        }
    }
}

private struct SessionRow: View {
    let session: SessionSummary

    private var statusColor: Color {
        switch session.status.lowercased() {
        case "running":
            return .green
        case "goal":
            return .primary
        case "held":
            return .orange
        case "failed", "error":
            return .red
        default:
            return Color.secondary.opacity(0.35)
        }
    }

    private var metaLine: String {
        var parts: [String] = [SlopcordFormat.agentName(session.agent)]
        if let project = session.project, !project.isEmpty {
            parts.append(project)
        }
        if let goal = session.activeGoal {
            parts.append("R\(goal.round)/\(goal.maxRounds)")
        }
        if session.queueLength > 0 {
            parts.append("+\(session.queueLength)q")
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 7, height: 7)
                    .alignmentGuide(.firstTextBaseline) { d in d[VerticalAlignment.center] + 3 }
                Text(session.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(SlopcordFormat.relativeTime(session.updatedAt))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.tertiary)
            }

            Text(metaLine)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.leading, 14)

            if let subtitle = session.activeJob?.lastStep ?? session.hold.map({ "Held: \($0.reason)" })
                ?? session.lastPrompt,
                !subtitle.isEmpty
            {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.leading, 14)
            }
        }
        .padding(.vertical, 5)
    }
}

struct BadgePill: View {
    let text: String
    let tint: Color

    var body: some View {
        Text(text)
            .font(.caption2.monospaced())
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .overlay(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .strokeBorder(tint.opacity(0.45), lineWidth: 1)
            )
            .foregroundStyle(tint)
            .lineLimit(1)
    }
}
