import SwiftUI

struct LinkCardContent: View {
    let item: ClipboardItem
    var searchText: String = ""
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(LinkPreviewPolicy.enabledDefaultsKey) private var showsPreviews = false
    @State private var preview: LinkPreviewStore.Entry?

    init(item: ClipboardItem, searchText: String = "") {
        self.item = item
        self.searchText = searchText
        // Start with a preview already in memory so reopening the panel
        // doesn't flash the plain card first.
        if LinkPreviewPolicy.isEnabled, let url = LinkPreviewStore.url(from: item.textContent) {
            _preview = State(initialValue: LinkPreviewStore.shared.cachedEntry(for: url))
        }
    }

    private var urlString: String {
        item.textContent ?? ""
    }

    private var domain: String {
        guard let url = URL(string: urlString) else { return urlString }
        return url.host ?? urlString
    }

    private var textColor: Color {
        DesignTokens.Body.textColor(for: colorScheme)
    }

    var body: some View {
        Group {
            if showsPreviews, let preview, preview.hasContent {
                previewBody(preview)
            } else {
                plainBody
            }
        }
        .task(id: "\(showsPreviews)|\(urlString)") {
            await loadPreview()
        }
    }

    private func loadPreview() async {
        guard showsPreviews,
              let url = LinkPreviewStore.url(from: urlString),
              LinkPreviewPolicy.shouldFetch(url) else {
            preview = nil
            return
        }
        if let hit = LinkPreviewStore.shared.cachedEntry(for: url) {
            preview = hit
            return
        }
        let loaded = await LinkPreviewStore.shared.entry(for: url)
        guard !Task.isCancelled else { return }
        preview = loaded
    }

    // MARK: - Plain

    private var plainBody: some View {
        card(title: domain, titleLines: 1) {
            Image(systemName: "link")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(textColor.opacity(0.22))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Preview

    private func previewBody(_ preview: LinkPreviewStore.Entry) -> some View {
        card(title: preview.title ?? domain, titleLines: titleLineLimit) {
            if let image = preview.image {
                Color.clear
                    .overlay {
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipped()
            } else if let icon = preview.icon {
                Image(nsImage: icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 44, height: 44)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Image(systemName: "globe")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(textColor.opacity(0.22))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    /// Picture on top, title and address below.
    private func card(title: String, titleLines: Int, @ViewBuilder picture: () -> some View) -> some View {
        VStack(spacing: 0) {
            picture()
                .background(textColor.opacity(colorScheme == .dark ? 0.06 : 0.035))

            VStack(alignment: .leading, spacing: 2) {
                Text(TextHighlighter.highlight(title, query: searchText))
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(titleLines)
                    .foregroundStyle(textColor)
                Text(TextHighlighter.highlight(address, query: searchText))
                    .font(.system(size: 10.5))
                    .lineLimit(1)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DesignTokens.Card.padding)
            .padding(.vertical, 8)
        }
    }

    /// The link without its scheme.
    private var address: String {
        urlString.replacingOccurrences(of: "^https?://(www\\.)?", with: "", options: .regularExpression)
    }

    /// An X post's title is its text, so it gets more lines.
    private var titleLineLimit: Int {
        LinkPreviewStore.url(from: urlString).map(XPostEmbed.isPost) == true ? 3 : 1
    }
}
