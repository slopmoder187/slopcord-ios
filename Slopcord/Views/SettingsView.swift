import SlopcordKit
import SwiftUI

struct SettingsView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var selectedAgent = ""
    @State private var selectedEffort = ""
    @State private var confirmSignOut = false

    var body: some View {
        NavigationStack {
            Form {
                if let user = store.user {
                    Section("Discord Account") {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(Color(red: 0.345, green: 0.396, blue: 0.949))
                                    .frame(width: 48, height: 48)
                                Text(String(user.displayName.first ?? "S").uppercased())
                                    .font(.title3.bold())
                                    .foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(user.displayName)
                                    .font(.headline)
                                Text("@\(user.username)")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        LabeledContent("Server") {
                            Text(store.serverURL.replacingOccurrences(of: "https://", with: ""))
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Default Agent Preferences") {
                    Picker("Agent", selection: $selectedAgent) {
                        ForEach(store.agents.filter(\.installed)) { agent in
                            Text(agent.name).tag(agent.id)
                        }
                    }
                    Picker("Reasoning Effort", selection: $selectedEffort) {
                        Text("Auto").tag("")
                        ForEach(["low", "medium", "high", "xhigh", "max"], id: \.self) { eff in
                            Text(eff).tag(eff)
                        }
                    }
                    Button("Save Preferences") {
                        Task {
                            await store.savePrefs(
                                agent: selectedAgent.isEmpty ? nil : selectedAgent,
                                effort: selectedEffort.isEmpty ? nil : selectedEffort
                            )
                            dismiss()
                        }
                    }
                }

                Section {
                    Button("Sign Out", role: .destructive) {
                        confirmSignOut = true
                    }
                }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog(
                "Sign out of Slopcord?",
                isPresented: $confirmSignOut,
                titleVisibility: .visible
            ) {
                Button("Sign Out", role: .destructive) {
                    Task {
                        await store.signOut()
                        dismiss()
                    }
                }
            }
            .onAppear {
                selectedAgent = store.prefs.agent ?? store.status?.defaultAgent ?? "agy"
                selectedEffort = store.prefs.effort ?? ""
            }
        }
    }
}
