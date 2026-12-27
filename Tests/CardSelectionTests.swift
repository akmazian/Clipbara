import AppKit
import XCTest

@MainActor
final class CardSelectionTests: XCTestCase {
    private let ids = (0..<6).map { _ in UUID() }

    /// A panel that just opened, with its first card selected.
    private func opened() -> SearchState {
        let state = SearchState()
        state.ensureSelection(itemCount: ids.count)
        return state
    }

    private func picked(_ state: SearchState) -> [Int] {
        state.pickedIDs.map { ids.firstIndex(of: $0)! }
    }

    // MARK: What a click means

    func testClicksAndModifiers() {
        XCTAssertEqual(CardClick(clickCount: 1, modifiers: []), .select)
        XCTAssertEqual(CardClick(clickCount: 2, modifiers: []), .paste)
        XCTAssertEqual(CardClick(clickCount: 1, modifiers: .shift), .extend)
        // Shift+double-click pastes; the paste itself reads Shift for plain text.
        XCTAssertEqual(CardClick(clickCount: 2, modifiers: .shift), .paste)
        XCTAssertEqual(CardClick(clickCount: 1, modifiers: .command), .toggle)
        // Quick ⌘+clicks are clicks, never a paste.
        XCTAssertEqual(CardClick(clickCount: 2, modifiers: .command), .toggle)
        XCTAssertEqual(CardClick(clickCount: 1, modifiers: [.command, .shift]), .extend)
        // A third quick click must not paste again.
        XCTAssertEqual(CardClick(clickCount: 3, modifiers: []), .select)
    }

    // MARK: Single click

    func testAClickSelectsOneCardWithoutScrolling() {
        let state = opened()
        state.click(3, as: .select, in: ids)
        XCTAssertEqual(state.selectedIndex, 3)
        XCTAssertEqual(picked(state), [])
        XCTAssertFalse(state.scrollsToSelection, "the card would leave before the second click of a double-click")
        state.moveSelection(by: 1, maxIndex: 5)
        XCTAssertTrue(state.scrollsToSelection)
    }

    // MARK: Shift+click

    func testShiftClickSelectsTheSpanFromTheClickedCard() {
        let state = opened()
        state.click(1, as: .select, in: ids)
        state.click(4, as: .extend, in: ids)
        XCTAssertEqual(picked(state), [1, 2, 3, 4])
        XCTAssertEqual(state.selectedIndex, 4)
    }

    func testASpanStartsAtTheCardClickedFirst() {
        let state = opened()
        state.click(4, as: .select, in: ids)
        state.click(2, as: .extend, in: ids)
        XCTAssertEqual(picked(state), [4, 3, 2])
    }

    func testAnotherShiftClickKeepsTheStart() {
        let state = opened()
        state.click(2, as: .select, in: ids)
        state.click(5, as: .extend, in: ids)
        state.click(0, as: .extend, in: ids)
        XCTAssertEqual(picked(state), [2, 1, 0])
        state.click(2, as: .extend, in: ids)
        XCTAssertEqual(picked(state), [], "back to one card")
        XCTAssertEqual(state.selectedIndex, 2)
    }

    func testShiftClickStartsAtTheCardTheArrowsReached() {
        let state = opened()
        state.moveSelection(by: 1, maxIndex: 5)
        state.click(3, as: .extend, in: ids)
        XCTAssertEqual(picked(state), [1, 2, 3])
    }

    // MARK: ⌘+click

    func testCommandClickCollectsInTheOrderClicked() {
        let state = opened()
        state.click(4, as: .select, in: ids)
        state.click(0, as: .toggle, in: ids)
        state.click(2, as: .toggle, in: ids)
        XCTAssertEqual(picked(state), [4, 0, 2])
        state.click(0, as: .toggle, in: ids)
        XCTAssertEqual(picked(state), [4, 2])
        state.click(4, as: .toggle, in: ids)
        XCTAssertEqual(picked(state), [], "one card is no group")
        XCTAssertEqual(state.selectedIndex, 2)
    }

    /// The panel selects the first card by itself; nobody picked it.
    func testCommandClickLeavesOutTheCardSelectedOnOpening() {
        let state = opened()
        state.click(3, as: .toggle, in: ids)
        XCTAssertEqual(picked(state), [])
        XCTAssertEqual(state.selectedIndex, 3)
        state.click(5, as: .toggle, in: ids)
        XCTAssertEqual(picked(state), [3, 5])
    }

    func testCommandClickingTheOnlySelectedCardKeepsIt() {
        let state = opened()
        state.click(3, as: .select, in: ids)
        state.click(3, as: .toggle, in: ids)
        XCTAssertEqual(state.selectedIndex, 3)
        XCTAssertEqual(picked(state), [])
    }

    // MARK: How long a group lasts

    func testAGroupSurvivesNewResultsButNotAMoveOrASearch() {
        func group() -> SearchState {
            let state = opened()
            state.click(1, as: .select, in: ids)
            state.click(2, as: .extend, in: ids)
            return state
        }
        var state = group()
        state.ensureSelection(itemCount: 200)   // the next page loaded while scrolling
        XCTAssertEqual(picked(state), [1, 2])

        state.moveSelection(by: 1, maxIndex: 5)
        XCTAssertEqual(picked(state), [])
        state = group(); state.click(5, as: .select, in: ids)
        XCTAssertEqual(picked(state), [])
        state = group(); state.updateSearch("a")
        XCTAssertEqual(picked(state), [])
        state = group(); state.reset()
        XCTAssertEqual(picked(state), [])
        state = group(); state.toggleContentType(.image)
        XCTAssertEqual(picked(state), [])
    }
}
