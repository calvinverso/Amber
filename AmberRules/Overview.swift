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
