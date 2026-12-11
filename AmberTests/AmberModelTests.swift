import Foundation
import Testing

/// Stands in for Spotify: hands out `SampleData`, or the failures a test sets up.
final class FakeSpotify: Spotify {
    var sample: SampleData
    var isSignedIn: Bool
    /// What signing in does: nothing (it works), or the error it throws.
    var signInError: (any Error)?
    /// Thrown by every read, like no internet.
    var readError: SpotifyError?
    /// Playlists whose Songs Spotify refuses.
    var forbiddenPlaylists: Set<String> = []
    /// Handed out after the sample's playlists.
    var extraPlaylists: [Playlist] = []
    /// The playlists whose Songs were asked for, in order.
    private(set) var songRequests: [String] = []
    private(set) var signedOut = false

    init(sample: SampleData, isSignedIn: Bool = false) {
        self.sample = sample
        self.isSignedIn = isSignedIn
    }

    func signIn(authenticate: (URL) async throws -> URL) async throws {
        if let signInError { throw signInError }
        isSignedIn = true
    }

    func signOut() {
        isSignedIn = false
        signedOut = true
    }

    func me() async throws -> SpotifyProfile {
        try throwReadError()
        return SpotifyProfile(id: sample.me.id, name: sample.me.name, imageURL: URL(string: "https://i.scdn.co/me"))
    }

    func playlists() async throws -> [Playlist] {
        try throwReadError()
        return sample.playlists + extraPlaylists
    }

    func songs(inPlaylist id: String) async throws -> [Song] {
        try throwReadError()
        songRequests.append(id)
        if forbiddenPlaylists.contains(id) { throw SpotifyError.playlistRefused }
        return sample.songs[id] ?? []
    }

    /// Like the real one, a sign-in Spotify no longer accepts is forgotten before it says so.
    private func throwReadError() throws {
        guard let readError else { return }
        if readError == .signedOut {
            isSignedIn = false
        }
        throw readError
    }
}

@Suite("Amber Model")
struct AmberModelTests {
    /// Storage of its own for each test, so nothing touches the phone's real saved name.
    let defaults = UserDefaults(suiteName: "AmberModelTests-\(UUID().uuidString)")!
    /// "Now" for every test: the evening of 10 December 2026.
    static let now = TestCalendar.amsterdam.date(2026, 12, 10, hour: 20)
    let spotify = FakeSpotify(sample: SampleData(now: Self.now, calendar: TestCalendar.amsterdam))

    func model() -> AmberModel {
        AmberModel(spotify: spotify, defaults: defaults, calendar: TestCalendar.amsterdam, now: { Self.now })
    }

    /// Signs in on Spotify's page without anything to tap.
    func signIn(_ model: AmberModel) async {
        await model.signIn { url in url }
    }

    @Test("Signing in without a saved name asks for it and fetches from Spotify")
    func signInWithoutNameAsksForIt() async {
        let model = model()
        #expect(model.screen == .welcome)

        await signIn(model)

        #expect(model.screen == .namePrompt)
        #expect(model.overview != nil)
        #expect(model.overview?.people.first?.imageURL == URL(string: "https://i.scdn.co/me"))
    }

    @Test("Signing in with a saved name goes straight to Home")
    func signInWithNameGoesHome() async {
        model().saveOtherPersonName("Ana")
        let model = model()

        await signIn(model)

        #expect(model.screen == .home)
        #expect(model.otherPersonName == "Ana")
    }

    @Test("Closing Spotify's sign-in page stays on Welcome without an error")
    func signInCancelled() async {
        spotify.signInError = CancellationError()
        let model = model()

        await signIn(model)

        #expect(model.screen == .welcome)
        #expect(!model.signInFailed)
    }

    @Test("A sign-in that fails stays on Welcome and says so")
    func signInFails() async {
        spotify.signInError = SpotifyError.failed
        let model = model()

        await signIn(model)

        #expect(model.screen == .welcome)
        #expect(model.signInFailed)
    }

