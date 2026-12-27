import SwiftUI
import SwiftData

struct ClipboardCardView: View {
    let item: ClipboardItem
    var isSelected: Bool = false
    /// One of several selected cards, whose menu acts on all of them.
    var isInGroup: Bool = false
    var searchText: String = ""
    var cardWidth: CGFloat = 190
    var cardHeight: CGFloat = 240
    var pinboards: [Pinboard] = []
    var enableDrag: Bool = true
    var showsManagementMenu: Bool = true
    var onDelete: (() -> Void)? = nil
    var onRemoveFromPinboard: (() -> Void)? = nil
    /// The pinboard this card is shown in, if any. Its cards get Rename, Move
    /// and Add to other pinboards.
    var currentPinboardID: UUID? = nil
    var onMoveToPinboard: ((Pinboard) -> Void)? = nil
    /// Header color on a pinboard. In history the header takes the app's color.
    var pinboardColor: Color? = nil

    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext
    @State private var isHovered = false
    @State private var isRenaming = false
    @State private var renameText = ""

    var body: some View {
        if item.isDeleted || item.modelContext == nil {
            EmptyView()
        } else {
            cardBody
        }
    }

    private var cardBody: some View {
        cardSurface
        .onHover { hovering in
            isHovered = hovering
            if hovering {
                appState.hoveredClipID = item.id
            } else if appState.hoveredClipID == item.id {
                appState.hoveredClipID = nil
            }
        }
        .onTapGesture { appState.clickCard(item) }
        .optionalDrag(enabled: enableDrag) {
            appState.draggedClipboardItemID = item.id
            appState.draggedPinboardEntry = nil
            return item.dragProvider()
        } preview: {
            dragPreview
        }
        .optionalContextMenu(enabled: hasMenu) {
            if isInGroup { groupMenuItems } else { menuItems }
        }
        .alert("Rename", isPresented: $isRenaming) {
            TextField("Card name", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                let trimmed = renameText.trimmingCharacters(in: .whitespaces)
                item.userTitle = trimmed.isEmpty ? nil : trimmed
                try? modelContext.save()
            }
        }
    }

    private var hasMenu: Bool {
        showsManagementMenu || onRemoveFromPinboard != nil
    }

    @ViewBuilder
    private var groupMenuItems: some View {
        let count = appState.pickedItems.count
        Button(appState.clipQueue.isActive ? "Add \(count) Clips to Queue" : "Start Queue with \(count) Clips") {
            appState.queuePickedItems()
        }
        Divider()
        Button(onRemoveFromPinboard == nil ? "Delete \(count) Clips" : "Remove \(count) Clips from Pinboard", role: .destructive) {
            appState.deletePickedItems()
        }
    }

    @ViewBuilder
    private var menuItems: some View {
        if PasteService.supportsPlainText(item) {
            Button("Paste with Formatting") { appState.paste(item, asPlainText: false) }
            Button("Paste as Plain Text") { appState.paste(item, asPlainText: true) }
        } else {
            Button("Paste") { appState.paste(item) }
        }
        let otherPinboards = pinboards.filter { $0.id != currentPinboardID }
        if showsManagementMenu || currentPinboardID != nil {
            Divider()
            Button("Rename") {
                renameText = item.userTitle ?? ""
                isRenaming = true
            }
            if AppState.canEdit(item) {
                Button("Edit Text\u{2026}") { appState.editClip(item) }
            }
            if let onMoveToPinboard, !otherPinboards.isEmpty {
                Menu("Move to Pinboard") {
                    ForEach(otherPinboards) { pinboard in
                        Button(pinboard.name) { onMoveToPinboard(pinboard) }
                    }
                }
            }
            if !otherPinboards.isEmpty {
                Menu("Add to Pinboard") {
                    ForEach(otherPinboards) { pinboard in
                        let alreadyAdded = pinboard.entries.contains { $0.clipboardItem?.id == item.id }
                        Button {
                            addToPinboard(pinboard)
                        } label: {
                            if alreadyAdded {
                                Label(pinboard.name, systemImage: "checkmark")
                            } else {
                                Text(pinboard.name)
                            }
                        }
                        .disabled(alreadyAdded)
                    }
                }
            }
        }
        if showsManagementMenu {
            Divider()
            Button("Delete Clip", role: .destructive) {
                deleteItem()
                onDelete?()
            }
        }
        if let onRemoveFromPinboard {
            Divider()
            Button("Remove from Pinboard", role: .destructive) {
                onRemoveFromPinboard()
            }
        }
    }

