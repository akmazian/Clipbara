import SwiftUI
import AppKit

struct FileCardContent: View {
    let item: ClipboardItem
    var searchText: String = ""
    @Environment(\.colorScheme) private var colorScheme
    @State private var icon: NSImage?

    private var names: [String] {
        (item.textContent ?? "File").components(separatedBy: "\n")
    }

    private var title: String {
        names.count > 1 ? String(localized: "\(names.count) files") : names[0]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(nsImage: icon ?? NSWorkspace.shared.icon(for: .data))
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 76, maxHeight: 76)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Text(TextHighlighter.highlight(title, query: searchText))
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundStyle(DesignTokens.Body.textColor(for: colorScheme))

            Text(TextHighlighter.highlight(detail, query: searchText))
                .font(.system(size: 10.5))
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundStyle(.secondary)
        }
        .padding(DesignTokens.Card.padding)
        .task(id: item.id) {
            let url = CopiedFiles.decode(item.rawData).first
            icon = url.map { NSWorkspace.shared.icon(forFile: $0.path) }
        }
    }

    /// The other names, or the folder of a single file.
    private var detail: String {
        if names.count > 1 { return names.joined(separator: ", ") }
        guard let url = CopiedFiles.decode(item.rawData).first else { return "" }
        return (url.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath
    }
}
