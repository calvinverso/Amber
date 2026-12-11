import Foundation

/// A Month Playlist together with its tally.
struct MonthSummary: Hashable, Sendable, Identifiable {
    let monthPlaylist: MonthPlaylist
    let tally: MonthTally

    var id: String { monthPlaylist.playlist.id }
}

/// Everything Home needs from Spotify, read at one moment. Worked out into an Overview, which
/// can be worked out again from it, like when the other Person is renamed, without fetching.
struct SpotifyFetch: Hashable, Sendable {
    let me: Person
    let playlists: [Playlist]
    /// Songs by playlist ID, only the Month Playlists'.
    let songs: [String: [Song]]
    /// The names of the Month Playlists Spotify refused; they count as empty.
    let refused: [String]
    /// The moment it was read, and what "now" means for the Overview worked out from it.
    let fetchedAt: Date

    init(me: Person, playlists: [Playlist], songs: [String: [Song]], refused: [String] = [], fetchedAt: Date) {
        self.me = me
        self.playlists = playlists
        self.songs = songs
        self.refused = refused
        self.fetchedAt = fetchedAt
    }

    /// Reads my profile, my playlists and the Month Playlists' Songs as of `now`. A Month
    /// Playlist Spotify refuses doesn't stop the rest; anything else does, and throws.
    static func load(from spotify: any Spotify, now: Date, calendar: Calendar) async throws -> SpotifyFetch {
        let profile = try await spotify.me()
        let playlists = try await spotify.playlists()
        var songs: [String: [Song]] = [:]
        var refused: [String] = []
        for monthPlaylist in MonthPlaylist.all(in: playlists, now: now, calendar: calendar) {
            let id = monthPlaylist.playlist.id
            do {
                songs[id] = try await spotify.songs(inPlaylist: id)
            } catch SpotifyError.playlistRefused {
                refused.append(monthPlaylist.playlist.name)
            }
        }
        return SpotifyFetch(me: Person(id: profile.id, name: profile.name, imageURL: profile.imageURL),
                            playlists: playlists, songs: songs, refused: refused, fetchedAt: now)
    }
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
    /// The names of the Month Playlists Spotify refused; they count as empty.
    let refused: [String]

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
        let monthSongs = monthPlaylists.flatMap { fetch.songs[$0.playlist.id] ?? [] }
        // Empty until the other Person has added a Song.
        let otherPerson = Person(id: Self.otherPersonID(in: monthSongs, me: fetch.me) ?? "", name: otherPersonName)
        let people = [fetch.me, otherPerson]
        let peopleIDs = people.map(\.id)

        self.people = people
        months = monthPlaylists.map { monthPlaylist in
            MonthSummary(monthPlaylist: monthPlaylist,
                         tally: MonthTally(songs: fetch.songs[monthPlaylist.playlist.id] ?? [], month: monthPlaylist.month,
                                           people: peopleIDs, now: now, calendar: calendar))
        }
        let thisMonth = Month(containing: now, calendar: calendar)
        self.thisMonth = thisMonth
        currentMonth = months.first { $0.monthPlaylist.month == thisMonth }
        activity = Activity(songs: monthSongs, people: peopleIDs, now: now, calendar: calendar)
        refused = fetch.refused
    }

    /// The other Person is whoever else added the most Songs to the Month Playlists, so someone
    /// who drops in a Song or two never takes their place. On a tie, whoever added first.
    private static func otherPersonID(in songs: [Song], me: Person) -> String? {
        let byPerson = Dictionary(grouping: songs.filter { $0.addedBy != me.id }, by: \.addedBy)
        return byPerson
            .map { (id: $0.key, count: $0.value.count, first: $0.value.map(\.addedAt).min() ?? .distantFuture) }
            // Sorted down to the ID, so the same Songs always give the same other Person.
            .min { ($1.count, $0.first, $0.id) < ($0.count, $1.first, $1.id) }?
            .id
    }
}
