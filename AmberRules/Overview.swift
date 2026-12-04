import Foundation

/// A Month Playlist together with its tally.
struct MonthSummary: Hashable, Sendable, Identifiable {
    let monthPlaylist: MonthPlaylist
    let tally: MonthTally

    var id: String { monthPlaylist.playlist.id }
}

/// Everything Home shows, worked out from the playlists and their Songs.
struct Overview: Hashable, Sendable {
    /// Every Month Playlist, newest first, each tallied with its own Songs.
    let months: [MonthSummary]
    /// This month's Month Playlist, or `nil` while it doesn't exist yet.
    let currentMonth: MonthSummary?
    /// The Streak and Days Since, from the Songs in every Month Playlist.
    let activity: Activity

    /// Every Month Playlist except this month's, newest first.
    var pastMonths: [MonthSummary] {
        months.filter { $0.id != currentMonth?.id }
    }

    /// Past Month Playlists in which both People added a Song for every day. This month's
    /// doesn't count until it's over.
    var completeMonths: Int {
        pastMonths.filter { $0.tally.completion >= 1 }.count
    }

    /// Every Song the People added to Month Playlists, extra Songs included.
    var songsTogether: Int {
        months.flatMap(\.tally.people).map(\.songCount).reduce(0, +)
    }

    /// `songs` maps a playlist's ID to its Songs; a playlist missing from it counts as empty.
    init(playlists: [Playlist], songs: [String: [Song]], people: [String], now: Date, calendar: Calendar) {
        let monthPlaylists = MonthPlaylist.all(in: playlists, now: now, calendar: calendar)
        months = monthPlaylists.map { monthPlaylist in
            MonthSummary(monthPlaylist: monthPlaylist,
                         tally: MonthTally(songs: songs[monthPlaylist.playlist.id] ?? [], month: monthPlaylist.month,
                                           people: people, now: now, calendar: calendar))
        }
        let thisMonth = Month(containing: now, calendar: calendar)
        currentMonth = months.first { $0.monthPlaylist.month == thisMonth }
        activity = Activity(songs: monthPlaylists.flatMap { songs[$0.playlist.id] ?? [] },
                            people: people, now: now, calendar: calendar)
    }
}
