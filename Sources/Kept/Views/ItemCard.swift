import KeptCore
import SwiftUI

struct ThumbnailView: View {
    let item: Item
    var contentMode: ContentMode = .fit
    @Local private var image: NSImage? = nil

    var body: some View {
        ZStack {
            if let image = image ?? ThumbnailCache.shared.cached(item.id) {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: contentMode)
            }
        }
        .task(id: item.id) {
            image = await ThumbnailCache.shared.image(for: item)
        }
    }
}

/// Links never load favicons or previews over the network. The host alone determines
/// the color and initial so references from one site are easy to spot together.
private struct LinkPreview: View {
    let item: Item
    let compact: Bool

    private var tint: Color {
        let hues = [0.60, 0.47, 0.71, 0.04, 0.36]
        let index = item.host.utf8.reduce(0) { ($0 * 31 + Int($1)) % hues.count }
        return Color(hue: hues[index], saturation: 0.48, brightness: 0.46)
    }

    var body: some View {
        let tone = tint
        ZStack {
            LinearGradient(colors: [tone, Color(white: 0.105)],
                           startPoint: .topTrailing, endPoint: .bottomLeading)
            if compact {
                KeptIcon.link.image(size: 17)
            } else {
                Canvas { context, size in
                    let radius = min(size.width * 0.38, size.height * 0.51)
                    context.translateBy(x: size.width * 0.86, y: size.height * 0.11)
                    context.rotate(by: .degrees(28))
                    for index in 0...10 {
                        let width = radius * cos(Double(index) * .pi / 22)
                        let oval = CGRect(x: -width, y: -radius, width: width * 2, height: radius * 2)
                        context.stroke(Path(ellipseIn: oval), with: .color(.white.opacity(0.18)), lineWidth: 0.7)
                    }
                }
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(item.host.prefix(1).uppercased())
                            .font(.system(size: 18, weight: .semibold, design: .serif))
                            .frame(width: 31, height: 31)
                            .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 9))
                        Spacer()
                        KeptIcon.arrowUpRight.image(size: 18)
                    }
                    Spacer(minLength: 2)
                    Text(item.host)
                        .font(.system(size: 18, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .truncationMode(.middle)
                    if let path = item.linkURL?.path, !path.isEmpty, path != "/" {
                        Text(path)
                            .font(.system(size: 11, design: .monospaced))
                            .lineLimit(1)
                            .opacity(0.82)
                    }
                }
                .padding(14)
            }
        }
        .foregroundStyle(.white)
        .clipped()
    }
}

struct ItemPreview: View {
    let item: Item
    var compact = false
    var crop = true

    var body: some View {
        switch item.kind {
        case .image:
            LibraryPalette.inset
                .overlay {
                    ThumbnailView(item: item, contentMode: crop ? .fill : .fit)
                        .padding(crop ? 0 : 6)
                }
                .clipped()
        case .text:
            LibraryPalette.paper.overlay(alignment: compact ? .center : .topLeading) {
                if compact {
                    KeptIcon.quotes.image(size: 17)
                        .foregroundStyle(LibraryPalette.paperInk)
                } else {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("“")
                            .font(.system(size: 43, weight: .bold, design: .serif))
                            .frame(height: 23, alignment: .top)
                            .foregroundStyle(LibraryPalette.accent)
                            .accessibilityHidden(true)
                        Text(String(item.text.prefix(420)))
                            .font(.system(size: 16, weight: .medium, design: .serif))
                            .lineSpacing(2)
                            .foregroundStyle(LibraryPalette.paperInk)
                            .multilineTextAlignment(.leading)
                            .lineLimit(6)
                    }
                    .padding(16)
                }
            }
        case .link:
            LinkPreview(item: item, compact: compact)
        }
    }
}

struct ItemCard: View {
    let item: Item
    let selected: Bool
    var previewHeight: CGFloat = 152
    var crop = true
    @Local private var hovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ItemPreview(item: item, crop: crop)
                .frame(height: previewHeight)
                .clipped()
                .overlay(alignment: .bottomTrailing) {
                    if item.isGIF {
                        Text("GIF")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(LibraryPalette.surface, in: RoundedRectangle(cornerRadius: 4))
                            .padding(8)
                    }
                }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    item.icon.image(size: 15)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text(item.displayTitle)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if item.favorite {
                        KeptIcon.starFill.image(size: 14)
                            .foregroundStyle(LibraryPalette.accent)
                            .accessibilityLabel("Favorite")
                    }
                }
                .font(.system(size: 13))
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    Text(subtitle(at: context.date))
                        .lineLimit(1)
                        .help(item.note.isEmpty ? item.createdAt.formatted() : item.note)
                }
                .font(.system(size: 11))
                .foregroundStyle(LibraryPalette.muted)
                .padding(.leading, 21)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(LibraryPalette.accent.opacity(selected ? 0.085 : 0))
        }
        .background(LibraryPalette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(border, lineWidth: selected ? 2 : 1)
        }
        .shadow(color: hovering ? .black.opacity(0.13) : LibraryPalette.shadow,
                radius: hovering ? 8 : 2.5, y: hovering ? 4 : 1.5)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var border: AnyShapeStyle {
        if selected { return AnyShapeStyle(LibraryPalette.accent) }
        return hovering ? AnyShapeStyle(Color.primary.opacity(0.28)) : AnyShapeStyle(Color.primary.opacity(0.09))
    }

    private func subtitle(at now: Date) -> String {
        let when = item.age(at: now)
        if !item.note.isEmpty { return item.note.replacingOccurrences(of: "\n", with: " ") }
        if let app = item.sourceApp { return "\(app) · \(when)" }
        return "\(item.method.label) · \(when)"
    }
}
