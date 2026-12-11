import Foundation

/// A Month Playlist together with its tally.
struct MonthSummary: Hashable, Sendable, Identifiable {
    let monthPlaylist: MonthPlaylist
    let tally: MonthTally

    var id: String { monthPlaylist.playlist.id }
}

/// Everything Home shows, worked out from one `SpotifyFetch`.
struct Overview: Hashable, Sendable {
    /// Me first, then the other Person.
    let people: [Person]
    /// Every Month Playlist, newest first, each tallied with its own Songs.
    let months: [MonthSummary]
    /// The month it is, whether or not its Month Playlist exists yet.
    let thisMonth: Month
    /// This month's Month Playlist, or `nil` while it doesn't exist yet.
    let currentMonth: MonthSummary?
    /// The Streak and Days Since, from the Songs in every Month Playlist.
    let activity: Activity
    /// See `SpotifyFetch.refused`.
    let refused: [Playlist]

    /// Every Month Playlist except this month's, newest first.
    var pastMonths: [MonthSummary] {
        months.filter { $0.id != currentMonth?.id }
    }

    /// Past Month Playlists in which both People added a Song for every day. This month's
    /// doesn't count until it's over.
    var completeMonths: Int {
        pastMonths.filter { $0.tally.completion >= 1 }.count
    }

    /// Every Song the People added to Month Playlists, Extra Songs included.
    var songsTogether: Int {
        months.flatMap(\.tally.people).map(\.songCount).reduce(0, +)
    }

    /// `otherPersonName` is the name typed for the other Person on this phone.
    init(_ fetch: SpotifyFetch, otherPersonName: String, calendar: Calendar) {
        let now = fetch.fetchedAt
        let monthPlaylists = MonthPlaylist.all(in: fetch.playlists, now: now, calendar: calendar)
        let monthSongs = monthPlaylists.flatMap(fetch.songs(in:))
        let otherPerson = Person(spotifyID: Self.otherPersonID(in: monthSongs, me: fetch.me), name: otherPersonName)
        let people = [fetch.me, otherPerson]

        self.people = people
        months = monthPlaylists.map { monthPlaylist in
            MonthSummary(monthPlaylist: monthPlaylist,
                         tally: MonthTally(songs: fetch.songs(in: monthPlaylist), month: monthPlaylist.month,
                                           people: people, now: now, calendar: calendar))
        }
        let thisMonth = Month(containing: now, calendar: calendar)
        self.thisMonth = thisMonth
        currentMonth = months.first { $0.monthPlaylist.month == thisMonth }
        activity = Activity(songs: monthSongs, people: people, now: now, calendar: calendar)
        refused = fetch.refused
    }

    /// The other Person is whoever else added the most Songs to the Month Playlists, so someone
    /// who drops in a Song or two never takes their place. On a tie, whoever added first.
    private static func otherPersonID(in songs: [Song], me: Person) -> String? {
        let byPerson = Dictionary(grouping: songs.filter { !me.added($0) }, by: \.addedBy)
        return byPerson
            .map { (id: $0.key, count: $0.value.count, first: $0.value.map(\.addedAt).min() ?? .distantFuture) }
            // `min` keeps whoever ranks first. The counts are compared the other way round
            // ($1 before $0), so more Songs ranks first; then the earliest first Song, then the
            // ID, so the same Songs always give the same other Person.
            .min { ($1.count, $0.first, $0.id) < ($0.count, $1.first, $1.id) }?
            .id
    }
}
