import Foundation

@MainActor
struct RelativeTimeFormatter {
    private static let formatter: Foundation.RelativeDateTimeFormatter = {
        let f = Foundation.RelativeDateTimeFormatter()
        f.unitsStyle = .full
        f.dateTimeStyle = .named
        return f
    }()

    static func string(for date: Date) -> String {
        // A clip copied this second read "in 0 sec."
        let age = min(date.timeIntervalSinceNow, 0)
        return formatter.localizedString(fromTimeInterval: age > -60 ? 0 : age)
    }
}
