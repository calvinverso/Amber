import Foundation

/// A Spotify playlist as Amber sees it: just enough to find the Month Playlists.
struct Playlist: Hashable, Sendable {
    let id: String
    let name: String
    /// The cover Spotify serves for it (the owner's image or its mosaic), if any.
    let artworkURL: URL?
    /// Where it opens in Spotify.
    let link: URL?

    init(id: String, name: String, artworkURL: URL? = nil, link: URL? = nil) {
        self.id = id
        self.name = name
        self.artworkURL = artworkURL
        self.link = link
    }
}

/// A playlist whose name is a Month Label, paired with the month it names.
struct MonthPlaylist: Hashable, Sendable {
    let month: Month
    let playlist: Playlist

    /// The Month Playlists among `playlists`, newest first. Playlists for a month that
    /// hasn't started yet are left out until it does.
    static func all(in playlists: [Playlist], now: Date, calendar: Calendar) -> [MonthPlaylist] {
        let currentMonth = Month(containing: now, calendar: calendar)
        return playlists
            .compactMap { playlist in
                MonthLabel.month(fromPlaylistName: playlist.name).map { MonthPlaylist(month: $0, playlist: playlist) }
            }
            .filter { $0.month <= currentMonth }
            .sorted { $0.month > $1.month }
    }
}
