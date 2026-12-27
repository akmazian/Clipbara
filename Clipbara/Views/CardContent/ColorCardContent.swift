import SwiftUI
import AppKit

/// The color fills the card, with its hex value in the middle.
struct ColorCardContent: View {
    let item: ClipboardItem

    private var hexString: String {
        item.textContent ?? "#000000"
    }

    private var color: NSColor {
        NSColor.fromHex(hexString) ?? .black
    }

    var body: some View {
        Color(nsColor: color)
            .overlay {
                Text(hexString)
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundStyle(CardTint.luminance(color) > 0.4 ? Color.black.opacity(0.65) : Color.white.opacity(0.9))
            }
    }
}
