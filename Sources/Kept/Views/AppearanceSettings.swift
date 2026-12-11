import SwiftUI

struct AppearanceSettingsTab: View {
    @EnvironmentObject private var settings: CaptureSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingsHeading("Appearance", "Choose a theme or follow the appearance of your Mac.")
            HStack(spacing: 12) {
                ForEach(AppTheme.allCases, id: \.self) { theme in
                    themeButton(theme)
                }
            }

            VStack(alignment: .leading, spacing: 9) {
                Text("Accent color").font(.headline)
                HStack(spacing: 10) {
                    ForEach(AccentChoice.allCases) { accent in
                        AccentSwatch(accent: accent, selected: settings.accent == accent) {
                            settings.accent = accent
                        }
                    }
                    Spacer(minLength: 8)
                    Text(settings.accent.label)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .settingsCard()
            }

            VStack(alignment: .leading, spacing: 9) {
                Text("Library layout").font(.headline)
                VStack(spacing: 0) {
                    SettingsRow(icon: .squaresFour, title: "Card size", detail: "Smaller cards fit more on screen.") {
                        // Drawn by hand: the system segmented control brightens the tint under its white
                        // label, which made some accents hard to read.
                        HStack(spacing: 2) {
                            ForEach(CardSize.allCases) { size in
                                let selected = settings.cardSize == size
                                Button {
                                    settings.cardSize = size
                                } label: {
                                    Text(size.label)
                                        .font(.callout.weight(selected ? .semibold : .regular))
                                        .foregroundStyle(selected ? AnyShapeStyle(LibraryPalette.accent) : AnyShapeStyle(.primary))
                                        .padding(.horizontal, 12)
                                        .frame(height: 24)
                                        .background(
                                            selected ? AnyShapeStyle(LibraryPalette.accent.opacity(0.16)) : AnyShapeStyle(Color.clear),
                                            in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(selected ? .isSelected : [])
                            }
                        }
                        .padding(2)
                        .background(LibraryPalette.inset.opacity(0.6), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .accessibilityElement(children: .contain)
                        .accessibilityLabel("Card size")
                    }
                    Divider().padding(.leading, 54)
                    SettingsRow(icon: .cornersOut, title: "Crop images to fill cards", detail: "Turn off to see each picture whole.") {
                        Toggle("Crop images to fill cards", isOn: $settings.cropThumbnails).labelsHidden()
                    }
                    Divider().padding(.leading, 54)
                    SettingsRow(icon: .listBullets, title: "Show counts in the sidebar", detail: "Display a total next to each filter.") {
                        Toggle("Show counts in the sidebar", isOn: $settings.showSidebarCounts).labelsHidden()
                    }
                }
                .toggleStyle(.switch)
                .controlSize(.small)
                .settingsCard()
            }
        }
    }

    private func themeButton(_ theme: AppTheme) -> some View {
        let selected = settings.theme == theme
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)

        return Button {
            settings.theme = theme
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                ThemePreview(theme: theme)
                    .accessibilityHidden(true)
                HStack(spacing: 5) {
                    theme.icon.image()
                        .foregroundStyle(selected ? AnyShapeStyle(LibraryPalette.accent) : AnyShapeStyle(.secondary))
                        .accessibilityHidden(true)
                    Text(theme.rawValue.capitalized)
                        .font(.callout.weight(.semibold))
                    Spacer(minLength: 0)
                    if selected {
                        KeptIcon.checkCircle.image()
                            .foregroundStyle(LibraryPalette.accent)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, 3)
            }
            .padding(8)
            .padding(.bottom, 2)
            .background(LibraryPalette.surface, in: shape)
            .overlay {
                shape.strokeBorder(
                    selected ? AnyShapeStyle(LibraryPalette.accent) : AnyShapeStyle(LibraryPalette.line),
                    lineWidth: selected ? 2 : 1)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint(theme == .system ? "Follows the macOS appearance" : "")
    }
}

private struct AccentSwatch: View {
    let accent: AccentChoice
    let selected: Bool
    let action: () -> Void
    @Local private var hovering = false

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(accent.color)
                .frame(width: 22, height: 22)
                .overlay {
                    if selected {
                        KeptIcon.check.image(size: 12)
                            .foregroundStyle(LibraryPalette.surface)
                    }
                }
                .padding(4)
                .overlay {
                    Circle().strokeBorder(accent.color.opacity(selected ? 1 : (hovering ? 0.45 : 0)), lineWidth: 2)
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(accent.label)
        .accessibilityLabel(accent.label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

extension View {
    /// The rounded, bordered group that settings rows sit in.
    func settingsCard() -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return background(LibraryPalette.surface, in: shape)
            .overlay { shape.strokeBorder(LibraryPalette.line) }
    }
}

private struct ThemePreview: View {
    let theme: AppTheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 7)
        libraryPreview
            .environment(\.colorScheme, theme == .dark ? .dark : .light)
            .overlay {
                if theme == .system {
                    libraryPreview
                        .environment(\.colorScheme, .dark)
                        .mask {
                            HStack(spacing: 0) {
                                Color.clear
                                Rectangle()
                            }
                        }
                }
            }
            .frame(height: 94)
            .clipShape(shape)
            .overlay { shape.strokeBorder(.quaternary) }
    }

    private var libraryPreview: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 2) {
                    ForEach(0..<3) { _ in Circle().fill(.tertiary).frame(width: 3, height: 3) }
                }
                bar(width: 18).padding(.top, 3)
                bar(width: 16)
                    .padding(.horizontal, 3)
                    .frame(width: 26, height: 9, alignment: .leading)
                    .background(LibraryPalette.accent.opacity(0.18), in: RoundedRectangle(cornerRadius: 3))
                bar(width: 20)
                bar(width: 14)
            }
            .padding(6)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(LibraryPalette.sidebar)

            Rectangle().fill(LibraryPalette.line).frame(width: 1)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Capsule().fill(.secondary).frame(width: 27, height: 4)
                    Spacer()
                    RoundedRectangle(cornerRadius: 2).fill(LibraryPalette.accent).frame(width: 17, height: 6)
                }
                HStack(spacing: 3) {
                    KeptIcon.magnifyingGlass.image(size: 7)
                    bar(width: 22)
                }
                .foregroundStyle(.secondary)
                .padding(.leading, 3)
                .frame(width: 48, height: 11, alignment: .leading)
                .background(LibraryPalette.surface, in: RoundedRectangle(cornerRadius: 3))
                HStack(spacing: 5) {
                    tile(.mountains)
                    tile(.quotes)
                }
            }
            .padding(7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(LibraryPalette.canvas)
        }
    }

    private func bar(width: CGFloat) -> some View {
        Capsule().fill(.secondary.opacity(0.4)).frame(width: width, height: 3)
    }

    private func tile(_ icon: KeptIcon) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            icon.image(size: 15)
                .foregroundStyle(icon == .quotes ? AnyShapeStyle(LibraryPalette.accent) : AnyShapeStyle(.white))
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background {
                    if icon == .quotes {
                        LibraryPalette.paper
                    } else {
                        LinearGradient(colors: [.teal, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
                    }
                }
            bar(width: 15)
                .padding(.leading, 4)
                .padding(.bottom, 4)
        }
        .background(LibraryPalette.surface)
        .clipShape(.rect(cornerRadius: 4))
        .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(LibraryPalette.line) }
    }
}

private extension AppTheme {
    var icon: KeptIcon {
        switch self {
        case .system: return .desktop
        case .light: return .sun
        case .dark: return .moon
        }
    }
}
