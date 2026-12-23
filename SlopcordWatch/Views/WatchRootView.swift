import SlopcordKit
import SwiftUI

struct WatchRootView: View {
    @Environment(WatchStore.self) private var store
    @State private var selectedTab = 0

    var body: some View {
        if !store.signedIn {
            WatchSignInPlaceholder()
        } else {
            TabView(selection: $selectedTab) {
                NavigationStack {
                    WatchVoiceHomeView()
                }
                .tag(0)
                NavigationStack {
                    WatchSessionsView()
                }
                .tag(1)
                NavigationStack {
                    WatchFleetView()
                }
                .tag(2)
            }
            .tabViewStyle(.verticalPage)
            #if DEBUG
                .onAppear {
                    if store.isDemoMode {
                        selectedTab = store.demoInitialTab
                    }
                }
            #endif
        }
    }
}

private struct WatchSignInPlaceholder: View {
    @Environment(WatchStore.self) private var store

    private let blurple = Color(red: 0.345, green: 0.396, blue: 0.949)

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Image(systemName: "terminal.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(blurple.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                Text("Slopcord")
                    .font(.headline)

                Text("Sign in with Discord in Slopcord on iPhone to link your Apple Watch.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button("Sync from iPhone") {
                    store.requestSyncFromPhone()
                }
                .buttonStyle(.borderedProminent)
                .tint(blurple)

                if let msg = store.statusMessage {
                    Text(msg)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 8)
        }
    }
}

private struct WatchVoiceHomeView: View {
    @Environment(WatchStore.self) private var store
    private let blurple = Color(red: 0.345, green: 0.396, blue: 0.949)

