import Foundation
import Observation

/// One of the two People as the screens show them.
struct Person: Hashable, Identifiable {
    /// Their Spotify user ID, which Songs' `addedBy` points to.
    let id: String
    let name: String
}

/// What the app is showing and the data behind it. Runs on `SampleData` until Amber
/// connects to Spotify; the screens only ever talk to this.
@Observable
final class AmberModel {
    enum Screen {
        case welcome, namePrompt, home
    }

    private(set) var screen: Screen = .welcome
    private(set) var me: Person?
    private(set) var overview: Overview?

    /// The other Person's name. Spotify no longer shares other people's profiles, so it's
    /// typed once on each phone and kept on it.
    /// Set through `saveOtherPersonName(_:)`, which trims it.
    private(set) var otherPersonName: String {
        didSet { defaults.set(otherPersonName, forKey: Self.otherPersonNameKey) }
    }

    private var otherPersonID: String?
    private var sample: SampleData?
    private let defaults: UserDefaults
    private let calendar: Calendar
    private let includesThisMonth: Bool

    private static let otherPersonNameKey = "otherPersonName"

    init(defaults: UserDefaults = .standard, calendar: Calendar = .current, includesThisMonth: Bool = true) {
        self.defaults = defaults
        self.calendar = calendar
        self.includesThisMonth = includesThisMonth
        otherPersonName = defaults.string(forKey: Self.otherPersonNameKey) ?? ""
    }

    /// Me first, then the other Person.
    var people: [Person] {
        guard let me, let otherPersonID else { return [] }
        return [me, Person(id: otherPersonID, name: otherPersonName)]
    }

    func name(for personID: String) -> String {
        people.first { $0.id == personID }?.name ?? ""
    }

    func signIn() {
        let sample = SampleData(calendar: calendar, includesThisMonth: includesThisMonth)
        self.sample = sample
        me = sample.me
        otherPersonID = sample.otherPersonID
        refresh()
        screen = otherPersonName.isEmpty ? .namePrompt : .home
    }

    func saveOtherPersonName(_ name: String) {
        otherPersonName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        screen = .home
    }

    /// Works the Overview out again as of now, the way a fetch from Spotify will.
    func refresh() {
        guard let sample else { return }
        overview = Overview(playlists: sample.playlists, songs: sample.songs,
                            people: people.map(\.id), now: .now, calendar: calendar)
    }

    /// Keeps the other Person's name: it belongs to this phone, not to the sign-in.
    func signOut() {
        sample = nil
        me = nil
        otherPersonID = nil
        overview = nil
        screen = .welcome
    }
}
