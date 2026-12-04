import Foundation
import Testing

@Suite("Overview")
struct OverviewTests {
    let calendar = TestCalendar.amsterdam
    let people = ["ana", "beto"]
    let now = TestCalendar.amsterdam.date(2026, 12, 10)

    let december = Playlist(id: "dec", name: "DEC '26🔥")
    let november = Playlist(id: "nov", name: "NOV '26❤️")
    let mixtape = Playlist(id: "mix", name: "Road trip")

    /// One song a day on `days` of `month` 2026, added by `person`.
    func songs(by person: String, on days: ClosedRange<Int>, month: Int) -> [Song] {
        days.map { Song(addedBy: person, addedAt: calendar.date(2026, month, $0)) }
    }

    @Test("Every Month Playlist is tallied with its own Songs, newest first")
    func monthsAreTalliedNewestFirst() {
        let overview = Overview(
            playlists: [november, mixtape, december],
            songs: [
                "nov": songs(by: "ana", on: 1...30, month: 11) + songs(by: "beto", on: 1...28, month: 11),
                "dec": songs(by: "ana", on: 1...10, month: 12),
            ],
            people: people, now: now, calendar: calendar
        )

        #expect(overview.months.map(\.monthPlaylist.playlist) == [december, november])
        #expect(overview.months.map { $0.tally.people.map(\.missing) } == [[0, 10], [0, 2]])
    }

    @Test("This month's playlist is the current month")
    func currentMonthIsThisMonthsPlaylist() {
        let overview = Overview(playlists: [november, december], songs: [:], people: people, now: now, calendar: calendar)

        #expect(overview.currentMonth?.monthPlaylist.playlist == december)
    }

    @Test("No current month when this month has no playlist yet")
    func noCurrentMonthWithoutItsPlaylist() {
        let overview = Overview(playlists: [november], songs: [:], people: people, now: now, calendar: calendar)

        #expect(overview.currentMonth == nil)
        #expect(overview.months.map(\.monthPlaylist.playlist) == [november])
    }

    @Test("A Month Playlist with no Songs loaded counts as empty")
    func missingSongsCountAsEmpty() {
        let overview = Overview(playlists: [december], songs: [:], people: people, now: now, calendar: calendar)

        #expect(overview.currentMonth?.tally.people.map(\.songCount) == [0, 0])
    }

    @Test("A Complete Month is one that's over in which both People added every day")
    func completeMonthsCountOnlyFinishedFullMonths() {
        let october = Playlist(id: "oct", name: "OCT '26🍂")
        let overview = Overview(
            playlists: [october, november, december],
            songs: [
                "oct": songs(by: "ana", on: 1...31, month: 10) + songs(by: "beto", on: 1...31, month: 10),
                "nov": songs(by: "ana", on: 1...30, month: 11) + songs(by: "beto", on: 1...28, month: 11),
                // Up to date, but December isn't over, so it doesn't count yet.
                "dec": songs(by: "ana", on: 1...10, month: 12) + songs(by: "beto", on: 1...10, month: 12),
            ],
            people: people, now: now, calendar: calendar
        )

        #expect(overview.completeMonths == 1)
        #expect(overview.pastMonths.map(\.monthPlaylist.playlist) == [november, october])
    }

    @Test("Songs Together counts every Song both People added to Month Playlists")
    func songsTogetherCountsOnlyThePeoplesSongsInMonthPlaylists() {
        let overview = Overview(
            playlists: [november, december, mixtape],
            songs: [
                "nov": songs(by: "ana", on: 1...30, month: 11) + songs(by: "beto", on: 1...28, month: 11),
                "dec": songs(by: "ana", on: 1...10, month: 12) + songs(by: "carla", on: 1...2, month: 12),
                "mix": songs(by: "beto", on: 1...5, month: 12),
            ],
            people: people, now: now, calendar: calendar
        )

        #expect(overview.songsTogether == 68)
    }

    @Test("The Streak counts only Songs in Month Playlists")
    func streakIgnoresOtherPlaylists() {
        let overview = Overview(
            playlists: [december, mixtape],
            songs: [
                "dec": songs(by: "ana", on: 8...10, month: 12) + songs(by: "beto", on: 9...10, month: 12),
                "mix": songs(by: "beto", on: 8...8, month: 12),
            ],
            people: people, now: now, calendar: calendar
        )

        #expect(overview.activity.streak == 2)
    }
}
