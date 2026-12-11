import SwiftUI

enum LibraryPalette {
    static let canvas = adaptive(0xFCFBF9, 0x191918)
    static let sidebar = adaptive(0xF3F1ED, 0x212120)
    static let surface = adaptive(0xFFFFFF, 0x282827)
    static let inset = adaptive(0xEEECE8, 0x323230)
    static let line = adaptive(0xE3E0DA, 0x3D3D3A)
    static let selection = adaptive(0xEAE7E1, 0x393836)
    static let paper = adaptive(0xFBF0D9, 0x3C3328)
    static let paperInk = adaptive(0x372C21, 0xF5E5C9)
    static let muted = adaptive(0x6E6A64, 0xB4B2AB)
    static let shadow = Color.black.opacity(0.065)

    /// The accent the user chose in Settings › Appearance. A style rather than a fixed colour: it is looked
    /// up in the environment when drawn, so every view follows a change without observing the settings.
    static let accent = KeptAccent()

    static func heading(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .default)
    }

    fileprivate static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(
                srgbRed: CGFloat((hex >> 16) & 255) / 255,
                green: CGFloat((hex >> 8) & 255) / 255,
                blue: CGFloat(hex & 255) / 255,
                alpha: 1
            )
        })
    }
}

extension AccentChoice {
    private static let colors: [AccentChoice: Color] = Dictionary(uniqueKeysWithValues: allCases.map {
        ($0, LibraryPalette.adaptive($0.hex.light, $0.hex.dark))
    })

    /// Light or dark variant, following the appearance it is drawn in.
    var color: Color { Self.colors[self]! }

    /// Fill for system controls (prominent buttons, switches). They draw a white label on it, so a deep
    /// value is used in both appearances; the pale dark-mode accent would wash the label out.
    var controlColor: Color { Self.controlColors[self]! }

    private static let controlColors: [AccentChoice: Color] = Dictionary(uniqueKeysWithValues: allCases.map {
        ($0, LibraryPalette.adaptive($0.controlHex.light, $0.controlHex.dark))
    })
}

private struct AccentKey: EnvironmentKey {
    static let defaultValue = AccentChoice.terracotta
}

extension EnvironmentValues {
    var keptAccent: AccentChoice {
        get { self[AccentKey.self] }
        set { self[AccentKey.self] = newValue }
    }
}

struct KeptAccent: ShapeStyle {
    func resolve(in environment: EnvironmentValues) -> Color {
        environment.keptAccent.color
    }
}

/// Applies the user's accent to a window's content. Every window root uses it, including the panels
/// AppKit hosts, so a change in Settings shows everywhere at once.
struct KeptTheme: ViewModifier {
    @ObservedObject private var settings = AppServices.shared.settings

    func body(content: Content) -> some View {
        content
            .environment(\.keptAccent, settings.accent)
            .tint(settings.accent.controlColor)
    }
}

extension View {
    func keptTheme() -> some View { modifier(KeptTheme()) }
}

/// Small buttons used in the library, inspector and empty states.
struct LibraryButtonStyle: ButtonStyle {
    var prominent = false
    var compact = false
    @Environment(\.keptAccent) private var accent
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: compact ? 8 : 10, style: .continuous)
        configuration.label
            .font(.system(size: compact ? 12 : 13, weight: .semibold))
            .padding(.horizontal, compact ? 7 : 13)
            .frame(height: compact ? 30 : 35)
            .foregroundStyle(prominent ? Color.white : .primary)
            .background(prominent ? accent.controlColor : LibraryPalette.surface, in: shape)
            .overlay {
                shape.strokeBorder(prominent ? Color.black.opacity(0.08) : LibraryPalette.line)
            }
            .shadow(color: LibraryPalette.shadow, radius: 1.5, y: 1)
            .brightness(configuration.isPressed ? -0.08 : 0)
            .opacity(enabled ? 1 : 0.45)
            .contentShape(shape)
    }
}

struct KeyHint: View {
    let keys: String

    init(_ keys: String) { self.keys = keys }

    var body: some View {
        Text(keys)
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .lineLimit(1)
            .padding(.horizontal, 5)
            .frame(height: 19)
            .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(.primary.opacity(0.07)) }
            .fixedSize()
    }
}
