import SlopcordKit
import SwiftUI

struct NewSessionSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let onCreated: (String) -> Void

    @State private var prompt = ""
    @State private var selectedAgent = ""
    @State private var selectedProject = ""
    @State private var selectedEffort = ""
    @State private var isGoal = false
    @State private var maxRounds = 5

    var body: some View {
        NavigationStack {
            Form {
                Section(isGoal ? "Goal" : "Prompt") {
                    TextEditor(text: $prompt)
                        .frame(minHeight: 110)
                }

                Section("Configuration") {
                    Picker("Agent", selection: $selectedAgent) {
                        ForEach(store.agents.filter(\.installed)) { agent in
                            Text(agent.name).tag(agent.id)
                        }
                    }

                    Picker("Project", selection: $selectedProject) {
                        Text("Workspace (~)").tag("")
                        ForEach(store.projects) { proj in
                            Text(proj.name).tag(proj.name)
                        }
                    }

                    Picker("Reasoning Effort", selection: $selectedEffort) {
                        Text("Default").tag("")
                        ForEach(["low", "medium", "high", "xhigh", "max"], id: \.self) { eff in
                            Text(eff).tag(eff)
                        }
                    }
                }

                Section {
                    Toggle("Autonomous /goal Mode", isOn: $isGoal)
                    if isGoal {
                        Stepper("Max Rounds: \(maxRounds)", value: $maxRounds, in: 1...20)
                    }
                } footer: {
                    Text("Goal mode runs multiple rounds until the agent verifies the goal is met.")
                }
            }
            .navigationTitle(isGoal ? "New Goal" : "New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isGoal ? "Launch" : "Start") {
                        Task {
                            if let id = await store.createSession(
                                prompt: prompt,
                                agent: selectedAgent.isEmpty ? nil : selectedAgent,
                                model: nil,
                                effort: selectedEffort.isEmpty ? nil : selectedEffort,
                                project: selectedProject.isEmpty ? nil : selectedProject,
                                goal: isGoal,
                                maxRounds: maxRounds
                            ) {
                                onCreated(id)
                            }
                        }
                    }
                    .disabled(store.busyAction || prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if selectedAgent.isEmpty {
                    selectedAgent = store.prefs.agent ?? store.status?.defaultAgent ?? "agy"
                }
            }
        }
    }
}
