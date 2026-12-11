import Foundation
import Testing

@Suite("Overview")
struct OverviewTests {
    let calendar = TestCalendar.amsterdam
    let ana = Person(spotifyID: "ana", name: "Ana")
    let now = TestCalendar.amsterdam.date(2026, 12, 10)

    let december = Playlist(id: "dec", name: "DEC '26🔥")
    let november = Playlist(id: "nov", name: "NOV '26❤️")
    let mixtape = Playlist(id: "mix", name: "Road trip")

    /// One song a day on `days` of `month` 2026, added by `person`.
    func songs(by person: String, on days: ClosedRange<Int>, month: Int) -> [Song] {
        days.map { Song(addedBy: person, addedAt: calendar.date(2026, month, $0)) }
    }

    /// The Overview for Ana, with the other Person typed in as Beto.
    func overview(_ playlists: [Playlist], songs: [String: [Song]], refused: [Playlist] = [],
                  at moment: Date? = nil) -> Overview {
        Overview(SpotifyFetch(me: ana, playlists: playlists, songs: songs, refused: refused, fetchedAt: moment ?? now),
                 otherPersonName: "Beto", calendar: calendar)
    }

    @Test("Every Month Playlist is tallied with its own Songs, newest first")
    func monthsAreTalliedNewestFirst() {
        let overview = overview(
            [november, mixtape, december],
            songs: [
                "nov": songs(by: "ana", on: 1...30, month: 11) + songs(by: "beto", on: 1...28, month: 11),
                "dec": songs(by: "ana", on: 1...10, month: 12),
            ]
        )

        #expect(overview.months.map(\.monthPlaylist.playlist) == [december, november])
        #expect(overview.months.map { $0.tally.people.map(\.missing) } == [[0, 10], [0, 2]])
    }

    @Test("This month's playlist is the current month")
    func currentMonthIsThisMonthsPlaylist() {
        let overview = overview([november, december], songs: [:])

        #expect(overview.currentMonth?.monthPlaylist.playlist == december)
        #expect(overview.thisMonth == Month(year: 2026, month: 12))
    }

    @Test("No current month when this month has no playlist yet, but it's still this month")
    func noCurrentMonthWithoutItsPlaylist() {
        let overview = overview([november], songs: [:])

        #expect(overview.currentMonth == nil)
        #expect(overview.thisMonth == Month(year: 2026, month: 12))
        #expect(overview.months.map(\.monthPlaylist.playlist) == [november])
    }

    @Test("A Month Playlist with no Songs loaded counts as empty")
    func missingSongsCountAsEmpty() {
        let overview = overview([december], songs: [:])

        #expect(overview.currentMonth?.tally.people.map(\.songCount) == [0, 0])
    }

    @Test("A Complete Month is one that's over in which both People added every day")
    func completeMonthsCountOnlyFinishedFullMonths() {
        let october = Playlist(id: "oct", name: "OCT '26🍂")
        let overview = overview(
            [october, november, december],
            songs: [
                "oct": songs(by: "ana", on: 1...31, month: 10) + songs(by: "beto", on: 1...31, month: 10),
                "nov": songs(by: "ana", on: 1...30, month: 11) + songs(by: "beto", on: 1...28, month: 11),
                // Up to date, but December isn't over, so it doesn't count yet.
                "dec": songs(by: "ana", on: 1...10, month: 12) + songs(by: "beto", on: 1...10, month: 12),
            ]
        )

        #expect(overview.completeMonths == 1)
        #expect(overview.pastMonths.map(\.monthPlaylist.playlist) == [november, october])
    }

    @Test("Songs Together counts every Song both People added to Month Playlists")
    func songsTogetherCountsOnlyThePeoplesSongsInMonthPlaylists() {
        let overview = overview(
            [november, december, mixtape],
            songs: [
                "nov": songs(by: "ana", on: 1...30, month: 11) + songs(by: "beto", on: 1...28, month: 11),
                "dec": songs(by: "ana", on: 1...10, month: 12) + songs(by: "carla", on: 1...2, month: 12),
                "mix": songs(by: "beto", on: 1...5, month: 12),
            ]
        )

        #expect(overview.songsTogether == 68)
    }

    @Test("The Streak counts only Songs in Month Playlists")
    func streakIgnoresOtherPlaylists() {
        let overview = overview(
            [december, mixtape],
            songs: [
                "dec": songs(by: "ana", on: 8...10, month: 12) + songs(by: "beto", on: 9...10, month: 12),
                "mix": songs(by: "beto", on: 8...8, month: 12),
            ]
        )

        #expect(overview.activity.streak == 2)
    }

