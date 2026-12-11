import Foundation
import Observation

/// One of the two People as the screens show them.
struct Person: Hashable, Identifiable {
    /// Their Spotify user ID, which Songs' `addedBy` points to.
    let id: String
    let name: String
    /// Their Spotify profile photo. Only mine: Spotify no longer shares other people's profiles.
    var imageURL: URL? = nil
}

/// What the app is showing and the data behind it, read from Spotify. The screens only ever
/// talk to this.
@Observable
final class AmberModel {
    enum Screen {
        case welcome, namePrompt, home
    }

    /// Why the last fetch didn't fully work, shown on Home with Try Again.
    enum LoadError: Equatable {
        /// Spotify refused these Month Playlists (403): I don't collaborate on them yet.
        case notCollaborator(playlists: [String])
        /// Spotify refused my profile or playlists (403): my account isn't allowed in the
        /// Spotify app Amber signs in through.
        case notAllowed
        case failed
    }

    private(set) var screen: Screen = .welcome
    private(set) var me: Person?
    private(set) var overview: Overview?
    private(set) var loadError: LoadError?
    /// True when signing in didn't work, so Welcome can say so.
    private(set) var signInFailed = false

    /// The other Person's name. Spotify no longer shares other people's profiles, so it's
    /// typed once on each phone and kept on it.
    /// Set through `saveOtherPersonName(_:)`, which trims it.
    private(set) var otherPersonName: String {
        didSet { defaults.set(otherPersonName, forKey: Self.otherPersonNameKey) }
    }

    /// Only the two People add Songs to the Month Playlists, so whoever isn't me is the other
    /// Person. Empty until they've added one.
    private var otherPersonID = ""
    private var isRefreshing = false
    private let spotify: any Spotify
    private let defaults: UserDefaults
    private let calendar: Calendar

    private static let otherPersonNameKey = "otherPersonName"

    init(spotify: any Spotify, defaults: UserDefaults = .standard, calendar: Calendar = .current) {
        self.spotify = spotify
        self.defaults = defaults
        self.calendar = calendar
        otherPersonName = defaults.string(forKey: Self.otherPersonNameKey) ?? ""
    }

    /// Me first, then the other Person.
    var people: [Person] {
        guard let me else { return [] }
        return [me, Person(id: otherPersonID, name: otherPersonName)]
    }

    func name(for personID: String) -> String {
        people.first { $0.id == personID }?.name ?? ""
    }

    /// At launch: straight to Home and a fetch if a sign-in is saved, Welcome otherwise.
    func start() async {
        guard spotify.isSignedIn else { return }
        showSignedIn()
        await refresh()
    }

    /// `authenticate` shows Spotify's sign-in page; see `Spotify.signIn(authenticate:)`.
    func signIn(authenticate: (URL) async throws -> URL) async {
        signInFailed = false
        do {
            try await spotify.signIn(authenticate: authenticate)
        } catch is CancellationError {
            return
        } catch {
            signInFailed = true
            return
        }
        showSignedIn()
        await refresh()
    }

    private func showSignedIn() {
        screen = otherPersonName.isEmpty ? .namePrompt : .home
    }

    func saveOtherPersonName(_ name: String) {
        otherPersonName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        screen = .home
    }

    /// Fetches everything from Spotify again and works the Overview out as of now. On launch,
    /// on coming back to the app and on pull-to-refresh; a fetch already running is enough.
    func refresh() async {
        guard spotify.isSignedIn, !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let profile = try await spotify.me()
            let playlists = try await spotify.playlists()
            // Only the Month Playlists' Songs are needed, so only theirs are fetched.
            var songs: [String: [Song]] = [:]
            var refused: [String] = []
            for monthPlaylist in MonthPlaylist.all(in: playlists, now: .now, calendar: calendar) {
                let id = monthPlaylist.playlist.id
                do {
                    songs[id] = try await spotify.songs(inPlaylist: id)
                } catch SpotifyError.forbidden {
                    // The other Month Playlists still show; this one counts as empty.
                    refused.append(monthPlaylist.playlist.name)
                }
            }
            show(me: Person(id: profile.id, name: profile.name, imageURL: profile.imageURL),
                 playlists: playlists, songs: songs)
            loadError = refused.isEmpty ? nil : .notCollaborator(playlists: refused)
        } catch SpotifyError.forbidden {
            loadError = .notAllowed
        } catch SpotifyError.signedOut {
            // Spotify has already forgotten the sign-in.
            showSignedOut()
        } catch is CancellationError {
            // Leave what's showing.
        } catch {
            loadError = .failed
        }
    }

    /// Shows these playlists and Songs as of now. `songs` maps a playlist's ID to its Songs.
    func show(me: Person, playlists: [Playlist], songs: [String: [Song]]) {
        self.me = me
        otherPersonID = songs.values.joined().first { $0.addedBy != me.id }?.addedBy ?? ""
        overview = Overview(playlists: playlists, songs: songs, people: people.map(\.id), now: .now,
                            calendar: calendar)
    }

    /// Keeps the other Person's name: it belongs to this phone, not to the sign-in.
    func signOut() {
        spotify.signOut()
        showSignedOut()
    }

    private func showSignedOut() {
        me = nil
        otherPersonID = ""
        overview = nil
        loadError = nil
        screen = .welcome
    }
}
