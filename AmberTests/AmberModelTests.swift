import Foundation
import Testing

@Suite("Amber Model")
struct AmberModelTests {
    /// Storage of its own for each test, so nothing touches the phone's real saved name.
    let defaults = UserDefaults(suiteName: "AmberModelTests-\(UUID().uuidString)")!

    func model(includesThisMonth: Bool = true) -> AmberModel {
        AmberModel(defaults: defaults, calendar: TestCalendar.amsterdam, includesThisMonth: includesThisMonth)
    }

    @Test("Signing in without a saved name asks for it")
    func signInWithoutNameAsksForIt() {
        let model = model()
        #expect(model.screen == .welcome)

        model.signIn()

        #expect(model.screen == .namePrompt)
        #expect(model.overview != nil)
    }

    @Test("Signing in with a saved name goes straight to Home")
    func signInWithNameGoesHome() {
        model().saveOtherPersonName("Ana")
        let model = model()

        model.signIn()

        #expect(model.screen == .home)
        #expect(model.otherPersonName == "Ana")
    }

    @Test("Saving the name trims it, goes Home and keeps it for next time")
    func savingTrimsAndKeepsTheName() {
        let model = model()
        model.signIn()

        model.saveOtherPersonName("  Ana \n")

        #expect(model.screen == .home)
        #expect(model.otherPersonName == "Ana")
        #expect(self.model().otherPersonName == "Ana")
    }

    @Test("People lists me first, then the other Person by their typed name")
    func peopleListsMeFirst() {
        let model = model()
        #expect(model.people.isEmpty)

        model.signIn()
        model.saveOtherPersonName("Ana")

        #expect(model.people.map(\.name) == ["Calvin", "Ana"])
        #expect(model.name(for: model.people[1].id) == "Ana")
    }

    @Test("Signing out goes back to Welcome and keeps the other Person's name")
    func signOutKeepsTheName() {
        let model = model()
        model.signIn()
        model.saveOtherPersonName("Ana")

        model.signOut()

        #expect(model.screen == .welcome)
        #expect(model.me == nil)
        #expect(model.overview == nil)
        #expect(model.otherPersonName == "Ana")
    }

    @Test("Without this month's playlist there's no current month yet")
    func noPlaylistYet() {
        let model = model(includesThisMonth: false)

        model.signIn()

        #expect(model.overview?.currentMonth == nil)
        #expect(model.overview?.months.isEmpty == false)
    }
}
