import Foundation
import Testing

/// Stands in for Spotify's servers: answers each request with the next queued reply and keeps
/// every request it got.
final class FakeServer {
    struct Reply {
        var status = 200
        var headers: [String: String] = [:]
        var body = "{}"
    }

    private var replies: [Reply] = []
    private(set) var requests: [URLRequest] = []
    private(set) var sleeps: [Duration] = []

    func queue(_ reply: Reply) {
        replies.append(reply)
    }

    func queue(_ body: String) {
        replies.append(Reply(body: body))
    }

    func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        requests.append(request)
        guard !replies.isEmpty, let url = request.url else { throw URLError(.notConnectedToInternet) }
        let reply = replies.removeFirst()
        let response = HTTPURLResponse(url: url, statusCode: reply.status, httpVersion: nil, headerFields: reply.headers)
        return (Data(reply.body.utf8), response ?? URLResponse())
    }

    func sleep(_ duration: Duration) async throws {
        sleeps.append(duration)
    }

    /// The form fields of a token request.
    func form(of request: URLRequest) -> [String: String] {
        let body = request.httpBody.map { String(decoding: $0, as: UTF8.self) } ?? ""
        let items = URLComponents(string: "?" + body)?.queryItems ?? []
        return Dictionary(items.map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { $1 })
    }
}

/// Keeps tokens in memory instead of the Keychain.
final class MemoryTokenStore: TokenStore {
    var tokens: SpotifyTokens?

    init(_ tokens: SpotifyTokens? = nil) {
        self.tokens = tokens
    }

    func load() -> SpotifyTokens? { tokens }
    func save(_ tokens: SpotifyTokens) { self.tokens = tokens }
    func clear() { tokens = nil }
}

@Suite("Spotify Web API")
struct SpotifyWebAPITests {
    let server = FakeServer()
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let fresh: SpotifyTokens

    init() {
        fresh = SpotifyTokens(accessToken: "access", refreshToken: "refresh", expiresAt: now.addingTimeInterval(3600))
    }

    func api(_ store: MemoryTokenStore) -> SpotifyWebAPI {
        let server = server
        return SpotifyWebAPI(store: store, send: { try await server.send($0) },
                             sleep: { try await server.sleep($0) }, now: { [now] in now })
    }

    @Test("The PKCE challenge is the verifier's SHA-256 in URL-safe base64 (RFC 7636's example)")
    func pkceChallenge() {
        let pkce = PKCE(verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
        #expect(pkce.challenge == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
    }

    @Test("A new verifier is 64 allowed characters")
    func pkceVerifier() {
        let verifier = PKCE().verifier
        #expect(verifier.count == 64)
        #expect(verifier.allSatisfy { $0.isLetter || $0.isNumber })
    }

    @Test("Signing in asks for read access with PKCE, then trades the code for tokens and keeps them")
    func signIn() async throws {
        let store = MemoryTokenStore()
        let api = api(store)
        server.queue(#"{"access_token":"new-access","token_type":"Bearer","expires_in":3600,"refresh_token":"new-refresh"}"#)
        var authorizeURL: URL?

        try await api.signIn { url in
            authorizeURL = url
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let state = query.first { $0.name == "state" }?.value ?? ""
            return try #require(URL(string: "com.calvinverso.amber://callback?code=the-code&state=\(state)"))
        }

        let query = Dictionary((URLComponents(url: try #require(authorizeURL), resolvingAgainstBaseURL: false)?
            .queryItems ?? []).map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { $1 })
        #expect(authorizeURL?.host() == "accounts.spotify.com")
        #expect(query["client_id"] == "6a1792e23f7a48c8accf88c6d4991909")
        #expect(query["response_type"] == "code")
        #expect(query["redirect_uri"] == "com.calvinverso.amber://callback")
        #expect(query["code_challenge_method"] == "S256")
        #expect(query["scope"] == "playlist-read-private playlist-read-collaborative")

        let exchange = server.form(of: try #require(server.requests.first))
        #expect(server.requests.first?.url?.absoluteString == "https://accounts.spotify.com/api/token")
        #expect(exchange["grant_type"] == "authorization_code")
        #expect(exchange["code"] == "the-code")
        #expect(exchange["client_id"] == "6a1792e23f7a48c8accf88c6d4991909")
        #expect(PKCE(verifier: exchange["code_verifier"] ?? "").challenge == query["code_challenge"])
        #expect(store.tokens == SpotifyTokens(accessToken: "new-access", refreshToken: "new-refresh",
                                              expiresAt: now.addingTimeInterval(3600)))
        #expect(api.isSignedIn)
    }

    @Test("Declining on Spotify's page counts as cancelling")
    func signInDeclined() async {
        let api = api(MemoryTokenStore())
        await #expect(throws: CancellationError.self) {
            try await api.signIn { _ in
                try #require(URL(string: "com.calvinverso.amber://callback?error=access_denied"))
            }
        }
        #expect(!api.isSignedIn)
    }

    @Test("A reply that doesn't carry our state is refused")
    func signInWrongState() async {
        let api = api(MemoryTokenStore())
        await #expect(throws: SpotifyError.failed) {
            try await api.signIn { _ in
                try #require(URL(string: "com.calvinverso.amber://callback?code=the-code&state=someone-else"))
            }
        }
        #expect(server.requests.isEmpty)
    }

