import Foundation
import Observation

/// One of the two People as the screens show them.
struct Person: Hashable, Sendable, Identifiable {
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
        /// Spotify refused these Month Playlists: I don't collaborate on them yet.
        case notCollaborator(playlists: [String])
        /// Spotify refused my profile or playlists: my account isn't allowed in the Spotify app
        /// Amber signs in through.
        case notAllowed
        case failed
    }

    private(set) var screen: Screen = .welcome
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

    /// The last fetch, kept so a new name shows without fetching again.
    private var fetch: SpotifyFetch?
    private var isRefreshing = false
    private let spotify: any Spotify
    private let defaults: UserDefaults
    private let calendar: Calendar
    private let now: () -> Date

    private static let otherPersonNameKey = "otherPersonName"

    init(spotify: any Spotify, defaults: UserDefaults = .standard, calendar: Calendar = .current,
         now: @escaping () -> Date = { .now }) {
        self.spotify = spotify
        self.defaults = defaults
        self.calendar = calendar
        self.now = now
        otherPersonName = defaults.string(forKey: Self.otherPersonNameKey) ?? ""
    }

    /// Me first, then the other Person.
    var people: [Person] {
        overview?.people ?? []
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

    /// Trims `name`, keeps it and goes Home.
    func saveOtherPersonName(_ name: String) {
        otherPersonName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        screen = .home
        if let fetch {
            show(fetch)
        }
    }

    /// Fetches everything from Spotify again and works the Overview out as of now. On launch,
    /// on coming back to the app and on pull-to-refresh; a fetch already running is enough.
    func refresh() async {
        guard spotify.isSignedIn, !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let fetch = try await SpotifyFetch.load(from: spotify, now: now(), calendar: calendar)
            show(fetch)
            loadError = fetch.refused.isEmpty ? nil : .notCollaborator(playlists: fetch.refused)
        } catch SpotifyError.notAllowed {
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

    /// Works the Overview out from `fetch`, with the other Person's name as it is now.
    func show(_ fetch: SpotifyFetch) {
        self.fetch = fetch
        overview = Overview(fetch, otherPersonName: otherPersonName, calendar: calendar)
    }

    /// Keeps the other Person's name: it belongs to this phone, not to the sign-in.
    func signOut() {
        spotify.signOut()
        showSignedOut()
    }

    private func showSignedOut() {
        fetch = nil
        overview = nil
        loadError = nil
        screen = .welcome
    }
}
