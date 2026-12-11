import SwiftUI

struct SidebarToggle: View {
    @Binding var columns: NavigationSplitViewVisibility

    var body: some View {
        Button {
            columns = columns == .detailOnly ? .all : .detailOnly
        } label: {
            Image(systemName: "sidebar.left")
                .font(.system(size: 15))
                .foregroundStyle(LibraryPalette.muted)
                .frame(width: 26, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Toggle Sidebar")
        .accessibilityLabel("Toggle Sidebar")
    }
}

struct LibraryHeader: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var settings: CaptureSettings
    @Binding var viewMode: String
    @Binding var showInspector: Bool
    @Binding var columns: NavigationSplitViewVisibility
    @FocusState.Binding var searching: Bool
    let subtitle: String
    @Local private var compact = false

    var body: some View {
        VStack(spacing: 17) {
            HStack(spacing: 10) {
                if columns == .detailOnly { SidebarToggle(columns: $columns) }
                Text(library.filter.title)
                    .font(.system(size: 25, weight: .bold))
                    .tracking(-0.75)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .accessibilityAddTraits(.isHeader)
                Text(library.items.count.formatted() + (library.hasMoreItems ? "+" : ""))
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(LibraryPalette.muted)
                    .padding(.horizontal, 8)
                    .frame(height: 22)
                    .background(LibraryPalette.inset, in: Capsule())
                    .fixedSize()
                    .help(subtitle)
                    .accessibilityLabel(subtitle)
                Spacer(minLength: 0)
                captureActions(label: !compact)
            }
            HStack(spacing: compact ? 6 : 12) {
                searchField
                Spacer(minLength: 0)
                HStack(spacing: 2) {
                    viewButton("grid", icon: .squaresFour, title: "Grid view")
                    viewButton("list", icon: .listBullets, title: "List view")
                }
                .padding(3)
                .background(LibraryPalette.inset, in: RoundedRectangle(cornerRadius: 10))
                displayMenu
                if !compact { Divider().frame(height: 19) }
                Button { showInspector.toggle() } label: {
                    KeptIcon.inspector.image(size: 20)
                        .foregroundStyle(showInspector && !library.items.isEmpty
                            ? AnyShapeStyle(LibraryPalette.accent) : AnyShapeStyle(LibraryPalette.muted))
                        .frame(width: 25, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showInspector ? "Hide inspector" : "Show inspector")
                .help("Show or hide the inspector")
                .disabled(library.items.isEmpty)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .frame(minWidth: 276)
        .onGeometryChange(for: Bool.self) { $0.size.width < 410 } action: { compact = $0 }
    }

    private var searchField: some View {
        HStack(spacing: 7) {
            KeptIcon.magnifyingGlass.image(size: 17)
                .foregroundStyle(LibraryPalette.muted)
            TextField(compact ? "Search" : "Search library", text: $library.searchText)
                .textFieldStyle(.plain)
                .focused($searching)
                .onExitCommand {
                    if library.searchText.isEmpty { searching = false } else { library.searchText = "" }
                }
            if !library.searchText.isEmpty {
                Button {
                    library.searchText = ""
                    searching = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            } else if !searching && !compact {
                KeyHint("⌘F").foregroundStyle(LibraryPalette.muted)
            }
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: 350)
        .frame(height: 34)
        .background(LibraryPalette.surface, in: RoundedRectangle(cornerRadius: 9))
        .overlay {
            RoundedRectangle(cornerRadius: 9)
                .strokeBorder(searching ? AnyShapeStyle(LibraryPalette.accent) : AnyShapeStyle(LibraryPalette.line),
                              lineWidth: searching ? 1.5 : 1)
        }
        .contentShape(Rectangle())
        .onTapGesture { searching = true }
    }

    private func viewButton(_ mode: String, icon: KeptIcon, title: String) -> some View {
        let selected = viewMode == mode
        return Button { viewMode = mode } label: {
            icon.image(size: 17)
                .foregroundStyle(selected ? Color.primary : LibraryPalette.muted)
                .frame(width: compact ? 27 : 32, height: 28)
                .background {
                    if selected {
                        RoundedRectangle(cornerRadius: 7)
                            .fill(LibraryPalette.surface)
                            .shadow(color: .black.opacity(0.12), radius: 1.5, y: 1)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var displayMenu: some View {
        Menu {
            Picker("Card size", selection: $settings.cardSize) {
                ForEach(CardSize.allCases) { size in Text(size.label).tag(size) }
            }
            .pickerStyle(.inline)
            .disabled(viewMode == "list")
            Divider()
            Toggle("Crop images to fill cards", isOn: $settings.cropThumbnails)
                .disabled(viewMode == "list")
            Toggle("Show counts in sidebar", isOn: $settings.showSidebarCounts)
        } label: {
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: 15))
                .foregroundStyle(LibraryPalette.muted)
                .frame(width: 24, height: 30)
        }
        .menuStyle(.borderlessButton)
        .tint(LibraryPalette.muted)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("View options")
        .accessibilityLabel("View options")
    }

    private func captureActions(label: Bool) -> some View {
        HStack(spacing: 8) {
            Button { AppServices.shared.snip() } label: {
                HStack(spacing: 7) {
                    KeptIcon.cornersOut.image(size: 17)
                    if label { Text("Take Snip") }
                }
            }
            .buttonStyle(LibraryButtonStyle(prominent: true))
            .accessibilityLabel("Take Snip")
            .help("Take a snip (\(settings.snipShortcut.display))")
            Menu {
                Button { library.saveClipboard() } label: { Label("Save Clipboard", icon: .clipboard) }
                Button { library.showImportPanel() } label: { Label("Import Images…", icon: .images) }
            } label: {
                Color.clear.frame(width: 35, height: 35)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .tint(LibraryPalette.muted)
            .frame(width: 35, height: 35)
            .contentShape(Rectangle())
            .background(LibraryPalette.surface, in: RoundedRectangle(cornerRadius: 10))
            // macOS reserves space for the menu arrow even with its indicator hidden.
            // Center the glyph on the full button and let the menu handle every click.
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(LibraryPalette.line)
                    .overlay {
                        KeptIcon.plus.image(size: 20)
                            .foregroundStyle(LibraryPalette.muted)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .accessibilityLabel("More ways to save")
            .help("Save the clipboard or import images")
        }
        .fixedSize()
    }
}

private struct FindInKeptKey: FocusedValueKey {
    typealias Value = () -> Void
}

extension FocusedValues {
    var findInKept: (() -> Void)? {
        get { self[FindInKeptKey.self] }
        set { self[FindInKeptKey.self] = newValue }
    }
}