    private var cardSurface: some View {
        let shape = RoundedRectangle(cornerRadius: DesignTokens.Card.cornerRadius, style: .continuous)

        return VStack(spacing: 0) {
            headerView
            contentView
        }
        .frame(width: cardWidth, height: cardHeight)
        .background(DesignTokens.Card.backgroundColor(for: colorScheme))
        .clipShape(shape)
        .overlay(shape.strokeBorder(DesignTokens.Card.borderColor(for: colorScheme), lineWidth: 0.5))
        // The ring sits around the card, so it covers none of it.
        .overlay {
            RoundedRectangle(cornerRadius: DesignTokens.Card.cornerRadius + DesignTokens.Selection.borderWidth, style: .continuous)
                .strokeBorder(DesignTokens.Selection.borderColor, lineWidth: DesignTokens.Selection.borderWidth)
                .padding(-DesignTokens.Selection.borderWidth)
                .opacity(isSelected ? 1 : 0)
        }
        .shadow(color: .black.opacity(isHovered ? 0.20 : 0.10), radius: isHovered ? 9 : 4, y: isHovered ? 4 : 1)
        .scaleEffect(isHovered && !isSelected ? DesignTokens.Selection.hoverScale : 1)
        .zIndex(isHovered ? 1 : 0)
        .animation(.spring(response: 0.28, dampingFraction: 0.75), value: isHovered)
        .animation(.easeOut(duration: 0.12), value: isSelected)
    }

    private var dragPreview: some View {
        cardSurface
            .opacity(0.36)
            .scaleEffect(0.94)
    }

    // MARK: - Header

    private var headerHeight: CGFloat {
        (cardHeight * DesignTokens.Card.headerRatio).rounded()
    }

    private var headerView: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(TextHighlighter.highlight(item.userTitle ?? item.contentType.displayName, query: searchText))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                if pinboardColor == nil {
                    Text(RelativeTimeFormatter.string(for: item.copiedAt))
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            .lineLimit(1)
            .padding(.leading, DesignTokens.Card.padding)

            Spacer(minLength: 0)

            if pinboardColor == nil, let bundleId = item.sourceAppBundleId,
               AppIconProvider.hasIcon(for: bundleId) {
                // Larger than the header, which cuts it off, so the icon's own
                // clear margin disappears.
                Image(nsImage: AppIconProvider.icon(for: bundleId, size: 128))
                    .resizable()
                    .frame(width: headerHeight * 1.3, height: headerHeight * 1.3)
                    .frame(width: headerHeight * 1.12, height: headerHeight)
                    .help(item.sourceAppName ?? "")
            }
        }
        .frame(height: headerHeight)
        .background(pinboardColor ?? AppColorProvider.headerColor(for: item.sourceAppBundleId))
        .clipped()
    }

    // MARK: - Content

    private var contentView: some View {
        cardContent
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
    }

    @ViewBuilder
    private var cardContent: some View {
        switch item.contentType {
        case .plainText, .richText, .html, .unknown:
            TextCardContent(item: item, searchText: searchText)
                .padding([.horizontal, .top], DesignTokens.Card.padding)
                .mask {
                    // Fades out above the count.
                    VStack(spacing: 0) {
                        Color.black
                        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                            .frame(height: 34)
                        Color.clear.frame(height: 20)
                    }
                }
                .overlay(alignment: .bottom) {
                    Text("\(item.textContent?.count ?? 0) characters")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 7)
                }
        case .image:
            ImageCardContent(item: item)
                .overlay(alignment: .bottom) {
                    if let bytes = ImageByteCounts.shared.byteCount(of: item) {
                        Text(bytes.formatted(.byteCount(style: .file)))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .frame(height: 20)
                            .background(.black.opacity(0.5), in: Capsule())
                            .padding(.bottom, 8)
                    }
                }
        case .url:
            LinkCardContent(item: item, searchText: searchText)
        case .fileURL:
            FileCardContent(item: item, searchText: searchText)
        case .color:
            ColorCardContent(item: item)
        }
    }

    private func addToPinboard(_ pinboard: Pinboard) {
        let nextOrder = (pinboard.entries.map(\.displayOrder).max() ?? -1) + 1
        let entry = PinboardEntry(clipboardItem: item, pinboard: pinboard, displayOrder: nextOrder)
        modelContext.insert(entry)
        item.isPinned = true
        try? modelContext.save()
    }

    private func deleteItem() {
        appState.deleteClip(item)
    }
}

// MARK: - Conditional Drag Modifier

private extension View {
    @ViewBuilder
    func optionalDrag<Preview: View>(
        enabled: Bool,
        provider: @escaping () -> NSItemProvider,
        @ViewBuilder preview: () -> Preview
    ) -> some View {
        if enabled {
            self.onDrag(provider, preview: preview)
        } else {
            self
        }
    }

    @ViewBuilder
    func optionalContextMenu<Content: View>(
        enabled: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        if enabled {
            self.contextMenu(menuItems: content)
        } else {
            self
        }
    }
}
