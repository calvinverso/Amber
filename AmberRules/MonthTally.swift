import Foundation

/// One entry in a Month Playlist: who added it and when, and what it is.
struct Song: Hashable, Sendable {
    let addedBy: String
    let addedAt: Date
    /// The rules only count Songs; these are for showing them.
    let title: String
    let artist: String
    /// The album artwork Spotify serves, if any.
    let artworkURL: URL?
    /// Where it opens in Spotify.
    let link: URL?

    init(addedBy: String, addedAt: Date, title: String = "", artist: String = "", artworkURL: URL? = nil,
         link: URL? = nil) {
        self.addedBy = addedBy
        self.addedAt = addedAt
        self.title = title
        self.artist = artist
        self.artworkURL = artworkURL
        self.link = link
    }
}

/// One of the two People, as the screens show them.
struct Person: Hashable, Sendable {
    /// Their Spotify user ID, which Songs' `addedBy` points to. `nil` for the other Person until
    /// they've added a Song: Spotify only says who they are through their Songs.
    let spotifyID: String?
    let name: String
    /// Their Spotify profile photo. Only mine: Spotify no longer shares other people's profiles.
    var imageURL: URL? = nil

    func added(_ song: Song) -> Bool {
        song.addedBy == spotifyID
    }
}

/// How one Person is doing in a Month Playlist.
struct PersonTally: Hashable, Sendable {
    let person: Person
    let songCount: Int
    let missing: Int
    /// The Song this Person added most recently today, if any.
    let todaysSong: Song?
    /// Extra Songs: songs this Person added today besides Today's Song.
    let extraSongs: Int
}

/// Where a Month Playlist stands: Expected Days, and each Person's tally.
struct MonthTally: Hashable, Sendable {
    let expectedDays: Int
    let people: [PersonTally]
    /// From 0 to 1. Each Person counts up to Expected Days, so being ahead can't cover the other.
    let completion: Double

    /// Tallies `songs` for `month` as of `now`. Songs added by anyone other than `people` are ignored.
    init(songs: [Song], month: Month, people: [Person], now: Date, calendar: Calendar) {
        let expectedDays = Self.expectedDays(in: month, now: now, calendar: calendar)
        self.expectedDays = expectedDays
        self.people = people.map { person in
            let theirs = songs.filter(person.added)
            let today = theirs.filter { calendar.isDate($0.addedAt, inSameDayAs: now) }
            return PersonTally(person: person, songCount: theirs.count, missing: max(0, expectedDays - theirs.count),
                               todaysSong: today.max { $0.addedAt < $1.addedAt },
                               extraSongs: max(0, today.count - 1))
        }
        let counted = self.people.map { min($0.songCount, expectedDays) }.reduce(0, +)
        let possible = expectedDays * people.count
        completion = possible > 0 ? Double(counted) / Double(possible) : 0
    }

    /// The days so far while `month` is the current month, or all of its days once it's over.
    private static func expectedDays(in month: Month, now: Date, calendar: Calendar) -> Int {
        let today = calendar.dateComponents([.year, .month, .day], from: now)
        if today.year == month.year && today.month == month.month {
            return today.day ?? 0
        }
        guard let firstDay = calendar.date(from: DateComponents(year: month.year, month: month.month, day: 1)),
              let days = calendar.range(of: .day, in: .month, for: firstDay)
        else { return 0 }
        return days.count
    }
}
