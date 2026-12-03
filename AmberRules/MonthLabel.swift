/// A calendar month, like December 2026.
struct Month: Hashable, Sendable {
    let year: Int
    let month: Int

    init(year: Int, month: Int) {
        self.year = year
        self.month = month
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