    @Test("The People are me first, then the other Person by their typed name")
    func peopleAreMeThenTheOtherPerson() {
        let overview = overview([december], songs: ["dec": songs(by: "beto", on: 1...3, month: 12)])

        #expect(overview.people == [ana, Person(spotifyID: "beto", name: "Beto")])
        #expect(overview.currentMonth?.tally.people.map(\.person.name) == ["Ana", "Beto"])
    }

    @Test("Someone who drops in a Song doesn't become the other Person, even if they added first")
    func otherPersonAddedTheMostSongs() {
        let overview = overview(
            [november, december],
            songs: [
                "nov": songs(by: "carla", on: 1...1, month: 11) + songs(by: "beto", on: 2...30, month: 11),
                "dec": songs(by: "carla", on: 1...2, month: 12) + songs(by: "beto", on: 1...10, month: 12),
            ]
        )

        #expect(overview.people.last?.spotifyID == "beto")
        #expect(overview.currentMonth?.tally.people.map(\.songCount) == [0, 10])
    }

    @Test("When two others added as many Songs, the other Person is whoever added first")
    func otherPersonTieGoesToTheFirst() {
        let overview = overview(
            [december],
            songs: ["dec": songs(by: "carla", on: 2...4, month: 12) + songs(by: "beto", on: 1...3, month: 12)]
        )

        #expect(overview.people.last?.spotifyID == "beto")
    }

    @Test("Before the other Person adds a Song, they show by their typed name with nothing counted")
    func otherPersonWithoutSongs() {
        let overview = overview([december], songs: ["dec": songs(by: "ana", on: 1...10, month: 12)])

        #expect(overview.people.last == Person(spotifyID: nil, name: "Beto"))
        #expect(overview.currentMonth?.tally.people.map(\.songCount) == [10, 0])
        #expect(overview.activity.streak == 0)
    }

    @Test("Just after midnight on the 1st, last month is past and expects all its days")
    func monthRollover() {
        let overview = overview(
            [november, december],
            songs: ["dec": songs(by: "ana", on: 1...31, month: 12) + songs(by: "beto", on: 1...31, month: 12)],
            at: calendar.date(2027, 1, 1, hour: 0, minute: 1)
        )

        #expect(overview.thisMonth == Month(year: 2027, month: 1))
        #expect(overview.currentMonth == nil)
        #expect(overview.pastMonths.first?.tally.expectedDays == 31)
        #expect(overview.completeMonths == 1)
    }

    @Test("The Month Playlists Spotify refused come along")
    func refusedComeAlong() {
        let overview = overview([december], songs: [:], refused: [december])

        #expect(overview.refused == [december])
    }
}

@Suite("Spotify Fetch")
struct SpotifyFetchTests {
    let calendar = TestCalendar.amsterdam
    let now = TestCalendar.amsterdam.date(2026, 12, 10)

    @Test("Only the Month Playlists' Songs are fetched, not next month's or other playlists'")
    func fetchesOnlyMonthPlaylists() async throws {
        let spotify = FakeSpotify(sample: SampleData(now: now, calendar: calendar), isSignedIn: true)
        let nextMonth = Playlist(id: "jan", name: "JAN '27🎆")
        spotify.extraPlaylists = [nextMonth]

        let fetch = try await SpotifyFetch.load(from: spotify, now: now, calendar: calendar)

        #expect(Set(spotify.songRequests) == ["sample-0", "sample-1", "sample-2", "sample-3"])
        #expect(fetch.me == Person(spotifyID: "sample-me", name: "Calvin", imageURL: URL(string: "https://i.scdn.co/me")))
        #expect(fetch.fetchedAt == now)
    }

    @Test("A refused Month Playlist is kept aside, counts as empty, and the others still load")
    func refusedPlaylist() async throws {
        let spotify = FakeSpotify(sample: SampleData(now: now, calendar: calendar), isSignedIn: true)
        spotify.forbiddenPlaylists = ["sample-1"]
        let refused = try #require(spotify.sample.playlists.first { $0.id == "sample-1" })

        let fetch = try await SpotifyFetch.load(from: spotify, now: now, calendar: calendar)

        #expect(fetch.refused == [refused])
        #expect(fetch.songs["sample-1"] == nil)
        #expect(fetch.songs["sample-0"]?.isEmpty == false)
    }
}
