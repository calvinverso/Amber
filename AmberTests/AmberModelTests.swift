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
        return sample.playlists
    }

    func songs(inPlaylist id: String) async throws -> [Song] {
        try throwReadError()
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
    let spotify = FakeSpotify(sample: SampleData(calendar: TestCalendar.amsterdam))

    func model() -> AmberModel {
        AmberModel(spotify: spotify, defaults: defaults, calendar: TestCalendar.amsterdam)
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
        #expect(model.me?.imageURL == URL(string: "https://i.scdn.co/me"))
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

    @Test("People lists me first, then whoever else added Songs, by their typed name")
    func peopleListsMeFirst() async {
        let model = model()
        #expect(model.people.isEmpty)

        await signIn(model)
        model.saveOtherPersonName("Ana")

        #expect(model.people.map(\.name) == ["Calvin", "Ana"])
        #expect(model.people.map(\.id) == ["sample-me", "sample-other"])
        #expect(model.name(for: "sample-other") == "Ana")
    }

    @Test("Before the other Person adds a Song, they still show, with nothing counted")
    func otherPersonWithoutSongs() throws {
        let model = model()
        model.saveOtherPersonName("Ana")
        let me = Person(id: "me", name: "Calvin")
        // This month's playlist, whenever the test runs.
        let thisMonth = try #require(SampleData(calendar: TestCalendar.amsterdam).playlists.first { $0.id == "sample-0" })

        model.show(me: me, playlists: [thisMonth], songs: [thisMonth.id: [Song(addedBy: "me", addedAt: .now)]])

        #expect(model.people.map(\.name) == ["Calvin", "Ana"])
        #expect(model.overview?.currentMonth?.tally.people.last?.songCount == 0)
    }

    @Test("Someone who drops in a Song doesn't become the other Person, even if they added first")
    func otherPersonAddedTheMostSongs() throws {
        let model = model()
        let thisMonth = try #require(SampleData(calendar: TestCalendar.amsterdam).playlists.first { $0.id == "sample-0" })
        let start = Date.now.addingTimeInterval(-3600)
        let songs = [Song(addedBy: "carla", addedAt: start)]
            + (1...3).map { Song(addedBy: "beto", addedAt: start.addingTimeInterval(Double($0))) }

        model.show(me: Person(id: "me", name: "Calvin"), playlists: [thisMonth], songs: [thisMonth.id: songs])

        #expect(model.people.last?.id == "beto")
    }

    @Test("When two others added as many Songs, the other Person is whoever added first")
    func otherPersonTieGoesToTheFirst() throws {
        let model = model()
        let thisMonth = try #require(SampleData(calendar: TestCalendar.amsterdam).playlists.first { $0.id == "sample-0" })
        let start = Date.now.addingTimeInterval(-3600)
        let songs = [Song(addedBy: "carla", addedAt: start.addingTimeInterval(1)), Song(addedBy: "beto", addedAt: start)]

        model.show(me: Person(id: "me", name: "Calvin"), playlists: [thisMonth], songs: [thisMonth.id: songs])

        #expect(model.people.last?.id == "beto")
    }

    @Test("Signing out goes back to Welcome, forgets the sign-in and keeps the other Person's name")
    func signOutKeepsTheName() async {
        let model = model()
        await signIn(model)
        model.saveOtherPersonName("Ana")

        model.signOut()

        #expect(model.screen == .welcome)
        #expect(model.me == nil)
        #expect(model.overview == nil)
        #expect(spotify.signedOut)
        #expect(model.otherPersonName == "Ana")
    }

    @Test("Without this month's playlist there's no current month yet")
    func noPlaylistYet() async {
        spotify.sample = SampleData(calendar: TestCalendar.amsterdam, includesThisMonth: false)
        let model = model()

        await signIn(model)

        #expect(model.overview?.currentMonth == nil)
        #expect(model.overview?.months.isEmpty == false)
    }

    @Test("A Month Playlist Spotify refuses says which, and the others still show")
    func notCollaborator() async {
        spotify.forbiddenPlaylists = ["sample-1"]
        let name = spotify.sample.playlists.first { $0.id == "sample-1" }?.name ?? ""
        let model = model()

        await signIn(model)

        #expect(model.loadError == .notCollaborator(playlists: [name]))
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