    @Test("A saved sign-in goes straight to Home at launch")
    func startSignedIn() async {
        spotify.isSignedIn = true
        model().saveOtherPersonName("Ana")
        let model = model()

        await model.start()

        #expect(model.screen == .home)
        #expect(model.overview != nil)
    }

    @Test("Without a saved sign-in, launch stays on Welcome")
    func startSignedOut() async {
        let model = model()

        await model.start()

        #expect(model.screen == .welcome)
        #expect(model.overview == nil)
    }

    @Test("Saving the name trims it, goes Home and keeps it for next time")
    func savingTrimsAndKeepsTheName() async {
        let model = model()
        await signIn(model)

        model.saveOtherPersonName("  Ana \n")

        #expect(model.screen == .home)
        #expect(model.otherPersonName == "Ana")
        #expect(self.model().otherPersonName == "Ana")
    }

    @Test("A name that's only spaces isn't saved")
    func blankNameIsNotSaved() async {
        let model = model()
        await signIn(model)

        #expect(!AmberModel.canSave(otherPersonName: " \n"))
        #expect(!model.saveOtherPersonName(" \n"))
        #expect(model.screen == .namePrompt)
        #expect(model.otherPersonName.isEmpty)
    }

    @Test("A new name shows on Home straight away, without fetching again")
    func renameShowsStraightAway() async {
        let model = model()
        await signIn(model)
        model.saveOtherPersonName("Ana")
        let requests = spotify.songRequests.count

        model.saveOtherPersonName("Bea")

        #expect(model.overview?.people.map(\.name) == ["Calvin", "Bea"])
        #expect(model.overview?.currentMonth?.tally.people.map(\.person.name) == ["Calvin", "Bea"])
        #expect(spotify.songRequests.count == requests)
    }

    @Test("Refreshing works the Overview out as of the model's clock")
    func refreshUsesTheClock() async {
        let model = model()
        await signIn(model)

        #expect(model.overview?.thisMonth == Month(year: 2026, month: 12))
        #expect(model.overview?.currentMonth?.tally.expectedDays == 10)
    }

    @Test("Signing out goes back to Welcome, forgets the sign-in and keeps the other Person's name")
    func signOutKeepsTheName() async {
        let model = model()
        await signIn(model)
        model.saveOtherPersonName("Ana")

        model.signOut()

        #expect(model.screen == .welcome)
        #expect(model.overview == nil)
        #expect(spotify.signedOut)
        #expect(model.otherPersonName == "Ana")
    }

    @Test("A Month Playlist Spotify refuses says which, and the others still show")
    func refusedPlaylist() async throws {
        spotify.forbiddenPlaylists = ["sample-1"]
        let refused = try #require(spotify.sample.playlists.first { $0.id == "sample-1" })
        let model = model()

        await signIn(model)

        #expect(model.loadError == .refused(playlists: [refused]))
        #expect(model.overview?.currentMonth?.tally.people.first?.songCount ?? 0 > 0)
    }

    @Test("A failed fetch says so and keeps what was showing; trying again clears it")
    func failedFetch() async {
        let model = model()
        await signIn(model)
        let before = model.overview

        spotify.readError = .failed
        await model.refresh()

        #expect(model.loadError == .failed)
        #expect(model.overview == before)

        spotify.readError = nil
        await model.refresh()

        #expect(model.loadError == nil)
    }

    @Test("When Spotify refuses my profile or playlists, my account isn't allowed in the Spotify app")
    func notAllowed() async {
        let model = model()
        await signIn(model)

        spotify.readError = .notAllowed
        await model.refresh()

        #expect(model.loadError == .notAllowed)
    }

    @Test("When Spotify no longer accepts the sign-in, it's back to Welcome")
    func signedOutWhileFetching() async {
        let model = model()
        await signIn(model)

        spotify.readError = .signedOut
        await model.refresh()

        #expect(model.screen == .welcome)
        #expect(model.overview == nil)
        #expect(!spotify.isSignedIn)
    }
}
