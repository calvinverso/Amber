import Foundation

/// How recently a Person added a Song, across every Month Playlist.
struct PersonActivity: Hashable, Sendable {
    let person: String
    /// Days since this Person's latest Song, or `nil` if they never added one.
    let daysSince: Int?
}

/// The Streak and each Person's Days Since, from the Songs in every Month Playlist.
struct Activity: Hashable, Sendable {
    /// Days in a row on which both People added a Song. Today counts once both have added;
    /// until then the Streak runs through yesterday, so it doesn't reset every morning.
    let streak: Int
    /// The most days in a row both People ever added a Song, the running Streak included.
    let longestStreak: Int
    let people: [PersonActivity]

    init(songs: [Song], people: [String], now: Date, calendar: Calendar) {
        // The calendar days (as their first instant) on which each Person added a Song.
        let daysAdded = people.map { person in
            Set(songs.filter { $0.addedBy == person }.map { calendar.startOfDay(for: $0.addedAt) })
        }
        let bothAdded = daysAdded.dropFirst().reduce(daysAdded.first ?? []) { $0.intersection($1) }

        let today = calendar.startOfDay(for: now)
        var day: Date? = bothAdded.contains(today) ? today : calendar.date(byAdding: .day, value: -1, to: today)
        var streak = 0
        while let current = day, bothAdded.contains(current) {
            streak += 1
            day = calendar.date(byAdding: .day, value: -1, to: current)
        }
        self.streak = streak
        longestStreak = Self.longestRun(in: bothAdded, calendar: calendar)
        self.people = zip(people, daysAdded).map { person, days in
            let daysSince = days.max().flatMap { calendar.dateComponents([.day], from: $0, to: today).day }
            return PersonActivity(person: person, daysSince: daysSince)
        }
    }

    /// The most consecutive calendar days in `days` (each the first instant of its day).
    private static func longestRun(in days: Set<Date>, calendar: Calendar) -> Int {
        var longest = 0
        var run = 0
        var previous: Date?
        for day in days.sorted() {
            let followsPrevious = previous.flatMap { calendar.date(byAdding: .day, value: 1, to: $0) } == day
            run = followsPrevious ? run + 1 : 1
            longest = max(longest, run)
            previous = day
        }
        return longest
    }
}
