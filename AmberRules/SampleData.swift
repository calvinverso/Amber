import Foundation

/// Made-up playlists and Songs for previews and tests. Built around `now`, so the current
/// month always looks lived in.
struct SampleData {
    let me: Person
    let otherPersonID: String
    let playlists: [Playlist]
    /// Songs by playlist ID, the shape Spotify hands them over in.
    let songs: [String: [Song]]

    /// `includesThisMonth: false` leaves out this month's playlist, for the "No playlist yet" state.
    init(now: Date = .now, calendar: Calendar = .current, includesThisMonth: Bool = true) {
        me = Person(id: "sample-me", name: "Calvin")
        otherPersonID = "sample-other"
        let thisMonth = calendar.dateInterval(of: .month, for: now)?.start ?? now

        var playlists = [Playlist(id: "road-trip", name: "Road trip")]
        var songs: [String: [Song]] = [:]
        let emojis = ["🔥", "❤️", "🫶🏽", "✨"]
        // This month, then the three before it, each with its own story.
        for monthsAgo in 0...3 where includesThisMonth || monthsAgo > 0 {
            guard let start = calendar.date(byAdding: .month, value: -monthsAgo, to: thisMonth) else { continue }
            let id = "sample-\(monthsAgo)"
            let name = Self.monthLabel(for: start, emoji: emojis[monthsAgo], calendar: calendar)
            playlists.append(Playlist(id: id, name: name))
            songs[id] = Self.songs(monthStart: start, monthsAgo: monthsAgo, now: now, calendar: calendar,
                                   me: me.id, other: otherPersonID)
        }
        self.playlists = playlists
        self.songs = songs
    }

    /// Like `DEC '26🔥`.
    private static func monthLabel(for date: Date, emoji: String, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        // The month starts are in `calendar`'s time zone; elsewhere they can fall in the month before.
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "MMM ''yy"
        return formatter.string(from: date).uppercased() + emoji
    }

    /// Fire-themed sample titles, rotated by day. No artwork: Spotify only allows its own,
    /// served from its links, so the screens show their placeholder.
    private static let titles: [(title: String, artist: String)] = [
        ("Set Fire to the Rain", "Adele"), ("Ring of Fire", "Johnny Cash"),
        ("Light My Fire", "The Doors"), ("Firework", "Katy Perry"),
        ("I'm on Fire", "Bruce Springsteen"), ("Burn", "Ellie Goulding"),
        ("Disco Inferno", "The Trammps"), ("Girl on Fire", "Alicia Keys"),
        ("Fire", "Jimi Hendrix"), ("We Didn't Start the Fire", "Billy Joel"),
    ]

    /// This month: I'm up to date with an Extra Song today; the other Person hasn't added
    /// today yet, so the Streak still runs back through last month. Last month: both
    /// complete. Two months ago: the other Person missed three days. Three months ago: both
    /// complete.
    private static func songs(monthStart: Date, monthsAgo: Int, now: Date, calendar: Calendar,
                              me: String, other: String) -> [Song] {
        let daysInMonth = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 30
        let lastDay = monthsAgo == 0 ? calendar.component(.day, from: now) : daysInMonth

        func song(_ person: String, day: Int, hour: Int) -> Song? {
            guard let date = calendar.date(byAdding: DateComponents(day: day - 1, hour: hour), to: monthStart)
            else { return nil }
            // Each day, each hour slot and each month gets its own title.
            let pick = titles[(day * 3 + hour + monthsAgo * 7) % titles.count]
            func added(at date: Date) -> Song {
                Song(addedBy: person, addedAt: date, title: pick.title, artist: pick.artist)
            }
            // Nothing from later today: every Song from today is squeezed into the part of today
            // that has passed, keeping their order, so Today's Song is still the latest one.
            guard calendar.isDate(date, inSameDayAs: now) else { return added(at: date) }
            let startOfToday = calendar.startOfDay(for: now)
            let squeezed = startOfToday.addingTimeInterval(now.timeIntervalSince(startOfToday) * Double(hour) / 24)
            return added(at: squeezed)
        }

        var songs: [Song] = []
        for day in 1...lastDay {
            songs += [song(me, day: day, hour: 9)].compactMap { $0 }
            let otherSkips: Set<Int> = switch monthsAgo {
            case 0: [lastDay]
            case 2: [5, 12, 13]
            default: []
            }
            if !otherSkips.contains(day) {
                songs += [song(other, day: day, hour: 21)].compactMap { $0 }
            }
        }
        if monthsAgo == 0 {
            songs += [song(me, day: lastDay, hour: 8)].compactMap { $0 }
        }
        return songs
    }
}

/// Hands out `SampleData` as if it came from Spotify, already signed in. For previews.
final class SampleSpotify: Spotify {
    let sample: SampleData

    init(_ sample: SampleData = SampleData()) {
        self.sample = sample
    }

    var isSignedIn: Bool { true }
    func signIn(authenticate: (URL) async throws -> URL) async throws {}
    func signOut() {}

    func me() async throws -> SpotifyProfile {
        SpotifyProfile(id: sample.me.id, name: sample.me.name, imageURL: nil)
    }

    func playlists() async throws -> [Playlist] {
        sample.playlists
    }

    func songs(inPlaylist id: String) async throws -> [Song] {
        sample.songs[id] ?? []
    }
}

extension AmberModel {
    /// A model on Home with `SampleData` showing straight away, for previews.
    /// `includesThisMonth: false` leaves out this month's playlist, for the "No playlist yet" state.
    static func preview(includesThisMonth: Bool = true) -> AmberModel {
        let sample = SampleData(includesThisMonth: includesThisMonth)
        // Storage of its own, so previews never touch the saved name.
        let model = AmberModel(spotify: SampleSpotify(sample), defaults: UserDefaults(suiteName: "Preview") ?? .standard)
        model.show(me: sample.me, playlists: sample.playlists, songs: sample.songs)
        model.saveOtherPersonName("Your baby")
        return model
    }
}
