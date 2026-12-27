import AppKit
import SwiftUI

/// Header colors of the cards. In history a card takes the color of the app
/// it came from; on a pinboard, the pinboard's color.
enum CardTint {
    /// For apps with a gray or missing icon.
    static let neutral = NSColor(srgbRed: 0.37, green: 0.41, blue: 0.49, alpha: 1)

    /// Hues that read as orange. No header uses them: redder ones become
    /// rose, yellower ones gold.
    static let orangeHues: ClosedRange<CGFloat> = 0.025...0.128

    static func header(hue: CGFloat, saturation: CGFloat, brightness: CGFloat) -> NSColor {
        var hue = hue
        if orangeHues.contains(hue) {
            hue = hue < 0.085 ? 0.965 : 0.135
        }
        let saturation = min(max(saturation, 0.60), 0.82)
        var brightness = min(max(brightness, 0.62), 0.92)
        var color = make(hue, saturation, brightness)
        // White text has to stay readable on it. Gold gets some slack: any
        // darker and it turns olive.
        let minimum = minimumContrast(hue: hue)
        while contrastWithWhite(color) < minimum, brightness > 0.3 {
            brightness -= 0.02
            color = make(hue, saturation, brightness)
        }
        return color
    }

    static func minimumContrast(hue: CGFloat) -> CGFloat {
        (0.128...0.18).contains(hue) ? 2.2 : 3
    }

    private static func make(_ h: CGFloat, _ s: CGFloat, _ b: CGFloat) -> NSColor {
        let rgb = NSColor(colorSpace: .sRGB, hue: h, saturation: s, brightness: b, alpha: 1)
        return rgb
    }

    static func contrastWithWhite(_ color: NSColor) -> CGFloat {
        1.05 / (luminance(color) + 0.05)
    }

    static func luminance(_ color: NSColor) -> CGFloat {
        guard let rgb = color.usingColorSpace(.sRGB) else { return 0 }
        func linear(_ v: CGFloat) -> CGFloat { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(rgb.redComponent) + 0.7152 * linear(rgb.greenComponent) + 0.0722 * linear(rgb.blueComponent)
    }

    /// The most common strong color of an icon: pixels vote for their hue,
    /// weighted by how vivid they are. An average would turn a colorful icon
    /// into mud.
    static func header(fromRGBA pixels: [UInt8]) -> NSColor {
        let binCount = 24
        var bins = [(weight: CGFloat, x: CGFloat, y: CGFloat, s: CGFloat, b: CGFloat)](
            repeating: (0, 0, 0, 0, 0), count: binCount)
        var opaque: CGFloat = 0
        for i in stride(from: 0, to: pixels.count - 3, by: 4) where pixels[i + 3] > 127 {
            opaque += 1
            let r = CGFloat(pixels[i]) / 255, g = CGFloat(pixels[i + 1]) / 255, b = CGFloat(pixels[i + 2]) / 255
            let high = max(r, g, b), delta = high - min(r, g, b)
            guard high > 0.15, delta / high > 0.25 else { continue }
            var h: CGFloat = high == r ? (g - b) / delta : high == g ? 2 + (b - r) / delta : 4 + (r - g) / delta
            h = (h / 6 + 1).truncatingRemainder(dividingBy: 1)
            let s = delta / high, weight = s * high
            let bin = min(Int(h * CGFloat(binCount)), binCount - 1)
            bins[bin].weight += weight
            bins[bin].x += weight * cos(h * 2 * .pi)
            bins[bin].y += weight * sin(h * 2 * .pi)
            bins[bin].s += weight * s
            bins[bin].b += weight * high
        }
        guard let top = bins.max(by: { $0.weight < $1.weight }), opaque > 0,
              top.weight / opaque > 0.03 else { return neutral }
        let hue = (atan2(top.y, top.x) / (2 * .pi) + 1).truncatingRemainder(dividingBy: 1)
        return header(hue: hue, saturation: top.s / top.weight, brightness: top.b / top.weight)
    }
}

/// The color of each pinboard: the next unused one when it is first shown,
/// until another is picked from the tab's menu. Kept in the settings, so the
/// store keeps the schema that every release can open.
struct PinboardColors {
    static let defaultsKey = "pinboardColors"
    static let names = ["Rose", "Gold", "Green", "Blue", "Purple", "Teal", "Pink", "Graphite"]
    static let palette: [NSColor] = [
        .init(srgbRed: 0.90, green: 0.30, blue: 0.36, alpha: 1),
        .init(srgbRed: 0.82, green: 0.69, blue: 0.13, alpha: 1),
        .init(srgbRed: 0.24, green: 0.64, blue: 0.36, alpha: 1),
        .init(srgbRed: 0.23, green: 0.50, blue: 0.95, alpha: 1),
        .init(srgbRed: 0.58, green: 0.36, blue: 0.86, alpha: 1),
        .init(srgbRed: 0.10, green: 0.60, blue: 0.64, alpha: 1),
        .init(srgbRed: 0.88, green: 0.34, blue: 0.62, alpha: 1),
        CardTint.neutral,
    ]

    /// Pinboard id to index in `palette`.
    var indexes: [String: Int]

    init(defaults: UserDefaults = .standard) {
        indexes = defaults.dictionary(forKey: Self.defaultsKey) as? [String: Int] ?? [:]
    }

    /// Gives new pinboards a color and forgets deleted ones.
    mutating func assign(to ids: [UUID]) {
        let keys = ids.map(\.uuidString)
        indexes = indexes.filter { keys.contains($0.key) }
        for key in keys where indexes[key] == nil {
            let uses = Dictionary(grouping: indexes.values, by: { $0 }).mapValues(\.count)
            indexes[key] = Self.palette.indices.min { (uses[$0] ?? 0, $0) < (uses[$1] ?? 0, $1) }
        }
    }

    func save(defaults: UserDefaults = .standard) {
        defaults.set(indexes, forKey: Self.defaultsKey)
    }

    func color(for id: UUID) -> Color {
        let index = indexes[id.uuidString] ?? 0
        return Color(nsColor: Self.palette.indices.contains(index) ? Self.palette[index] : CardTint.neutral)
    }
}
