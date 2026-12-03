import Foundation
import Testing

@Suite("Month Tally")
struct MonthTallyTests {
    /// Tests run on Mexico City time, so "today" never depends on the Mac running them.
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Mexico_City")!
        return calendar
    }()

    let december = Month(year: 2026, month: 12)

    func date(_ day: Int, hour: Int = 12, month: Int = 12, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    /// One song a day from day 1 through `last`, all added by `person`.
    func songs(by person: String, days last: Int) -> [Song] {
        (1...last).map { Song(addedBy: person, addedAt: date($0)) }
    }

    @Test("Missing is the days so far minus each Person's songs")
    func missingIsDaysSoFarMinusSongs() {
        let tally = MonthTally(
            songs: songs(by: "ana", days: 7) + songs(by: "beto", days: 10),
            month: december, people: ["ana", "beto"], now: date(10), calendar: calendar
        )

        #expect(tally.expectedDays == 10)
        #expect(tally.people.map(\.songs) == [7, 10])
        #expect(tally.people.map(\.missing) == [3, 0])
    }

    @Test("A past month expects every one of its days")
    func pastMonthExpectsEveryDay() {
        let tally = MonthTally(
            songs: songs(by: "ana", days: 31) + songs(by: "beto", days: 29),
            month: december, people: ["ana", "beto"], now: date(5, month: 1, year: 2027), calendar: calendar
        )

        #expect(tally.expectedDays == 31)
        #expect(tally.people.map(\.songs) == [31, 29])
        #expect(tally.people.map(\.missing) == [0, 2])
    }

    @Test("Completion caps each Person at Expected Days and ignores everyone else")
    func completionCapsEachPerson() {
        let tally = MonthTally(
            songs: songs(by: "ana", days: 7) + songs(by: "beto", days: 12) + songs(by: "friend", days: 3),
            month: december, people: ["ana", "beto"], now: date(10), calendar: calendar
        )

        #expect(tally.completion == 0.85)
        #expect(tally.people.map(\.missing) == [3, 0])
    }

    @Test("A complete month is 100%")
    func completeMonthIsFull() {
        let tally = MonthTally(
            songs: songs(by: "ana", days: 31) + songs(by: "beto", days: 31),
            month: december, people: ["ana", "beto"], now: date(5, month: 1, year: 2027), calendar: calendar
        )

        #expect(tally.completion == 1)
    }

    @Test("Today's Song is the latest one added today, and the rest today are Catch-ups")
    func todaysSongAndCatchUps() {
        let latest = Song(addedBy: "ana", addedAt: date(10, hour: 18))
        let lastNight = Song(addedBy: "beto", addedAt: date(9, hour: 23).addingTimeInterval(59 * 60))
        let tally = MonthTally(
            songs: songs(by: "ana", days: 7) + [
                Song(addedBy: "ana", addedAt: date(10, hour: 9)),
                latest,
                Song(addedBy: "ana", addedAt: date(10, hour: 13)),
            ] + songs(by: "beto", days: 9) + [lastNight],
            month: december, people: ["ana", "beto"], now: date(10, hour: 20), calendar: calendar
        )

        #expect(tally.people.map(\.todaysSong) == [latest, nil])
        #expect(tally.people.map(\.catchUps) == [2, 0])
    }
}
