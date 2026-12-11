import KeptCore
import SwiftUI

/// Settings › Agents: connect Claude Code, Codex and others to Kept's MCP server with one click.
struct AgentSettingsTab: View {
    @EnvironmentObject private var agents: AgentCenter

    /// Nil when this copy of Kept has no server it can hand to agents, with the reason to show instead.
    private static let serverProblem: String? = {
        guard let server = AgentLauncher.bundledServer else {
            return "This copy of Kept was built without its agent server. Build it with scripts/build-app.sh."
        }
        return AgentLauncher.isTemporaryLocation(server)
            ? "Move Kept to your Applications folder and reopen it before you connect an agent." : nil
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SettingsHeading("Agents", "Give a connected agent read-only access to your library. Try “Kept fix last 4” after capturing four bugs.")
            AgentDemo()

            if let problem = Self.serverProblem {
                Label(problem, icon: .warning)
                    .font(.callout)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 0) {
                ForEach(AgentClient.allCases) { client in
                    if client != AgentClient.allCases.first { Divider().padding(.leading, 54) }
                    AgentRow(client: client)
                }
            }
            .settingsCard()

            VStack(alignment: .leading, spacing: 4) {
                Text("Any other MCP client").font(.headline)
                HStack(alignment: .top, spacing: 8) {
                    Text(AgentLauncher.url.path)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(9)
                        .settingsCard()
                    CopyButton(text: AgentLauncher.url.path)
                }
                Text("Use this path as the stdio command in your client.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Label {
                Text("Agents using cloud models can send the captures they read to their provider.")
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                KeptIcon.shieldWarning.image()
            }
            .font(.callout)
            .foregroundStyle(.secondary)
        }
        .task { await agents.refresh() }
        // Coming back from a terminal or from the agent itself: show what changed there.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await agents.refresh() }
        }
    }
}

private struct AgentRow: View {
    @EnvironmentObject private var agents: AgentCenter
    let client: AgentClient

    private var status: AgentStatus? { agents.statuses[client] }
    private var isWorking: Bool { agents.working.contains(client) }
    private var failure: String? { isWorking ? nil : agents.failures[client] }
    private var setupCommand: String? { agents.setupCommands[client] }

    private var caption: String {
        if isWorking { return "Working…" }
        if let failure { return failure }
        switch status {
        case nil: return "Checking…"
        case .connected:
            return agents.justConnected.contains(client) ? "Connected. Start a new session to use it." : "Connected"
        case .broken: return "Connected to a copy of Kept that is no longer there"
        case .notConnected: return "Not connected"
        case .notInstalled: return client.tool == nil ? "Not installed" : "Not found on this Mac"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            mark
                .frame(width: 30, height: 30)
                .background(LibraryPalette.inset, in: RoundedRectangle(cornerRadius: 8))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(client.name).fontWeight(.medium)
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(failure != nil || status == .broken ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            if isWorking {
                ProgressView().controlSize(.small)
            } else {
                actions
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var mark: some View {
        switch status {
        case .connected: KeptIcon.checkCircle.image().foregroundStyle(.green)
        case .broken: KeptIcon.warning.image().foregroundStyle(.orange)
        default:
            Image(systemName: clientSymbol)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(LibraryPalette.muted)
        }
    }

    private var clientSymbol: String {
        switch client {
        case .claudeCode: return "terminal"
        case .codex: return "chevron.left.forwardslash.chevron.right"
        case .cursor: return "cursorarrow"
        case .claudeDesktop: return "desktopcomputer"
        }
    }

    @ViewBuilder private var actions: some View {
        switch status {
        case .notConnected:
            Button("Connect") { Task { await agents.connect(client) } }
                .buttonStyle(LibraryButtonStyle(compact: true))
                .accessibilityLabel("Connect \(client.name)")
        case .broken:
            Button("Reconnect") { Task { await agents.connect(client) } }
                .buttonStyle(LibraryButtonStyle(compact: true))
                .accessibilityLabel("Reconnect \(client.name)")
        case .notInstalled:
            // The tool may still be somewhere Kept did not look: the command works from the user's terminal.
            if let setupCommand { CopyButton(text: setupCommand, title: "Copy Command") }
        case .connected, nil:
            EmptyView()
        }
        let hasEntry = status == .connected || status == .broken
        if hasEntry || (setupCommand != nil && status == .notConnected) {
            Menu {
                if status == .connected {
                    Button("Connect Again") { Task { await agents.connect(client) } }
                }
                if let setupCommand {
                    Button("Copy Setup Command") { copyToPasteboard(setupCommand) }
                }
                if hasEntry {
                    if status == .connected || setupCommand != nil { Divider() }
                    Button("Disconnect", role: .destructive) { Task { await agents.disconnect(client) } }
                }
            } label: {
                KeptIcon.dotsThreeCircle.image()
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("More actions for \(client.name)")
        }
    }
}

@MainActor
private func copyToPasteboard(_ text: String) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
    AppServices.shared.clipboard.markOwnWrite()
}

/// Copies `text`, confirming with a check mark. Shows an icon alone, or `title` when given.
private struct CopyButton: View {
    let text: String
    var title: String?
    @Local private var copied = false

    var body: some View {
        Button {
            copyToPasteboard(text)
            copied = true
            Task {
                try? await Task.sleep(for: .seconds(1.2))
                copied = false
            }
        } label: {
            if let title {
                Text(copied ? "Copied" : title)
            } else {
                (copied ? KeptIcon.check : .copy).image()
            }
        }
        .buttonStyle(LibraryButtonStyle(compact: true))
        .accessibilityLabel(copied ? "Copied" : title ?? "Copy")
        .help(title ?? "Copy")
    }
}
