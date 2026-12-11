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
