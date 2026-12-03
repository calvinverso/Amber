import Testing

@Suite("Month Label")
struct MonthLabelTests {
    @Test("A Month Label names its month")
    func monthLabelNamesItsMonth() {
        #expect(MonthLabel.month(fromPlaylistName: "Dec '26🔥") == Month(year: 2026, month: 12))
    }

    @Test("A name must end in exactly one emoji", arguments: [
        "Dec '26",
        "Dec '26 🔥",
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

    @Test("Either apostrophe works, with any single emoji", arguments: [
        ("Nov ’26❤️", Month(year: 2026, month: 11)),
        ("Jan '27❤️‍🔥", Month(year: 2027, month: 1)),
        ("Feb ’27🫶🏽", Month(year: 2027, month: 2)),
    ])
    func eitherApostropheWithAnyEmoji(name: String, month: Month) {
        #expect(MonthLabel.month(fromPlaylistName: name) == month)
    }
}
