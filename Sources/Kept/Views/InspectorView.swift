import KeptCore
import SwiftUI

struct InspectorView: View {
    @EnvironmentObject private var library: LibraryStore
    let item: Item
    let onClose: () -> Void
    let onDelete: () -> Void

    @Local private var note: String
    @Local private var title: String
    @Local private var copied = false

    init(item: Item, onClose: @escaping () -> Void, onDelete: @escaping () -> Void) {
        self.item = item
        self.onClose = onClose
        self.onDelete = onDelete
        _note = Local(wrappedValue: item.note)
        _title = Local(wrappedValue: item.title)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 7) {
                    item.icon.image(size: 17).foregroundStyle(LibraryPalette.accent)
                    Text(item.method == .snip ? "Snip" : item.kind.label)
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark").font(.system(size: 11, weight: .semibold))
                            .frame(width: 23, height: 23)
                            .background(LibraryPalette.inset, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Close inspector")
                    .accessibilityLabel("Close inspector")
                }
                .foregroundStyle(LibraryPalette.muted)

                TextField("Title", text: $title, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(LibraryPalette.heading(21))
                    .lineLimit(1...3)
                    .onChange(of: title) { library.setTitle(item.id, title) }

                if item.kind == .link {
                    // The whole address, right under the title: the tile below can only show part of it.
                    Text(item.text)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .padding(.top, -10)
                }

                preview

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) {
                        primaryActions
                        Spacer(minLength: 0)
                        itemActions
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        primaryActions
                        itemActions
                    }
                }
                .controlSize(.regular)

                section("Your Note") {
                    ZStack(alignment: .topLeading) {
                        if note.isEmpty {
                            Text("Why did you save this?")
                                .foregroundStyle(LibraryPalette.muted)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 8)
                                .allowsHitTesting(false)
                        }
                        TextEditor(text: $note)
                            .accessibilityLabel("Your Note")
                            .font(.body)
                            .scrollContentBackground(.hidden)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 8)
                            .frame(minHeight: 84)
                            .onChange(of: note) { library.setNote(item.id, note) }
                    }
                    .background(LibraryPalette.surface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(LibraryPalette.line)
                    }
                }

                if item.kind == .image {
                    section("Text in Image") {
                        if !item.ocrDone {
                            HStack(spacing: 6) {
                                ProgressView().controlSize(.small)
                                Text("Reading text…").foregroundStyle(.secondary)
                            }
                            .font(.callout)
                        } else if item.ocrText.isEmpty {
                            Text("No text found.")
                                .font(.callout)
                                .foregroundStyle(LibraryPalette.muted)
                        } else {
                            Text(item.ocrText)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                                .lineLimit(14)
                        }
                    }
                }

                if !item.aiDescription.isEmpty {
                    section("Generated Description") {
                        Text(item.aiDescription)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }

                Divider()
                section("Details") {
                    Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 16, verticalSpacing: 9) {
                        detail("Kind", item.kind.label)
                        detail("Captured", item.createdAt.formatted(date: .abbreviated, time: .shortened))
                        detail("Method", item.method.label)
                        if let app = item.sourceApp { detail("Source", app) }
                        if item.kind == .image { detail("Dimensions", "\(item.width) × \(item.height)") }
                        detail("ID", item.id)
                    }
                    .font(.callout)
                }
            }
            .padding(18)
        }
        .background(LibraryPalette.canvas)
        .ignoresSafeArea(.container, edges: .top)
    }

    private var primaryActions: some View {
        HStack(spacing: 6) {
            Button {
                guard library.copy(item) else { return }
                copied = true
                Task {
                    try? await Task.sleep(for: .seconds(1.2))
                    copied = false
                }
            } label: {
                Label(copied ? "Copied" : "Copy", icon: copied ? .check : .copy)
            }
            .buttonStyle(LibraryButtonStyle(prominent: true, compact: true))
            if item.kind != .text {
                Button {
                    library.open(item)
                } label: {
                    Label("Open", icon: .arrowSquareOut)
                }
                .buttonStyle(LibraryButtonStyle(compact: true))
            }
        }
        .fixedSize()
    }

    private var itemActions: some View {
        HStack(spacing: 6) {
            Button {
                library.toggleFavorite(item)
            } label: {
                (item.favorite ? KeptIcon.starFill : .star).image()
                    .foregroundStyle(item.favorite ? AnyShapeStyle(LibraryPalette.accent) : AnyShapeStyle(.secondary))
            }
            .buttonStyle(LibraryButtonStyle(compact: true))
            .accessibilityLabel(item.favorite ? "Remove from Favorites" : "Add to Favorites")
            .help(item.favorite ? "Remove from Favorites" : "Add to Favorites")
            Button(role: .destructive, action: onDelete) {
                KeptIcon.trash.image()
            }
            .buttonStyle(LibraryButtonStyle(compact: true))
            .accessibilityLabel("Delete item")
            .help("Delete item")
        }
        .fixedSize()
    }

    @ViewBuilder
    private var preview: some View {
        switch item.kind {
        case .image:
            Group {
                if item.isGIF, let url = item.assetURL {
                    AnimatedImage(url: url)
                } else {
                    ThumbnailView(item: item)
                }
            }
                .frame(maxWidth: .infinity)
                .frame(height: 190)
                .background(LibraryPalette.inset)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(LibraryPalette.line)
                }
                .onTapGesture(count: 2) { library.open(item) }
        case .text:
            ScrollView {
                Text(item.text)
                    .font(.callout)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
            }
            .frame(maxHeight: 220)
            .background(LibraryPalette.surface, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(LibraryPalette.line)
            }
        case .link:
            ItemPreview(item: item)
                .frame(height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func detail(_ label: String, _ value: String) -> some View {
        GridRow {
            Text(label)
                .foregroundStyle(.secondary)
                .gridColumnAlignment(.leading)
            Text(value)
                .textSelection(.enabled)
        }
    }
}
