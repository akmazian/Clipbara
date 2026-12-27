import AppKit
import XCTest

final class CardTintTests: XCTestCase {
    private func hue(_ color: NSColor) -> CGFloat { color.usingColorSpace(.sRGB)!.hueComponent }

    func testNoHeaderIsEverOrangeAndWhiteTextStaysReadable() {
        for step in 0..<360 {
            for saturation: CGFloat in [0.3, 0.7, 1] {
                for brightness: CGFloat in [0.3, 0.7, 1] {
                    let color = CardTint.header(hue: CGFloat(step) / 360, saturation: saturation, brightness: brightness)
                    XCTAssertFalse(CardTint.orangeHues.contains(hue(color)), "hue \(step)")
                    XCTAssertGreaterThanOrEqual(CardTint.contrastWithWhite(color), CardTint.minimumContrast(hue: hue(color)) - 0.02, "hue \(step)")
                }
            }
        }
    }

    func testPinboardColorsAreNotOrangeAndAreReadable() {
        XCTAssertEqual(PinboardColors.names.count, PinboardColors.palette.count)
        for color in PinboardColors.palette {
            XCTAssertFalse(CardTint.orangeHues.contains(hue(color)))
            XCTAssertGreaterThanOrEqual(CardTint.contrastWithWhite(color), min(CardTint.minimumContrast(hue: hue(color)) - 0.2, 2.7))
        }
    }

    func testTheMainColorOfAnIconWinsOverWhiteAndClearPixels() {
        let blue: [UInt8] = [20, 90, 240, 255], white: [UInt8] = [255, 255, 255, 255], clear: [UInt8] = [255, 0, 0, 0]
        let red: [UInt8] = [240, 20, 60, 255]
        let pixels = Array(repeating: white, count: 50) + Array(repeating: blue, count: 20)
            + Array(repeating: red, count: 5) + Array(repeating: clear, count: 40)
        XCTAssertEqual(hue(CardTint.header(fromRGBA: pixels.flatMap { $0 })), 0.61, accuracy: 0.03)
    }

    func testAGrayOrEmptyIconIsNeutral() {
        XCTAssertEqual(CardTint.header(fromRGBA: Array(repeating: 200, count: 400)), CardTint.neutral)
        XCTAssertEqual(CardTint.header(fromRGBA: []), CardTint.neutral)
    }

    func testNewPinboardsGetUnusedColorsAndKeepThem() {
        let defaults = UserDefaults(suiteName: "CardTintTests")!
        defer { defaults.removePersistentDomain(forName: "CardTintTests") }
        let a = UUID(), b = UUID(), c = UUID()
        var colors = PinboardColors(defaults: defaults)
        colors.assign(to: [a, b])
        XCTAssertEqual(colors.indexes[a.uuidString], 0)
        XCTAssertEqual(colors.indexes[b.uuidString], 1)
        colors.save(defaults: defaults)

        var later = PinboardColors(defaults: defaults)
        later.assign(to: [c, b])
        XCTAssertEqual(later.indexes, [b.uuidString: 1, c.uuidString: 0])
    }
}