    @Test("Without a saved sign-in, reading is refused without asking Spotify")
    func notSignedIn() async {
        let api = api(MemoryTokenStore())
        await #expect(throws: SpotifyError.signedOut) {
            _ = try await api.me()
        }
        #expect(server.requests.isEmpty)
    }

    @Test("My profile: ID, name and the biggest photo")
    func me() async throws {
        let api = api(MemoryTokenStore(fresh))
        server.queue(#"""
        {"id":"calvin","display_name":"Calvin","images":[
          {"url":"https://i.scdn.co/small","width":64,"height":64},
          {"url":"https://i.scdn.co/big","width":300,"height":300}]}
        """#)

        let profile = try await api.me()

        #expect(profile == SpotifyProfile(id: "calvin", name: "Calvin", imageURL: URL(string: "https://i.scdn.co/big")))
        #expect(server.requests.first?.url?.absoluteString == "https://api.spotify.com/v1/me")
        #expect(server.requests.first?.value(forHTTPHeaderField: "Authorization") == "Bearer access")
    }

    @Test("Playlists come from every page, with their cover and link")
    func playlists() async throws {
        let api = api(MemoryTokenStore(fresh))
        server.queue(#"""
        {"items":[{"id":"a","name":"DEC '26🔥","images":[{"url":"https://mosaic.scdn.co/a","width":640,"height":640}],
                   "external_urls":{"spotify":"https://open.spotify.com/playlist/a"}}],
         "next":"https://api.spotify.com/v1/me/playlists?offset=50&limit=50"}
        """#)
        server.queue(#"{"items":[{"id":"b","name":"Road trip","images":null,"external_urls":{}}],"next":null}"#)

        let playlists = try await api.playlists()

        #expect(playlists == [
            Playlist(id: "a", name: "DEC '26🔥", artworkURL: URL(string: "https://mosaic.scdn.co/a"),
                     link: URL(string: "https://open.spotify.com/playlist/a")),
            Playlist(id: "b", name: "Road trip"),
        ])
        #expect(server.requests.map { $0.url?.absoluteString } == [
            "https://api.spotify.com/v1/me/playlists?limit=50",
            "https://api.spotify.com/v1/me/playlists?offset=50&limit=50",
        ])
    }

    @Test("Songs: who added them and when, the title, every artist, the album cover and the link")
    func songs() async throws {
        let api = api(MemoryTokenStore(fresh))
        server.queue(#"""
        {"items":[
          {"added_at":"2026-12-01T09:00:00Z","added_by":{"id":"calvin"},"is_local":false,
           "item":{"type":"track","name":"Ring of Fire","artists":[{"name":"Johnny Cash"},{"name":"June Carter"}],
                   "album":{"images":[{"url":"https://i.scdn.co/640","width":640,"height":640},
                                      {"url":"https://i.scdn.co/64","width":64,"height":64}]},
                   "external_urls":{"spotify":"https://open.spotify.com/track/1"}}},
          {"added_at":"2026-12-01T21:00:00Z","added_by":null,"item":{"type":"track","name":"Old"}},
          {"added_at":"2026-12-02T09:00:00Z","added_by":{"id":"other-person"},"item":null}],
         "next":null}
        """#)

        let songs = try await api.songs(inPlaylist: "a")

        #expect(songs == [
            Song(addedBy: "calvin", addedAt: Date(timeIntervalSince1970: 1_796_115_600), title: "Ring of Fire",
                 artist: "Johnny Cash, June Carter", artworkURL: URL(string: "https://i.scdn.co/640"),
                 link: URL(string: "https://open.spotify.com/track/1")),
            Song(addedBy: "other-person", addedAt: Date(timeIntervalSince1970: 1_796_202_000)),
        ])
        #expect(server.requests.first?.url?.absoluteString == "https://api.spotify.com/v1/playlists/a/items?limit=50")
    }

    @Test("A rate limit waits as long as Spotify asks, then tries again")
    func rateLimit() async throws {
        let api = api(MemoryTokenStore(fresh))
        server.queue(FakeServer.Reply(status: 429, headers: ["Retry-After": "3"]))
        server.queue(#"{"id":"calvin","display_name":"Calvin","images":[]}"#)

        let profile = try await api.me()

        #expect(profile.id == "calvin")
        #expect(server.sleeps == [.seconds(3)])
        #expect(server.requests.count == 2)
    }

    @Test("Spotify refusing a playlist's Songs (403) says the playlist is refused")
    func playlistRefused() async {
        let api = api(MemoryTokenStore(fresh))
        server.queue(FakeServer.Reply(status: 403))
        await #expect(throws: SpotifyError.playlistRefused) {
            _ = try await api.songs(inPlaylist: "a")
        }
    }

    @Test("Spotify refusing my profile or playlists (403) says my account isn't allowed")
    func accountNotAllowed() async {
        let api = api(MemoryTokenStore(fresh))
        server.queue(FakeServer.Reply(status: 403))
        server.queue(FakeServer.Reply(status: 403))
        await #expect(throws: SpotifyError.notAllowed) {
            _ = try await api.me()
        }
        await #expect(throws: SpotifyError.notAllowed) {
            _ = try await api.playlists()
        }
    }

    @Test("Any other failure is a plain failure")
    func otherFailure() async {
        let api = api(MemoryTokenStore(fresh))
        server.queue(FakeServer.Reply(status: 500))
        await #expect(throws: SpotifyError.failed) {
            _ = try await api.me()
        }
    }

    @Test("An expired token is refreshed first, keeping the refresh token Spotify didn't replace")
    func refresh() async throws {
        let store = MemoryTokenStore(SpotifyTokens(accessToken: "old", refreshToken: "refresh",
                                                   expiresAt: now.addingTimeInterval(-1)))
        let api = api(store)
        server.queue(#"{"access_token":"renewed","token_type":"Bearer","expires_in":3600}"#)
        server.queue(#"{"id":"calvin","display_name":"Calvin","images":[]}"#)

        _ = try await api.me()

        let form = server.form(of: server.requests[0])
        #expect(form["grant_type"] == "refresh_token")
        #expect(form["refresh_token"] == "refresh")
        #expect(form["client_id"] == "6a1792e23f7a48c8accf88c6d4991909")
        #expect(server.requests[1].value(forHTTPHeaderField: "Authorization") == "Bearer renewed")
        #expect(store.tokens == SpotifyTokens(accessToken: "renewed", refreshToken: "refresh",
                                              expiresAt: now.addingTimeInterval(3600)))
    }

    @Test("A token Spotify turns down mid-way is refreshed once and the request tried again")
    func unauthorizedRefreshes() async throws {
        let store = MemoryTokenStore(fresh)
        let api = api(store)
        server.queue(FakeServer.Reply(status: 401))
        server.queue(#"{"access_token":"renewed","token_type":"Bearer","expires_in":3600,"refresh_token":"next"}"#)
        server.queue(#"{"id":"calvin","display_name":"Calvin","images":[]}"#)

        _ = try await api.me()

        #expect(server.requests[2].value(forHTTPHeaderField: "Authorization") == "Bearer renewed")
        #expect(store.tokens?.refreshToken == "next")
    }

    @Test("A token Spotify turns down again after refreshing is forgotten")
    func unauthorizedTwiceSignsOut() async {
        let store = MemoryTokenStore(fresh)
        let api = api(store)
        server.queue(FakeServer.Reply(status: 401))
        server.queue(#"{"access_token":"renewed","token_type":"Bearer","expires_in":3600}"#)
        server.queue(FakeServer.Reply(status: 401))

        await #expect(throws: SpotifyError.signedOut) {
            _ = try await api.me()
        }
        #expect(store.tokens == nil)
        #expect(!api.isSignedIn)
    }

    @Test("When Spotify won't refresh, the sign-in is forgotten")
    func refreshRejected() async {
        let store = MemoryTokenStore(SpotifyTokens(accessToken: "old", refreshToken: "revoked",
                                                   expiresAt: now.addingTimeInterval(-1)))
        let api = api(store)
        server.queue(FakeServer.Reply(status: 400, body: #"{"error":"invalid_grant"}"#))

        await #expect(throws: SpotifyError.signedOut) {
            _ = try await api.me()
        }
        #expect(store.tokens == nil)
        #expect(!api.isSignedIn)
    }

    @Test("Any other token failure is a plain failure and keeps the sign-in")
    func tokenFailureKeepsSignIn() async {
        let store = MemoryTokenStore(SpotifyTokens(accessToken: "old", refreshToken: "refresh",
                                                   expiresAt: now.addingTimeInterval(-1)))
        let api = api(store)
        server.queue(FakeServer.Reply(status: 400, body: #"{"error":"invalid_request"}"#))

        await #expect(throws: SpotifyError.failed) {
            _ = try await api.me()
        }
        #expect(store.tokens != nil)
        #expect(api.isSignedIn)
    }

    @Test("Signing out forgets the tokens")
    func signOut() {
        let store = MemoryTokenStore(fresh)
        let api = api(store)
        #expect(api.isSignedIn)

        api.signOut()

        #expect(store.tokens == nil)
        #expect(!api.isSignedIn)
    }
}
