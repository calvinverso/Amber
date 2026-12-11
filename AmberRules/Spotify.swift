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
    func me() async throws -> SpotifyProfile
    /// Every one of my playlists, all pages.
    func playlists() async throws -> [Playlist]
    /// Every Song in a playlist, all pages.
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
    /// Spotify refused the request (403). For a playlist's Songs: I don't own it or collaborate
    /// on it. For my profile or playlists: my account isn't allowed in the Spotify app.
    case forbidden
    /// Anything else, like no internet or Spotify being down.
    case failed
}
