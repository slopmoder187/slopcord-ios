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
            LazyVStack(alignment: .leading, spacing: 18) {
                if let detail {
                    if let goal = detail.session.activeGoal {
                        GoalBanner(goal: goal)
                    }
                    ForEach(Array(detail.history.enumerated()), id: \.element.id) { index, exchange in
                        AgentTurnView(
                            exchange: exchange,
                            showDivider: index < detail.history.count - 1 || detail.activeJobDetail != nil
                        )
                    }
                    if let job = detail.activeJobDetail {
                        LiveAgentTurnView(job: job, recentEvents: store.liveEvents)
                    }
                    if !detail.queue.isEmpty {
                        QueueSection(items: detail.queue)
                    }
                    if detail.history.isEmpty && detail.activeJobDetail == nil {
                        ContentUnavailableView(
                            "Ready for Prompt",
                            systemImage: "terminal",
                            description: Text("Enter a prompt below to continue this agent session.")
                        )
                        .padding(.top, 36)
                    }
                } else {
                    ProgressView("Loading session…")
                        .frame(maxWidth: .infinity)
                        .padding(.top, 64)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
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
                "Steer running agent…"
            } else if busy {
                "Queue follow-up prompt…"
            } else {
                "Ask a follow-up…"
            }
        return HStack(alignment: .bottom, spacing: 10) {
            TextField(placeholder, text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .font(.body)
                .padding(.vertical, 4)

            Button {
                let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return }
                draft = ""
                Task { await store.sendFollowUp(sessionID: sessionID, prompt: text) }
            } label: {
                Image(systemName: canSteer ? "bolt.fill" : "arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(
                        (draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? Color.secondary.opacity(0.35)
                            : Color.accentColor),
                        in: Circle()
                    )
            }
            .disabled(store.busyAction || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Send prompt")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.secondary.opacity(0.24), lineWidth: 1)
        )
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.bar)
    }
}

private struct GoalBanner: View {
    let goal: GoalSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Autonomous Goal · Round \(goal.round)/\(goal.maxRounds)", systemImage: "flag.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.purple)
            Text(goal.goal)
                .font(.subheadline)
            if !goal.remaining.isEmpty {
                Text("Remaining: \(goal.remaining)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.purple.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct LiveAgentTurnView: View {
    let job: JobDetail
    let recentEvents: [StreamEvent]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Circle().fill(.green).frame(width: 8, height: 8)
                Text(SlopcordFormat.agentName(job.agent))
                    .font(.subheadline.weight(.semibold))
                Text("· \(SlopcordFormat.duration(job.durationSeconds))")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(SlopcordFormat.tokens(job.usage.total)) tok")
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
            }

            let thinking = recentEvents.last(where: { $0.kind == "thinking" })?.text ?? job.thinking.last
            if (thinking != nil && !thinking!.isEmpty) || !job.tools.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    if let thinking, !thinking.isEmpty {
                        HStack(alignment: .top, spacing: 8) {
                            Text("THOUGHT")
                                .font(.caption2.monospaced().weight(.semibold))
                                .foregroundStyle(.tertiary)
                            Text(String(thinking.prefix(200)))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.secondary.opacity(0.06))

                        if !job.tools.isEmpty {
                            Divider()
                        }
                    }

                    ForEach(Array(job.tools.suffix(6).enumerated()), id: \.element.id) { idx, tool in
                        let isDone = tool.status.lowercased() == "done" || tool.status.lowercased() == "returned"
                        HStack(spacing: 8) {
                            Image(systemName: isDone ? "checkmark" : "circle.fill")
                                .font(.system(size: isDone ? 10 : 7, weight: .bold))
                                .foregroundStyle(isDone ? Color.green : Color.accentColor)
                                .frame(width: 12)
                            Text(tool.name)
                                .font(.caption.monospaced().weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(tool.summary)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer()
                            Text(tool.status)
                                .font(.caption2.monospaced())
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)

                        if idx < min(job.tools.count, 6) - 1 {
                            Divider()
                                .padding(.leading, 32)
                        }
                    }
                }
                .background(.secondary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(.secondary.opacity(0.18), lineWidth: 1)
                )
            }

            if let liveText = recentEvents.last(where: { $0.kind == "text" || $0.kind == "message" })?.text
                ?? job.texts.last,
                !liveText.isEmpty
            {
                MarkdownBodyText(liveText)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct QueueSection: View {
    let items: [QueueItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Queued (\(items.count))")
                .font(.caption.monospaced().weight(.semibold))
                .foregroundStyle(.orange)
            ForEach(items) { item in
                Text("› \(item.prompt)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct AgentTurnView: View {
    let exchange: Exchange
    let showDivider: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 8) {
                Text(">")
                    .font(.subheadline.monospaced().weight(.bold))
                    .foregroundStyle(Color.accentColor)
                Text(exchange.prompt)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(.secondary.opacity(0.14), lineWidth: 1)
            )

            if !exchange.answer.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .font(.caption2)
                            .foregroundStyle(Color.accentColor)
                        Text(SlopcordFormat.agentName(exchange.agent))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text("· \(SlopcordFormat.relativeTime(exchange.at))")
                            .font(.caption2.monospaced())
                            .foregroundStyle(.tertiary)
                        Spacer()
                        Button {
                            UIPasteboard.general.string = exchange.answer
                        } label: {
                            Image(systemName: "doc.on.doc")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Copy response")
                    }

                    MarkdownBodyText(exchange.answer)
                }
                .padding(.horizontal, 2)
            }

            if showDivider {
                Divider()
                    .padding(.top, 4)
            }
        }
    }
}

private struct MarkdownBodyText: View {
    let raw: String

    init(_ raw: String) {
        self.raw = raw
    }

    var body: some View {
        if let parsed = try? AttributedString(
            markdown: raw,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            Text(parsed)
                .font(.body)
                .lineSpacing(3)
                .textSelection(.enabled)
        } else {
            Text(raw)
                .font(.body)
                .lineSpacing(3)
                .textSelection(.enabled)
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
