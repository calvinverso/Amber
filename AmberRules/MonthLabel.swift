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

/// Reads a Month Label: `MMM 'YY` followed directly by one emoji, like `DEC '26🔥`.
/// The month can be in any capitalization.
enum MonthLabel {
    private static let monthNames = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN",
                                     "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

    static func month(fromPlaylistName name: String) -> Month? {
        let characters = Array(name)
        guard characters.count == 8,
              characters[3] == " ", characters[4] == "'" || characters[4] == "’",
              let emoji = characters.last, isEmoji(emoji),
              let monthIndex = monthNames.firstIndex(of: String(characters[0...2]).uppercased()),
              characters[5...6].allSatisfy(\.isASCII) && characters[5...6].allSatisfy(\.isNumber),
              let year = Int(String(characters[5...6]))
        else { return nil }
        return Month(year: 2000 + year, month: monthIndex + 1)
    }

    /// True for a character drawn as an emoji. Digits and `#` also have the Unicode
    /// `isEmoji` property, so plain text needs emoji presentation or the U+FE0F selector.
    private static func isEmoji(_ character: Character) -> Bool {
        character.unicodeScalars.contains { $0.properties.isEmojiPresentation || $0 == "\u{FE0F}" }
    }
}
