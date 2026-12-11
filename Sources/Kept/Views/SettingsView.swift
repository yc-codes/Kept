import KeptCore
import SwiftUI

struct SettingsView: View {
    @Local private var tab = DebugSnapshot.environment["KEPT_SNAPSHOT_TAB"] ?? "capture"
    @FocusState private var sidebarFocused: Bool
    @EnvironmentObject private var library: LibraryStore

    private static let tabs: [(id: String, title: String, icon: KeptIcon)] = [
        ("capture", "Capture", .archiveTray),
        ("appearance", "Appearance", .sun), ("shortcuts", "Shortcuts", .keyboard),
        ("connectors", "Connectors", .plugsConnected), ("agents", "Agents", .sparkle),
    ]

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 32, height: 32)
                        .accessibilityHidden(true)
                    Text("Settings")
                        .font(.system(size: 17, weight: .semibold))
                }
                .padding(.leading, 3)
                .padding(.bottom, 13)

                ForEach(Self.tabs, id: \.id) { entry in
                    if entry.id == "connectors" {
                        Divider().padding(.horizontal, 8).padding(.vertical, 8)
                    }
                    SettingsTabButton(title: entry.title, icon: entry.icon, selected: tab == entry.id) {
                        tab = entry.id
                        sidebarFocused = true
                    }
                }
                Spacer()
                Button {
                    AppServices.shared.showLibrary()
                    library.showWelcome = true
                } label: {
                    Label("Show Welcome…", icon: .question, size: 16)
                        .font(.callout.weight(.medium))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(LibraryPalette.muted)
                Divider().padding(.horizontal, 8)
                if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                    Text("Kept \(version)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(LibraryPalette.muted)
                        .padding(10)
                }
            }
            .padding(.horizontal, 11)
            .padding(.top, 20)
            .padding(.bottom, 10)
            .frame(width: 179)
            .background(LibraryPalette.sidebar)
            .focusable(true, interactions: .edit)
            .focused($sidebarFocused)
            .onKeyPress(.upArrow) { move(-1) }
            .onKeyPress(.downArrow) { move(1) }
            .onKeyPress(.leftArrow) { move(-1) }
            .onKeyPress(.rightArrow) { move(1) }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Settings sections")

            Divider()
            ScrollView {
                Group {
                    switch tab {
                    case "connectors": ConnectorSettingsTab()
                    case "appearance": AppearanceSettingsTab()
                    case "shortcuts": ShortcutSettingsTab()
                    case "agents": AgentSettingsTab()
                    default: CaptureSettingsTab()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(24)
            }
            .id(tab)
            .background(LibraryPalette.canvas)
        }
        .frame(width: 764, height: 600)
        .keptTheme()
    }
}

private extension SettingsView {
    func move(_ delta: Int) -> KeyPress.Result {
        let ids = Self.tabs.map(\.id)
        guard let index = ids.firstIndex(of: tab) else { return .ignored }
        tab = ids[min(max(index + delta, 0), ids.count - 1)]
        return .handled
    }
}

private struct SettingsTabButton: View {
    let title: String
    let icon: KeptIcon
    let selected: Bool
    let action: () -> Void
    @Local private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                icon.image(size: 18)
                    .foregroundStyle(selected ? AnyShapeStyle(LibraryPalette.accent) : AnyShapeStyle(LibraryPalette.muted))
                Text(title).fontWeight(selected ? .semibold : .regular)
            }
            .padding(.leading, 10)
            .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
            .background(background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var background: AnyShapeStyle {
        if selected { return AnyShapeStyle(LibraryPalette.accent.opacity(0.14)) }
        return AnyShapeStyle(Color.primary.opacity(hovering ? 0.06 : 0))
    }
}

struct SettingsHeading: View {
    let title: String
    let detail: String

    init(_ title: String, _ detail: String) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(LibraryPalette.heading(24))
                .tracking(-0.65)
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .foregroundStyle(LibraryPalette.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct SettingsSymbol: View {
    let icon: KeptIcon

    init(_ icon: KeptIcon) { self.icon = icon }

    var body: some View {
        icon.image(size: 17)
            .foregroundStyle(LibraryPalette.accent)
            .frame(width: 30, height: 30)
            .background(LibraryPalette.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 8))
            .accessibilityHidden(true)
    }
}

struct SettingsRow<Control: View>: View {
    let icon: KeptIcon
    let title: String
    let detail: String
    @ViewBuilder let control: () -> Control

    var body: some View {
        HStack(spacing: 11) {
            SettingsSymbol(icon)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.medium)
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(LibraryPalette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            control()
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
    }
}

private struct CaptureSettingsTab: View {
    @EnvironmentObject private var settings: CaptureSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingsHeading("Capture", "Choose what Kept saves automatically from your clipboard.")
            CaptureSourceList(includePause: true)
            VStack(alignment: .leading, spacing: 8) {
                Text("Excluded apps").font(.headline)
                ExclusionsEditor()
            }
            HStack(spacing: 11) {
                SettingsSymbol(.archiveTray)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Library location").fontWeight(.medium)
                    Text(KeptPaths.root.path)
                        .font(.caption)
                        .foregroundStyle(LibraryPalette.muted)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                        .help(KeptPaths.root.path)
                }
                Spacer(minLength: 4)
                Button("Show in Finder") { NSWorkspace.shared.open(KeptPaths.root) }
                    .buttonStyle(LibraryButtonStyle(compact: true))
                    .fixedSize()
            }
            .padding(12)
            .settingsCard()
        }
    }
}

private struct ShortcutSettingsTab: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingsHeading("Shortcuts", "Select a global shortcut to record a new key combination. Press Esc to cancel.")
            VStack(alignment: .leading, spacing: 9) {
                Text("Global shortcuts").font(.headline)
                ShortcutRows()
            }
            VStack(alignment: .leading, spacing: 9) {
                Text("In the library").font(.headline)
                VStack(spacing: 0) {
                    shortcut("Find in Library", "⌘F", first: true)
                    shortcut("Quick Look or link details", "Space")
                    shortcut("Open item", "Return")
                    shortcut("Copy item", "⌘C")
                    shortcut("Save clipboard", "⇧⌘V")
                    shortcut("Import images", "⌘O")
                    shortcut("Delete item", "Delete")
                }
                .settingsCard()
            }
        }
    }

    private func shortcut(_ action: String, _ keys: String, first: Bool = false) -> some View {
        HStack {
            Text(action)
            Spacer()
            KeyHint(keys)
        }
        .padding(.horizontal, 14)
        .frame(height: 38)
        .overlay(alignment: .top) {
            if !first { Divider().padding(.leading, 14) }
        }
    }
}
