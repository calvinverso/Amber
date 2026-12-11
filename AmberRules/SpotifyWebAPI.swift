import CryptoKit
import Foundation

/// The sign-in Spotify hands out: a short-lived access token and the refresh token that
/// renews it.
struct SpotifyTokens: Codable, Equatable, Sendable {
    let accessToken: String
    let refreshToken: String
    let expiresAt: Date
}

/// Where the tokens are kept between launches: the Keychain in the app, memory in tests.
protocol TokenStore: AnyObject {
    func load() -> SpotifyTokens?
    func save(_ tokens: SpotifyTokens)
    func clear()
}

/// PKCE, the sign-in that needs no secret: Amber makes up a random verifier, sends Spotify its
/// hash (the challenge), then proves it started the sign-in by sending the verifier itself.
struct PKCE {
    let verifier: String

    /// 64 random letters and digits, within the 43 to 128 Spotify allows.
    init() {
        let characters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")
        var generator = SystemRandomNumberGenerator()
        verifier = String((0..<64).map { _ in characters.randomElement(using: &generator) ?? "A" })
    }

    init(verifier: String) {
        self.verifier = verifier
    }

    /// The verifier's SHA-256, in base64 made safe for URLs and without padding.
    var challenge: String {
        Data(SHA256.hash(data: Data(verifier.utf8))).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

/// Spotify's Web API (February 2026 endpoints), signed in through the shared Verso app with
/// PKCE (ADR 0002). Requests, waiting and the clock are passed in so tests can stand in for them.
final class SpotifyWebAPI: Spotify {
    typealias Send = (URLRequest) async throws -> (Data, URLResponse)

    /// Public by design with PKCE. Amber never uses the app's Client secret.
    static let clientID = "6a1792e23f7a48c8accf88c6d4991909"
    static let redirectURI = "com.calvinverso.amber://callback"
    static let callbackScheme = "com.calvinverso.amber"
    /// Read-only: private playlists, and the shared ones I collaborate on.
    static let scopes = "playlist-read-private playlist-read-collaborative"

    private let store: any TokenStore
    private let send: Send
    private let sleep: (Duration) async throws -> Void
    private let now: () -> Date
    private var tokens: SpotifyTokens?

    init(store: any TokenStore,
         send: @escaping Send = { try await URLSession.shared.data(for: $0) },
         sleep: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
         now: @escaping () -> Date = { .now }) {
        self.store = store
        self.send = send
        self.sleep = sleep
        self.now = now
        tokens = store.load()
    }

    var isSignedIn: Bool { tokens != nil }

    // MARK: Signing in

    func signIn(authenticate: (URL) async throws -> URL) async throws {
        let pkce = PKCE()
        let state = UUID().uuidString
        var authorize = URLComponents()
        authorize.scheme = "https"
        authorize.host = "accounts.spotify.com"
        authorize.path = "/authorize"
        authorize.queryItems = [
            URLQueryItem(name: "client_id", value: Self.clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: Self.redirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: pkce.challenge),
            URLQueryItem(name: "scope", value: Self.scopes),
            URLQueryItem(name: "state", value: state),
        ]
        guard let authorizeURL = authorize.url else { throw SpotifyError.failed }

        let callback = try await authenticate(authorizeURL)
        let query = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? { query.first { $0.name == name }?.value }
        // Tapping Cancel on Spotify's page comes back as access_denied.
        if value("error") == "access_denied" { throw CancellationError() }
        // The state proves the reply belongs to this sign-in.
        guard value("state") == state, let code = value("code") else { throw SpotifyError.failed }

        try await requestTokens([
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": Self.redirectURI,
            "client_id": Self.clientID,
            "code_verifier": pkce.verifier,
        ])
    }

    func signOut() {
        tokens = nil
        store.clear()
    }

    /// Asks Spotify for tokens and keeps them. A refresh may not hand out a new refresh token;
    /// then the one we have stays good.
    private func requestTokens(_ form: [String: String]) async throws {
        guard let url = URL(string: "https://accounts.spotify.com/api/token") else { throw SpotifyError.failed }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var body = URLComponents()
        body.queryItems = form.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        request.httpBody = Data((body.percentEncodedQuery ?? "").utf8)

        let (data, response) = try await sendOrFail(request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        // invalid_grant is how Spotify turns down a refresh token that no longer works. Anything
        // else might pass, so the sign-in is kept.
        if status == 400, (try? JSONDecoder().decode(TokenError.self, from: data))?.error == "invalid_grant" {
            signOut()
            throw SpotifyError.signedOut
        }
        guard status == 200, let reply = try? JSONDecoder().decode(TokenReply.self, from: data),
              let refreshToken = reply.refresh_token ?? tokens?.refreshToken
        else { throw SpotifyError.failed }

        let tokens = SpotifyTokens(accessToken: reply.access_token, refreshToken: refreshToken,
                                   expiresAt: now().addingTimeInterval(reply.expires_in))
        self.tokens = tokens
        store.save(tokens)
    }

    /// A working access token, refreshed first if it has run out or is about to.
    private func accessToken(forceRefresh: Bool = false) async throws -> String {
        guard let tokens else { throw SpotifyError.signedOut }
        if forceRefresh || tokens.expiresAt <= now().addingTimeInterval(60) {
            try await requestTokens([
                "grant_type": "refresh_token",
                "refresh_token": tokens.refreshToken,
                "client_id": Self.clientID,
            ])
        }
        guard let accessToken = self.tokens?.accessToken else { throw SpotifyError.signedOut }
        return accessToken
    }

    // MARK: Reading

    func me() async throws -> SpotifyProfile {
        let me: ProfileJSON = try await get(endpoint("me"), refused: .notAllowed)
        return SpotifyProfile(id: me.id, name: me.display_name ?? "", imageURL: ImageJSON.biggest(me.images))
    }

    func playlists() async throws -> [Playlist] {
        let pages: [PlaylistJSON] = try await allPages(from: endpoint("me/playlists"), refused: .notAllowed)
        return pages.map { playlist in
            Playlist(id: playlist.id, name: playlist.name, artworkURL: ImageJSON.biggest(playlist.images),
                     link: playlist.external_urls?.spotify)
        }
    }

    func songs(inPlaylist id: String) async throws -> [Song] {
        let entries: [PlaylistEntryJSON] = try await allPages(from: endpoint("playlists/\(id)/items"),
                                                              refused: .playlistRefused)
        // Very old entries can lack who added them or when; they can't count for anyone.
        return entries.compactMap { entry in
            guard let addedBy = entry.added_by?.id, let addedAt = entry.added_at else { return nil }
            return Song(addedBy: addedBy, addedAt: addedAt, title: entry.item?.name ?? "",
                        artist: (entry.item?.artists ?? []).map(\.name).joined(separator: ", "),
                        artworkURL: ImageJSON.biggest(entry.item?.album?.images),
                        link: entry.item?.external_urls?.spotify)
        }
    }

    /// An API address, asking for the biggest page Spotify allows (50) where it pages.
    private func endpoint(_ path: String) throws -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.spotify.com"
        components.path = "/v1/" + path
        if path != "me" {
            components.queryItems = [URLQueryItem(name: "limit", value: "50")]
        }
        guard let url = components.url else { throw SpotifyError.failed }
        return url
    }

    private func allPages<Item: Decodable>(from url: URL, refused: SpotifyError) async throws -> [Item] {
        var items: [Item] = []
        var next: URL? = url
        while let page = next {
            let result: PageJSON<Item> = try await get(page, refused: refused)
            items += result.items
            next = result.next
        }
        return items
    }

    /// GETs `url` as me. Rate limits wait as long as Spotify asks and try again, quietly; a
    /// token Spotify turns down is refreshed once, and forgotten if it's turned down again.
    /// `refused` is what a 403 means for this request.
    private func get<Result: Decodable>(_ url: URL, refused: SpotifyError) async throws -> Result {
        var refreshed = false
        var rateLimits = 0
        while true {
            var request = URLRequest(url: url)
            request.setValue("Bearer \(try await accessToken())", forHTTPHeaderField: "Authorization")
            let (data, response) = try await sendOrFail(request)
            let http = response as? HTTPURLResponse
            switch http?.statusCode ?? 0 {
            case 200:
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                do {
                    return try decoder.decode(Result.self, from: data)
                } catch {
                    throw SpotifyError.failed
                }
            case 401 where !refreshed:
                refreshed = true
                _ = try await accessToken(forceRefresh: true)
            case 401:
                signOut()
                throw SpotifyError.signedOut
            case 403:
                throw refused
            case 429 where rateLimits < 5:
                rateLimits += 1
                let seconds = http?.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init) ?? 1
                try await sleep(.seconds(max(1, seconds)))
            default:
                throw SpotifyError.failed
            }
        }
    }

    /// Sends a request; no internet and the like become `SpotifyError.failed`.
    private func sendOrFail(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await send(request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw SpotifyError.failed
        }
    }
}

// MARK: - Spotify's JSON

// Named exactly as Spotify names them, so they decode without key mapping.

private struct TokenError: Decodable {
    let error: String
}

private struct TokenReply: Decodable {
    let access_token: String
    let expires_in: TimeInterval
    let refresh_token: String?
}

private struct PageJSON<Item: Decodable>: Decodable {
    let items: [Item]
    let next: URL?
}

private struct ImageJSON: Decodable {
    let url: URL
    let width: Int?

    /// The widest image; Spotify serves the same picture in a few sizes.
    static func biggest(_ images: [ImageJSON]?) -> URL? {
        images?.max { ($0.width ?? 0) < ($1.width ?? 0) }?.url
    }
}

private struct LinksJSON: Decodable {
    let spotify: URL?
}

private struct ProfileJSON: Decodable {
    let id: String
    let display_name: String?
    let images: [ImageJSON]?
}

private struct PlaylistJSON: Decodable {
    let id: String
    let name: String
    let images: [ImageJSON]?
    let external_urls: LinksJSON?
}

/// One entry in a playlist, which Spotify calls an item.
private struct PlaylistEntryJSON: Decodable {
    struct AddedBy: Decodable {
        let id: String
    }

    struct SongJSON: Decodable {
        struct Artist: Decodable {
            let name: String
        }

        struct Album: Decodable {
            let images: [ImageJSON]?
        }

        let name: String?
        let artists: [Artist]?
        let album: Album?
        let external_urls: LinksJSON?
    }

    let added_at: Date?
    let added_by: AddedBy?
    /// What was added, a song or a podcast episode; `null` once it's gone from Spotify.
    let item: SongJSON?
}
