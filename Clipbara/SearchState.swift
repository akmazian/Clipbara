import SwiftUI

/// What a click on a card does.
enum CardClick: Equatable {
    case select, extend, toggle, paste

    init(clickCount: Int, modifiers: NSEvent.ModifierFlags) {
        if modifiers.contains(.command), !modifiers.contains(.shift) {
            self = .toggle
        } else if clickCount == 2 {
            self = .paste
        } else {
            self = modifiers.contains(.shift) ? .extend : .select
        }
    }
}

@MainActor
@Observable
final class SearchState {
    var searchText: String = ""
    var debouncedSearchText: String = ""
    var selectedContentTypes: Set<ContentType> = []
    var dateFilter: DateFilter = .all
    /// The selected card, or the last one clicked in a group. Setting it goes
    /// back to one card.
    var selectedIndex: Int? = nil {
        didSet {
            pickedIDs = []
            anchorID = nil
            isAutomaticSelection = false
            scrollsToSelection = true
        }
    }

    /// Every card of a group picked with Shift+click or ⌘+click, in the order
    /// picked. Empty while only one card is selected.
    private(set) var pickedIDs: [UUID] = []
    /// False after a click: scrolling to the card would move it away from the
    /// pointer before the second click of a double-click.
    private(set) var scrollsToSelection = true
    /// Where a Shift+click span starts.
    @ObservationIgnored private var anchorID: UUID?
    /// The panel selected its first card by itself, so ⌘+click doesn't keep it.
    @ObservationIgnored private var isAutomaticSelection = false

    private var debounceTask: Task<Void, Never>?

    enum DateFilter: String, CaseIterable, Sendable {
        case all = "All"
        case today = "Today"
        case thisWeek = "This Week"
        case thisMonth = "This Month"

        /// Localized menu title. `rawValue` stays the stable English identifier.
        var displayName: String {
            switch self {
            case .all: String(localized: "All")
            case .today: String(localized: "Today")
            case .thisWeek: String(localized: "This Week")
            case .thisMonth: String(localized: "This Month")
            }
        }

        var startDate: Date? {
            let calendar = Calendar.current
            switch self {
            case .all: return nil
            case .today: return calendar.startOfDay(for: Date())
            case .thisWeek:
                return calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))
            case .thisMonth:
                return calendar.date(from: calendar.dateComponents([.year, .month], from: Date()))
            }
        }
    }

    var isActive: Bool {
        !searchText.isEmpty || !selectedContentTypes.isEmpty || dateFilter != .all
    }

    func updateSearch(_ text: String) {
        // The field writes its text back when it loses focus. Same text, same
        // results: keep the selection (Tab out of the field relies on it).
        guard text != searchText else { return }
        searchText = text
        selectedIndex = nil
        debounceTask?.cancel()
        debounceTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            debouncedSearchText = text
        }
    }

    func reset() {
        searchText = ""
        debouncedSearchText = ""
        selectedContentTypes = []
        dateFilter = .all
        selectedIndex = nil
        debounceTask?.cancel()
    }

    func clearSearch() {
        searchText = ""
        debouncedSearchText = ""
        selectedIndex = nil
        debounceTask?.cancel()
    }

    func toggleContentType(_ type: ContentType) {
        if selectedContentTypes.contains(type) {
            selectedContentTypes.remove(type)
        } else {
            selectedContentTypes.insert(type)
        }
        selectedIndex = nil
    }

    func isSelected(_ id: UUID, at index: Int) -> Bool {
        pickedIDs.isEmpty ? selectedIndex == index : pickedIDs.contains(id)
    }

    /// Changes the selection for a click on the card at `index` of `ids`, the
    /// cards shown.
    func click(_ index: Int, as click: CardClick, in ids: [UUID]) {
        let id = ids[index]
        let current = selectedIndex.flatMap { ids.indices.contains($0) ? ids[$0] : nil }
        var group: [UUID] = []
        var anchor = id

        switch click {
        case .select, .paste:
            break
        case .extend:
            let start = anchorID.flatMap(ids.firstIndex(of:)) ?? selectedIndex.map { min($0, ids.count - 1) } ?? index
            anchor = ids[start]
            group = start <= index ? Array(ids[start...index]) : ids[index...start].reversed()
        case .toggle:
            group = pickedIDs.isEmpty ? [isAutomaticSelection ? nil : current].compactMap { $0 } : pickedIDs
            if let picked = group.firstIndex(of: id) {
                group.remove(at: picked)
            } else {
                group.append(id)
            }
            anchor = group.last ?? id
        }

        let selected = click == .toggle ? anchor : id
        selectedIndex = ids.firstIndex(of: selected) ?? index
        pickedIDs = group.count > 1 ? group : []
        anchorID = anchor
        scrollsToSelection = false
    }

    func moveSelection(by offset: Int, maxIndex: Int) {
        guard maxIndex >= 0 else { selectedIndex = nil; return }
        if let current = selectedIndex {
            selectedIndex = max(0, min(current + offset, maxIndex))
        } else {
            selectedIndex = 0
        }
    }

    func ensureSelection(itemCount: Int) {
        guard itemCount > 0 else {
            selectedIndex = nil
            return
        }

        if let current = selectedIndex {
            // Left alone when it still fits: setting it would end a group.
            if !(0..<itemCount).contains(current) {
                selectedIndex = max(0, min(current, itemCount - 1))
            }
        } else {
            selectedIndex = 0
            isAutomaticSelection = true
        }
    }
}
