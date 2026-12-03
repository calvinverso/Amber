import Foundation
import Testing

@Suite("Activity")
struct ActivityTests {
    /// Tests run on Mexico City time, so "today" never depends on the Mac running them.
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Mexico_City")!
        return calendar
    }()

    func date(_ day: Int, hour: Int = 12, month: Int = 12, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    /// One song a day, on each of `days` in December, added by `person`.
    func songs(by person: String, on days: some Sequence<Int>, month: Int = 12) -> [Song] {
        days.map { Song(addedBy: person, addedAt: date($0, month: month)) }
    }

    @Test("Today doesn't break the Streak before it's over")
    func todayDoesntBreakStreakYet() {
        let activity = Activity(
            songs: songs(by: "ana", on: 1...9) + songs(by: "beto", on: 1...9),
            people: ["ana", "beto"], now: date(10, hour: 9), calendar: calendar
        )

        #expect(activity.streak == 9)
    }

    @Test("Today counts once both People have added")
    func todayCountsOnceBothAdded() {
        let activity = Activity(
            songs: songs(by: "ana", on: 1...10) + songs(by: "beto", on: 1...10),
            people: ["ana", "beto"], now: date(10, hour: 20), calendar: calendar
        )

        #expect(activity.streak == 10)
    }

    @Test("A day only one Person added breaks the Streak")
    func oneMissedDayBreaksStreak() {
        let activity = Activity(
            songs: songs(by: "ana", on: 1...9) + songs(by: "beto", on: [1, 2, 3, 4, 5, 7, 8, 9]),
            people: ["ana", "beto"], now: date(10, hour: 9), calendar: calendar
        )

        #expect(activity.streak == 3)
    }

    @Test("The Streak carries across Month Playlists")
    func streakCarriesAcrossMonths() {
        let november = songs(by: "ana", on: 25...30, month: 11) + songs(by: "beto", on: 25...30, month: 11)
        let activity = Activity(
            songs: november + songs(by: "ana", on: 1...3) + songs(by: "beto", on: 1...3),
            people: ["ana", "beto"], now: date(4, hour: 9), calendar: calendar
        )

        #expect(activity.streak == 9)
    }

    @Test("Days Since counts calendar days back to each Person's latest Song")
    func daysSinceLatestSong() {
        let activity = Activity(
            songs: [
                Song(addedBy: "ana", addedAt: date(10, hour: 8)),
                Song(addedBy: "beto", addedAt: date(6, hour: 23)),
                Song(addedBy: "beto", addedAt: date(28, month: 11)),
            ],
            people: ["ana", "beto"], now: date(10, hour: 9), calendar: calendar
        )

        #expect(activity.people.map(\.daysSince) == [0, 4])
    }

    @Test("A Person who never added a Song has no Days Since")
    func neverAddedHasNoDaysSince() {
        let activity = Activity(
            songs: songs(by: "ana", on: 1...3),
            people: ["ana", "beto"], now: date(4, hour: 9), calendar: calendar
        )

        #expect(activity.people.map(\.daysSince) == [1, nil])
        #expect(activity.streak == 0)
    }
}
