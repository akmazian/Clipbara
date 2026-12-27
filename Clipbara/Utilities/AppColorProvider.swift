import AppKit
import SwiftUI

/// Card header color of the app a clip came from, read from its icon.
@MainActor
struct AppColorProvider {
    private static var cache: [String: Color] = [:]

    static func headerColor(for bundleId: String?) -> Color {
        guard let bundleId else { return Color(nsColor: CardTint.neutral) }
        if let cached = cache[bundleId] { return cached }
        let color = Color(nsColor: CardTint.header(fromRGBA: pixels(of: AppIconProvider.icon(for: bundleId, size: 32))))
        cache[bundleId] = color
        return color
    }

    private static func pixels(of image: NSImage) -> [UInt8] {
        let size = 32
        var data = [UInt8](repeating: 0, count: size * size * 4)
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: &data, width: size, height: size, bitsPerComponent: 8,
                                      bytesPerRow: size * 4, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return [] }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: size, height: size))
        return data
    }
}
