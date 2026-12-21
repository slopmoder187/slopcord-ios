import SlopcordKit
import SwiftUI
import UIKit

struct SessionDetailView: View {
    @Environment(AppStore.self) private var store
    let sessionID: String

    @State private var draft = ""
    @State private var showModelPicker = false

    private var detail: SessionDetail? {
        store.activeDetail?.session.id == sessionID ? store.activeDetail : nil
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                if let detail {
                    if let goal = detail.session.activeGoal {
                        GoalBanner(goal: goal)
                    }
                    if let job = detail.activeJobDetail {
                        LiveJobSection(job: job, recentEvents: store.liveEvents)
                    }
                    if !detail.queue.isEmpty {
                        QueueSection(items: detail.queue)
                    }
                    ForEach(detail.history) { exchange in
                        ExchangeView(exchange: exchange)
                    }
                    if detail.history.isEmpty && detail.activeJobDetail == nil {
                        ContentUnavailableView(
                            "Ready for Follow-Up",
                            systemImage: "text.bubble",
                            description: Text("Send a message below to continue this session.")
                        )
                        .padding(.top, 36)
                    }
                } else {
                    ProgressView("Loading session…")
                        .frame(maxWidth: .infinity)
                        .padding(.top, 64)
                }
            }
            .padding(16)
        }
        .navigationTitle(detail?.session.title ?? "Session")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if let session = detail?.session {
                    Button {
                        showModelPicker = true
                    } label: {
                        Image(systemName: "arrow.left.arrow.right")
                    }
                    .accessibilityLabel("Switch agent or model")

                    if session.queueLength > 0 && session.busy {
                        Button {
                            Task { await store.interruptSession(id: sessionID) }
                        } label: {
                            Image(systemName: "bolt.fill")
                        }
                        .accessibilityLabel("Interrupt to process queue")
                    }

                    if session.busy || session.hold != nil {
                        Button(role: .destructive) {
                            Task { await store.stopSession(id: sessionID) }
                        } label: {
                            Image(systemName: "stop.circle.fill")
                                .foregroundStyle(.red)
                        }
                        .accessibilityLabel("Stop session")
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            composerBar
        }
        .task(id: sessionID) {
            await store.loadSessionDetail(id: sessionID)
            store.startEventStream(sessionID: sessionID)
        }
        .onDisappear {
            store.stopEventStream()
        }
        .sheet(isPresented: $showModelPicker) {
            if let session = detail?.session {
                SwitchModelSheet(session: session)
                    .environment(store)
            }
        }
    }

    private var composerBar: some View {
        let canSteer = detail?.activeJobDetail?.canSteer ?? false
        let busy = detail?.session.busy ?? false
        let placeholder =
            if canSteer {
                "Steer live agent…"
            } else if busy {
                "Queue follow-up…"
            } else {
                "Send follow-up…"
            }
        return HStack(alignment: .bottom, spacing: 10) {
            TextField(placeholder, text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(.secondary.opacity(0.14), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

            Button {
                let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return }
                draft = ""
                Task { await store.sendFollowUp(sessionID: sessionID, prompt: text) }
            } label: {
                Image(systemName: canSteer ? "bolt.circle.fill" : "arrow.up.circle.fill")
                    .font(.system(size: 34))
            }
            .disabled(store.busyAction || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Send message")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

private struct GoalBanner: View {
    let goal: GoalSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Autonomous Goal · Round \(goal.round)/\(goal.maxRounds)", systemImage: "flag.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.purple)
            Text(goal.goal)
                .font(.subheadline)
            if !goal.remaining.isEmpty {
                Text("Remaining: \(goal.remaining)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.purple.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct LiveJobSection: View {
    let job: JobDetail
    let recentEvents: [StreamEvent]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Circle().fill(.green).frame(width: 9, height: 9)
                Text("Running #\(job.id) · \(SlopcordFormat.duration(job.durationSeconds))")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(SlopcordFormat.tokens(job.usage.total)) tok")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }

            ProgressView()
                .progressViewStyle(.linear)

            if let thinking = recentEvents.last(where: { $0.kind == "thinking" })?.text ?? job.thinking.last,
                !thinking.isEmpty
            {
                Text("Thinking: \(String(thinking.prefix(200)))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !job.tools.isEmpty {
                DisclosureGroup("Tools (\(job.tools.count))") {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(job.tools.suffix(6)) { tool in
                            HStack {
                                Text("\(tool.name) \(tool.summary)")
                                    .font(.caption.monospaced())
                                    .lineLimit(1)
                                Spacer()
                                BadgePill(text: tool.status, tint: .accentColor)
                            }
                        }
                    }
                    .padding(.top, 4)
                }
                .font(.caption.weight(.semibold))
            }

            if let liveText = recentEvents.last(where: { $0.kind == "text" || $0.kind == "message" })?.text
                ?? job.texts.last,
                !liveText.isEmpty
            {
                Text(liveText)
                    .font(.subheadline)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(14)
        .background(.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct QueueSection: View {
    let items: [QueueItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Queued (\(items.count))")
                .font(.subheadline.weight(.semibold))
            ForEach(items) { item in
                Text("• \(item.prompt)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct ExchangeView: View {
    let exchange: Exchange

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Spacer(minLength: 36)
                VStack(alignment: .trailing, spacing: 4) {
                    Text(exchange.user ?? "You")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.8))
                    Text(exchange.prompt)
                        .font(.body)
                        .foregroundStyle(.white)
                }
                .padding(12)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            if !exchange.answer.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(SlopcordFormat.agentName(exchange.agent))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.accentColor)
                        Spacer()
                        Text(SlopcordFormat.relativeTime(exchange.at))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Text(exchange.answer)
                        .font(.body)
                        .textSelection(.enabled)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .contextMenu {
                    Button {
                        UIPasteboard.general.string = exchange.answer
                    } label: {
                        Label("Copy Answer", systemImage: "doc.on.doc")
                    }
                }
            }
        }
    }
}

private struct SwitchModelSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let session: SessionSummary

    @State private var selectedAgent: String
    @State private var selectedModel: String

    init(session: SessionSummary) {
        self.session = session
        _selectedAgent = State(initialValue: session.agent)
        _selectedModel = State(initialValue: session.model ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Agent") {
                    Picker("Agent", selection: $selectedAgent) {
                        ForEach(store.agents.filter(\.installed)) { agent in
                            Text(agent.name).tag(agent.id)
                        }
                    }
                    .pickerStyle(.inline)
                }
                Section("Model Override (optional)") {
                    TextField("Default model", text: $selectedModel)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .navigationTitle("Switch Agent")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        let model = selectedModel.trimmingCharacters(in: .whitespacesAndNewlines)
                        Task {
                            await store.switchModel(
                                sessionID: session.id,
                                agent: selectedAgent,
                                model: model.isEmpty ? nil : model,
                                effort: nil
                            )
                            dismiss()
                        }
                    }
                }
            }
        }
    }
}
