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
                Section {
                    Picker("Filter", selection: $filter) {
                        ForEach(SessionFilter.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                }

                if filteredSessions.isEmpty {
                    ContentUnavailableView(
                        store.sessions.isEmpty ? "No Sessions Yet" : "No Matching Sessions",
                        systemImage: "sparkles",
                        description: Text("Tap + to launch a new agent task or autonomous goal.")
                    )
                    .listRowBackground(Color.clear)
                } else {
                    Section {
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
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Search sessions, agents, projects")
            .refreshable {
                await store.refreshSessions()
            }
            .navigationTitle("Slopcord")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ProfileToolbarButton(user: store.user) {
                        showSettings = true
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewSession = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("New task")
                }
            }
            .navigationDestination(for: String.self) { sessionID in
                SessionDetailView(sessionID: sessionID)
            }
            .sheet(isPresented: $showNewSession) {
                NewSessionSheet { createdID in
                    showNewSession = false
                    navigationPath.append(createdID)
                }
                .environment(store)
            }
            #if DEBUG
                .onAppear {
                    if store.isDemoMode, let id = store.demoOpenSessionID, navigationPath.isEmpty {
                        navigationPath = [id]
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
            return .purple
        case "held":
            return .orange
        case "failed", "error":
            return .red
        default:
            return .secondary
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 9, height: 9)
                Text(session.title)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                Text(SlopcordFormat.relativeTime(session.updatedAt))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 6) {
                BadgePill(text: SlopcordFormat.agentName(session.agent), tint: .accentColor)
                if let project = session.project, !project.isEmpty {
                    BadgePill(text: project, tint: .secondary)
                }
                if let goal = session.activeGoal {
                    BadgePill(text: "Round \(goal.round)/\(goal.maxRounds)", tint: .purple)
                }
                if session.queueLength > 0 {
                    BadgePill(text: "\(session.queueLength) queued", tint: .orange)
                }
            }

            if let subtitle = session.activeJob?.lastStep ?? session.hold.map({ "Held: \($0.reason)" })
                ?? session.lastPrompt,
                !subtitle.isEmpty
            {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
    }
}

struct BadgePill: View {
    let text: String
    let tint: Color

    var body: some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(tint.opacity(0.15), in: Capsule())
            .foregroundStyle(tint)
            .lineLimit(1)
    }
}
