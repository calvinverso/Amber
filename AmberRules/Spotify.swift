import Foundation

/// What Amber needs from Spotify, behind one small protocol so tests can use a fake.
/// The real one is `SpotifyWebAPI`.
protocol Spotify: AnyObject {
    /// True while a sign-in is saved on this phone.
    var isSignedIn: Bool { get }
    /// Signs in with Spotify. `authenticate` shows Spotify's sign-in page at the URL it's
    /// given and returns the URL Spotify sends back to Amber. Throws `CancellationError` if
    /// the sign-in page was closed.
    func signIn(authenticate: (URL) async throws -> URL) async throws
    /// Forgets the saved sign-in.
    func signOut()
    /// Throws `SpotifyError.notAllowed` when my account can't use the Spotify app.
    func me() async throws -> SpotifyProfile
    /// Every one of my playlists, all pages. Throws `SpotifyError.notAllowed` when my account
    /// can't use the Spotify app.
    func playlists() async throws -> [Playlist]
    /// Every Song in a playlist, all pages. Throws `SpotifyError.playlistRefused` when I don't
    /// own the playlist or collaborate on it.
    func songs(inPlaylist id: String) async throws -> [Song]
}

/// Me, as Spotify knows me.
struct SpotifyProfile: Hashable, Sendable {
    let id: String
    let name: String
    /// My Spotify profile photo, if I have one.
    let imageURL: URL?
}

enum SpotifyError: Error, Equatable {
    /// The saved sign-in is gone or Spotify no longer accepts it, and it's already forgotten:
    /// sign in again.
    case signedOut
    /// Spotify refused my profile or playlists (403): my account isn't allowed in the Spotify
    /// app Amber signs in through.
    case notAllowed
    /// Spotify refused a playlist's Songs (403): I don't own it or collaborate on it.
    case playlistRefused
    /// Anything else, like no internet or Spotify being down.
    case failed
}

/// Everything Home needs from Spotify, read at one moment. Worked out into an Overview, which
/// can be worked out again from it, like when the other Person is renamed, without fetching.
struct SpotifyFetch: Hashable, Sendable {
    let me: Person
    let playlists: [Playlist]
    /// Songs by playlist ID, only the Month Playlists'.
    let songs: [String: [Song]]
    /// The Month Playlists Spotify refused; they count as empty.
    let refused: [Playlist]
    /// The moment it was read, and what "now" means for the Overview worked out from it.
    let fetchedAt: Date

    init(me: Person, playlists: [Playlist], songs: [String: [Song]], refused: [Playlist] = [], fetchedAt: Date) {
        self.me = me
        self.playlists = playlists
        self.songs = songs
        self.refused = refused
        self.fetchedAt = fetchedAt
    }

    /// A Month Playlist's Songs; none if they weren't fetched.
    func songs(in monthPlaylist: MonthPlaylist) -> [Song] {
        songs[monthPlaylist.playlist.id] ?? []
    }

    /// Reads my profile, my playlists and the Month Playlists' Songs as of `now`. A Month
    /// Playlist Spotify refuses doesn't stop the rest; anything else does, and throws.
    static func load(from spotify: any Spotify, now: Date, calendar: Calendar) async throws -> SpotifyFetch {
        let profile = try await spotify.me()
        let playlists = try await spotify.playlists()
        var songs: [String: [Song]] = [:]
        var refused: [Playlist] = []
        for monthPlaylist in MonthPlaylist.all(in: playlists, now: now, calendar: calendar) {
            let id = monthPlaylist.playlist.id
            do {
                songs[id] = try await spotify.songs(inPlaylist: id)
            } catch SpotifyError.playlistRefused {
                refused.append(monthPlaylist.playlist)
            }
        }
        return SpotifyFetch(me: Person(profile), playlists: playlists, songs: songs, refused: refused, fetchedAt: now)
    }
}