    var body: some View {
        @Bindable var bindable = store
        ScrollView {
            VStack(spacing: 10) {
                Button {
                    Task { await store.toggleVoiceRecording() }
                } label: {
                    VStack(spacing: 6) {
                        if store.recorder.isRecording {
                            WaveformBars(levels: store.recorder.levels)
                                .frame(height: 22)
                            Text(String(format: "Tap to send · %.1fs", store.recorder.elapsedSeconds))
                                .font(.caption2.monospacedDigit())
                        } else if store.busy {
                            ProgressView()
                            Text("Working…")
                                .font(.caption2)
                        } else {
                            Image(systemName: "mic.fill")
                                .font(.title2)
                            Text(store.goalMode ? "Voice Goal" : "Voice Task")
                                .font(.caption.weight(.semibold))
                        }
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        (store.recorder.isRecording ? Color.red : blurple).gradient,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .disabled(store.busy)
                .accessibilityLabel(
                    store.recorder.isRecording ? "Stop and send voice recording" : "Record voice prompt")

                TextFieldLink(prompt: Text("Speak or scribble task")) {
                    Label("Dictate", systemImage: "waveform.badge.mic")
                        .font(.caption.weight(.medium))
                } onSubmit: { text in
                    Task { await store.submitTextPrompt(text) }
                }
                .buttonStyle(.bordered)
                .disabled(store.busy || store.recorder.isRecording)

                Toggle("Goal Mode", isOn: $bindable.goalMode)
                    .font(.caption2)
                    .tint(.purple)
                    .padding(.horizontal, 4)

                if let msg = store.statusMessage ?? store.recorder.errorMessage {
                    Text(msg)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                if let transcript = store.lastTranscript {
                    Text("“\(transcript)”")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 4)
        }
        .navigationTitle("Slopcord")
    }
}

private struct WatchSessionsView: View {
    @Environment(WatchStore.self) private var store

    var body: some View {
        List {
            if store.sessions.isEmpty {
                Text("No sessions yet")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(store.sessions.prefix(12)) { session in
                    NavigationLink(value: session.id) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(session.busy ? Color.green : Color.secondary)
                                    .frame(width: 7, height: 7)
                                Text(session.title)
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(1)
                            }
                            Text(
                                [
                                    SlopcordFormat.agentName(session.agent),
                                    session.activeGoal.map { "R\($0.round)/\($0.maxRounds)" },
                                ]
                                .compactMap { $0 }
                                .joined(separator: " · ")
                            )
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Sessions")
        .navigationDestination(for: String.self) { sessionID in
            WatchSessionDetailView(sessionID: sessionID)
        }
        .task {
            await store.refreshAll()
        }
    }
}

private struct WatchSessionDetailView: View {
    @Environment(WatchStore.self) private var store
    let sessionID: String

    private var detail: SessionDetail? {
        store.activeDetail?.session.id == sessionID ? store.activeDetail : nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if let detail {
                    HStack {
                        Circle()
                            .fill(detail.session.busy ? Color.green : Color.secondary)
                            .frame(width: 8, height: 8)
                        Text(SlopcordFormat.agentName(detail.session.agent))
                            .font(.caption.weight(.semibold))
                        Spacer()
                        if detail.session.busy {
                            Text("Live")
                                .font(.caption2)
                                .foregroundStyle(.green)
                        }
                    }

                    if let job = detail.activeJobDetail {
                        Text(job.steps.last ?? "Running #\(job.id)…")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else if let last = detail.history.last {
                        Text(last.answer)
                            .font(.caption2)
                            .lineLimit(6)
                        Button {
                            Task { await store.readAloud(last.answer) }
                        } label: {
                            Label(
                                store.recorder.isPlaying ? "Stop Audio" : "Read Aloud",
                                systemImage: store.recorder.isPlaying ? "speaker.slash.fill" : "speaker.wave.2.fill"
                            )
                            .font(.caption2)
                        }
                        .buttonStyle(.bordered)
                    }

                    Button {
                        Task { await store.toggleVoiceRecording(sessionID: sessionID) }
                    } label: {
                        Label(
                            store.recorder.isRecording
                                ? "Tap to Send"
                                : (detail.session.busy ? "Voice Steer" : "Voice Reply"),
                            systemImage: store.recorder.isRecording ? "stop.fill" : "mic.fill"
                        )
                        .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(store.recorder.isRecording ? Color.red : Color.accentColor)

                    TextFieldLink(prompt: Text("Speak reply")) {
                        Label("Dictate Reply", systemImage: "waveform")
                            .font(.caption2)
                    } onSubmit: { text in
                        Task { await store.submitTextPrompt(text, sessionID: sessionID) }
                    }
                    .buttonStyle(.bordered)

                    if detail.session.busy || detail.session.hold != nil {
                        Button(role: .destructive) {
                            Task { await store.stopSession(id: sessionID) }
                        } label: {
                            Label("Stop", systemImage: "stop.circle.fill")
                                .font(.caption2)
                        }
                    }
                } else {
                    ProgressView()
                }
            }
            .padding(.horizontal, 4)
        }
        .navigationTitle(detail?.session.title ?? "Session")
        .task(id: sessionID) {
            await store.loadSession(id: sessionID)
        }
    }
}

private struct WatchFleetView: View {
    @Environment(WatchStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                if let status = store.status {
                    HStack(spacing: 10) {
                        if let sys = status.system {
                            Gauge(value: min(max(sys.cpuPercent / 100.0, 0), 1)) {
                                Text("CPU")
                            } currentValueLabel: {
                                Text("\(Int(sys.cpuPercent))%")
                                    .font(.caption2.monospacedDigit())
                            }
                            .gaugeStyle(.accessoryCircular)
                            .tint(Color.accentColor)

                            let memRatio = sys.memTotal > 0 ? Double(sys.memUsed) / Double(sys.memTotal) : 0
                            Gauge(value: min(max(memRatio, 0), 1)) {
                                Text("RAM")
                            } currentValueLabel: {
                                Text("\(Int(memRatio * 100))%")
                                    .font(.caption2.monospacedDigit())
                            }
                            .gaugeStyle(.accessoryCircular)
                            .tint(.teal)
                        }
                    }

                    Text("Jobs: \(status.activeJobs.count) · Goals: \(status.activeGoals.count)")
                        .font(.caption2.weight(.semibold))

                    if let sys = status.system {
                        Text("Up \(SlopcordFormat.duration(sys.hostUptimeSecs))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Button("Refresh") {
                        Task { await store.refreshAll() }
                    }
                    .buttonStyle(.bordered)
                } else {
                    ProgressView()
                }
            }
            .padding(.horizontal, 4)
        }
        .navigationTitle("Fleet")
        .task {
            await store.refreshAll()
        }
    }
}

private struct WaveformBars: View {
    let levels: [CGFloat]

    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(levels.enumerated()), id: \.offset) { _, level in
                Capsule()
                    .fill(.white)
                    .frame(width: 3, height: max(4, level * 22))
            }
        }
    }
}
