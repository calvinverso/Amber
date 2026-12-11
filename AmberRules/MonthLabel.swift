import Foundation

/// A calendar month, like December 2026. Earlier months sort first.
struct Month: Hashable, Sendable, Comparable {
    let year: Int
    let month: Int

    static func < (lhs: Month, rhs: Month) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }
}

// In an extension, so Swift still generates `Month(year:month:)` for us.
extension Month {
    /// The month that `date` falls in, in `calendar`'s time zone.
    init(containing date: Date, calendar: Calendar) {
        self.init(year: calendar.component(.year, from: date), month: calendar.component(.month, from: date))
    }
}

/// Reads and writes a Month Label: `MMM 'YY` and one emoji, like `DEC '26🔥`. Reading takes the
/// month in any capitalization, and is forgiving where names are really typed on an iPhone: one
/// or more spaces before the quote, any of `'`, `’` or `‘` (Smart Punctuation types `‘` after a
/// space), and spaces before the emoji.
enum MonthLabel {
    private static let monthNames = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN",
                                     "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
    private static let quotes: Set<Character> = ["'", "’", "‘"]

    /// The Month Label for `month`, like `DEC '26🔥`.
    static func label(for month: Month, emoji: Character = "🔥") -> String {
        let monthName = monthNames.indices.contains(month.month - 1) ? monthNames[month.month - 1] : ""
        let year = String(format: "%02d", month.year % 100)
        return "\(monthName) '\(year)\(emoji)"
    }

    static func month(fromPlaylistName name: String) -> Month? {
        var rest = Substring(name)
        let monthName = rest.prefix(3)
        rest = rest.dropFirst(3)
        // One or more spaces, then the quote.
        let spaces = rest.prefix { $0 == " " }
        rest = rest.dropFirst(spaces.count)
        guard !spaces.isEmpty, let quote = rest.first, quotes.contains(quote) else { return nil }
        rest = rest.dropFirst()
        let digits = rest.prefix(2)
        // Any spaces, then exactly one emoji to end it.
        rest = rest.dropFirst(2).drop { $0 == " " }
        guard let monthIndex = monthNames.firstIndex(of: monthName.uppercased()),
              digits.count == 2, digits.allSatisfy(\.isASCII) && digits.allSatisfy(\.isNumber),
              let year = Int(digits),
              rest.count == 1, let emoji = rest.first, isEmoji(emoji)
        else { return nil }
        return Month(year: 2000 + year, month: monthIndex + 1)
    }

    /// True for a character drawn as an emoji. Digits and `#` also have the Unicode
    /// `isEmoji` property, so plain text needs emoji presentation or the U+FE0F selector.
    private static func isEmoji(_ character: Character) -> Bool {
        character.unicodeScalars.contains { $0.properties.isEmojiPresentation || $0 == "\u{FE0F}" }
    }
}
