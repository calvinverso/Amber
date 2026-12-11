import Foundation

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

extension Person {
    /// Me, from my Spotify profile.
    init(_ profile: SpotifyProfile) {
        self.init(spotifyID: profile.id, name: profile.name, imageURL: profile.imageURL)
    }
}
