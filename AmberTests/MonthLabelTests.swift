import Testing

@Suite("Month Label")
struct MonthLabelTests {
    @Test("A Month Label names its month")
    func monthLabelNamesItsMonth() {
        #expect(MonthLabel.month(fromPlaylistName: "Dec '26🔥") == Month(year: 2026, month: 12))
    }

    @Test("A name must end in exactly one emoji", arguments: [
        "Dec '26",
        "Dec '26  ",
        "Dec '26🔥🔥",
        "Dec '26🔥 road trip",
    ])
    func nameMustEndInExactlyOneEmoji(name: String) {
        #expect(MonthLabel.month(fromPlaylistName: name) == nil)
    }

    @Test("A space and an apostrophe separate the month and year", arguments: [
        "Dec_'26🔥",
        "Dec \"26🔥",
        "Dec  26🔥",
        "Dec'26🔥",
        "Mendo Dec '26🔥",
    ])
    func spaceAndApostropheSeparateMonthAndYear(name: String) {
        #expect(MonthLabel.month(fromPlaylistName: name) == nil)
    }

    @Test("The year is two digits and the month is an English abbreviation", arguments: [
        "Dec '-1🔥",
        "Dec '+5🔥",
        "Dic '26🔥",
    ])
    func yearIsTwoDigitsAndMonthIsEnglish(name: String) {
        #expect(MonthLabel.month(fromPlaylistName: name) == nil)
    }

    @Test("The month can be in any capitalization", arguments: [
        "DEC '26🔥",
        "dec '26🔥",
        "DeC '26🔥",
    ])
    func monthInAnyCapitalization(name: String) {
        #expect(MonthLabel.month(fromPlaylistName: name) == Month(year: 2026, month: 12))
    }

    @Test("Any of the three apostrophes works, with any single emoji", arguments: [
        ("Nov ’26❤️", Month(year: 2026, month: 11)),
        ("Jan '27❤️‍🔥", Month(year: 2027, month: 1)),
        ("Feb ’27🫶🏽", Month(year: 2027, month: 2)),
    ])
    func eitherApostropheWithAnyEmoji(name: String, month: Month) {
        #expect(MonthLabel.month(fromPlaylistName: name) == month)
    }

    /// Names as they're really typed on an iPhone: Smart Punctuation turns ' into ‘ after a space,
    /// and spaces slip in around the quote and the emoji.
    @Test("Extra spaces and the left quote the iPhone types still work", arguments: [
        ("NOV ‘26🍁", Month(year: 2026, month: 11)),
        ("OCT ‘26 👻", Month(year: 2026, month: 10)),
        ("SEP ‘26 🛩️", Month(year: 2026, month: 9)),
        ("MAY  '26🌼", Month(year: 2026, month: 5)),
        ("AUG  ‘26🥀", Month(year: 2026, month: 8)),
    ])
    func realTypedNames(name: String, month: Month) {
        #expect(MonthLabel.month(fromPlaylistName: name) == month)
    }

    @Test("A written Month Label looks like DEC '26🔥")
    func writtenLabel() {
        #expect(MonthLabel.label(for: Month(year: 2026, month: 12)) == "DEC '26🔥")
        #expect(MonthLabel.label(for: Month(year: 2027, month: 1), emoji: "❤️") == "JAN '27❤️")
    }

    @Test("Every written Month Label reads back as its month", arguments: 1...12)
    func writtenLabelReadsBack(month: Int) {
        let month = Month(year: 2027, month: month)
        #expect(MonthLabel.month(fromPlaylistName: MonthLabel.label(for: month)) == month)
    }
}
