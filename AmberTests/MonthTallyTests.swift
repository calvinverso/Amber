import Foundation
import Testing

@Suite("Month Tally")
struct MonthTallyTests {
    let calendar = TestCalendar.amsterdam

    let december = Month(year: 2026, month: 12)
    let ana = Person(spotifyID: "ana", name: "Ana")
    let beto = Person(spotifyID: "beto", name: "Beto")

    /// A day in December 2026 unless `month` or `year` say otherwise.
    func date(_ day: Int, hour: Int = 12, minute: Int = 0, month: Int = 12, year: Int = 2026) -> Date {
        calendar.date(year, month, day, hour: hour, minute: minute)
    }

    /// One song a day from day 1 through `last`, all added by `person`.
    func songs(by person: String, days last: Int) -> [Song] {
        (1...last).map { Song(addedBy: person, addedAt: date($0)) }
    }

    @Test("Missing is the days so far minus each Person's songs")
    func missingIsDaysSoFarMinusSongs() {
        let tally = MonthTally(
            songs: songs(by: "ana", days: 7) + songs(by: "beto", days: 10),
            month: december, people: [ana, beto], now: date(10), calendar: calendar
        )

        #expect(tally.expectedDays == 10)
        #expect(tally.people.map(\.songCount) == [7, 10])
        #expect(tally.people.map(\.missing) == [3, 0])
    }

    @Test("A past month expects every one of its days")
    func pastMonthExpectsEveryDay() {
        let tally = MonthTally(
            songs: songs(by: "ana", days: 31) + songs(by: "beto", days: 29),
            month: december, people: [ana, beto], now: date(5, month: 1, year: 2027), calendar: calendar
        )

        #expect(tally.expectedDays == 31)
        #expect(tally.people.map(\.songCount) == [31, 29])
        #expect(tally.people.map(\.missing) == [0, 2])
    }

    @Test("Completion caps each Person at Expected Days and ignores everyone else")
    func completionCapsEachPerson() {
        let tally = MonthTally(
            songs: songs(by: "ana", days: 7) + songs(by: "beto", days: 12) + songs(by: "friend", days: 3),
            month: december, people: [ana, beto], now: date(10), calendar: calendar
        )

        #expect(tally.completion == 0.85)
        #expect(tally.people.map(\.missing) == [3, 0])
    }

    @Test("A complete month is 100%")
    func completeMonthIsFull() {
        let tally = MonthTally(
            songs: songs(by: "ana", days: 31) + songs(by: "beto", days: 31),
            month: december, people: [ana, beto], now: date(5, month: 1, year: 2027), calendar: calendar
        )

        #expect(tally.completion == 1)
    }

    @Test("Today's Song is the latest one added today, and the rest today are Extra Songs")
    func todaysSongAndExtraSongs() {
        let latest = Song(addedBy: "ana", addedAt: date(10, hour: 18))
        let lastNight = Song(addedBy: "beto", addedAt: date(9, hour: 23).addingTimeInterval(59 * 60))
        let tally = MonthTally(
            songs: songs(by: "ana", days: 7) + [
                Song(addedBy: "ana", addedAt: date(10, hour: 9)),
                latest,
                Song(addedBy: "ana", addedAt: date(10, hour: 13)),
            ] + songs(by: "beto", days: 9) + [lastNight],
            month: december, people: [ana, beto], now: date(10, hour: 20), calendar: calendar
        )

        #expect(tally.people.map(\.todaysSong) == [latest, nil])
        #expect(tally.people.map(\.extraSongs) == [2, 0])
    }

    @Test("On the first of the month, one song is expected")
    func firstOfTheMonth() {
        let tally = MonthTally(
            songs: songs(by: "ana", days: 1),
            month: december, people: [ana, beto], now: date(1, hour: 8), calendar: calendar
        )

        #expect(tally.expectedDays == 1)
        #expect(tally.people.map(\.missing) == [0, 1])
    }

    @Test("A month with no songs has everyone Missing")
    func monthWithNoSongs() {
        let tally = MonthTally(songs: [], month: december, people: [ana, beto], now: date(3), calendar: calendar)

        #expect(tally.people.map(\.missing) == [3, 3])
        #expect(tally.completion == 0)
    }

    @Test("The last minute of a month and the first minute of the next both expect every day", arguments: [
        (31, 23, 59, 12, 2026),
        (1, 0, 1, 1, 2027),
    ])
    func lastDayOfTheMonth(day: Int, hour: Int, minute: Int, month: Int, year: Int) {
        let tally = MonthTally(
            songs: songs(by: "ana", days: 31),
            month: december, people: [ana, beto],
            now: date(day, hour: hour, minute: minute, month: month, year: year), calendar: calendar
        )

        #expect(tally.expectedDays == 31)
        #expect(tally.people.map(\.missing) == [0, 31])
    }

    @Test("Completion is zero, not NaN, when there's no one to count")
    func completionWithNoPeople() {
        let tally = MonthTally(songs: [], month: december, people: [], now: date(3), calendar: calendar)

        #expect(tally.completion == 0)
    }
}
