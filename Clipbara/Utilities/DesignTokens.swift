import SwiftUI

enum DesignTokens {
    // MARK: - Content Type Accent Colors

    static func typeTint(for contentType: ContentType, itemColor: String? = nil) -> Color {
        switch contentType {
        case .plainText, .richText, .html:
            return Color(red: 0.247, green: 0.388, blue: 0.886) // #3F63E2
        case .image:
            return Color(red: 0.169, green: 0.231, blue: 0.584) // #2B3B95
        case .url:
            return Color(red: 0.0, green: 0.588, blue: 0.533)   // #009688 teal
        case .fileURL:
            return Color(red: 0.80, green: 0.27, blue: 0.47)   // rose
        case .color:
            if let hex = itemColor {
                return Color(hex: hex) ?? Color.gray
            }
            return Color.gray
        case .unknown:
            return Color(red: 0.247, green: 0.388, blue: 0.886)
        }
    }

    // MARK: - Panel

    enum Panel {
        static let cornerRadius: CGFloat = 20
    }

    // MARK: - Card

    enum Card {
        static let cornerRadius: CGFloat = 14
        static let spacing: CGFloat = 16
        static let padding: CGFloat = 11
        /// Part of the card's height taken by the colored header.
        static let headerRatio: CGFloat = 0.215

        static func backgroundColor(for colorScheme: ColorScheme) -> Color {
            colorScheme == .dark
                ? Color(white: 0.145)
                : Color.white
        }

        static func borderColor(for colorScheme: ColorScheme) -> Color {
            colorScheme == .dark
                ? Color.white.opacity(0.10)
                : Color.black.opacity(0.07)
        }
    }

    // MARK: - Card Header

    enum Header {
        static let titleFont: Font = .system(size: 12, weight: .semibold)
        static let badgeVerticalPadding: CGFloat = 3
        static let badgeHorizontalPadding: CGFloat = 7
        static let badgeCornerRadius: CGFloat = 6
    }

    // MARK: - Card Body

    enum Body {
        static let fontSize: CGFloat = 12
        static let lineSpacing: CGFloat = 3

        static func textColor(for colorScheme: ColorScheme) -> Color {
            colorScheme == .dark
                ? Color(white: 0.88)
                : Color(white: 0.20)
        }
    }

    // MARK: - Card Selection

    enum Selection {
        static let borderColor = Color(red: 0.231, green: 0.510, blue: 0.965)
        static let borderWidth: CGFloat = 3
        static let hoverScale: CGFloat = 1.02
    }

    // MARK: - Navigation Bar

    enum Nav {
        static let height: CGFloat = 48
        static let horizontalPadding: CGFloat = 16
        static let tabHeight: CGFloat = 28
        static let tabCornerRadius: CGFloat = 14
        static let activeFont: Font = .system(size: 13, weight: .medium)
        static let inactiveFont: Font = .system(size: 13, weight: .regular)
        static let dotSize: CGFloat = 10
        static let searchIconSize: CGFloat = 16
        static let searchWidth: CGFloat = 240

        static func activeBackground(for colorScheme: ColorScheme) -> Color {
            colorScheme == .dark
                ? Color.white.opacity(0.10)
                : Color.black.opacity(0.06)
        }

        static func searchBackground(for colorScheme: ColorScheme) -> Color {
            colorScheme == .dark
                ? Color.white.opacity(0.08)
                : Color.black.opacity(0.08)
        }

        static func activeTextColor(for colorScheme: ColorScheme) -> Color {
            colorScheme == .dark
                ? Color(white: 0.95)
                : Color(white: 0.16)
        }

        static func inactiveTextColor(for colorScheme: ColorScheme) -> Color {
            colorScheme == .dark
                ? Color(white: 0.75)
                : Color(white: 0.38)
        }
    }

    // MARK: - Checkerboard

    enum Checkerboard {
        static let cellSize: CGFloat = 8
        static let lightColor = Color.white
        static let darkColor = Color(white: 0.96) // #F5F5F5
    }
}

// MARK: - Color hex init helper

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")

        guard hexSanitized.count == 6,
              let hexNumber = UInt64(hexSanitized, radix: 16) else {
            return nil
        }

        let r = Double((hexNumber & 0xFF0000) >> 16) / 255.0
        let g = Double((hexNumber & 0x00FF00) >> 8) / 255.0
        let b = Double(hexNumber & 0x0000FF) / 255.0

        self.init(red: r, green: g, blue: b)
    }
}
