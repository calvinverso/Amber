import SwiftUI

/// Home: this month's playlist, the two People and the Streak, in one scrolling bento.
struct HomeView: View {
    let model: AmberModel

    @Environment(\.openURL) private var openURL
    /// Ties the past playlists tile to the grid it zooms into.
    @Namespace private var zoom
    @State private var isShowingSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                if let overview = model.overview {
                    bento(overview)
                        .frame(maxWidth: 720)
                        .padding()
                        .frame(maxWidth: .infinity)
                }
            }
            // The large title shrinks into the bar as Home scrolls.
            .navigationTitle("Amber")
            .navigationBarTitleDisplayMode(.large)
            .background { AmberBackground() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") {
                        isShowingSettings = true
                    }
                }
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView(model: model)
            }
        }
    }

    private func bento(_ overview: Overview) -> some View {
        let current = overview.currentMonth
        let past = overview.months.filter { $0.id != current?.id }
        return VStack(spacing: 16) {
            if let current {
                MonthTile(summary: current)
                // Side by side when they fit, stacked on narrow screens and at large text sizes.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 16) { personTiles(current) }
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(spacing: 16) { personTiles(current) }
                }
            } else {
                NoPlaylistTile(example: thisMonthsLabel) {
                    openSpotify()
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 16) { streakAndPast(overview, past: past) }
                    .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 16) { streakAndPast(overview, past: past) }
            }
        }
    }

    @ViewBuilder
    private func personTiles(_ current: MonthSummary) -> some View {
        ForEach(current.tally.people, id: \.person) { tally in
            PersonTile(name: model.name(for: tally.person), tally: tally)
        }
    }

    @ViewBuilder
    private func streakAndPast(_ overview: Overview, past: [MonthSummary]) -> some View {
        StreakTile(activity: overview.activity) { id in
            model.name(for: id)
        }
        // Tapping the tile zooms it open into the full grid; back shrinks the grid into it.
        NavigationLink {
            PastPlaylistsView(months: overview.months) { id in
                model.name(for: id)
            }
            .navigationTransition(.zoom(sourceID: "pastPlaylists", in: zoom))
        } label: {
            PastPlaylistsTile(months: past)
        }
        .buttonStyle(.plain)
        .matchedTransitionSource(id: "pastPlaylists", in: zoom)
    }

    /// This month's Month Label, as an example of what to name the playlist. Joined with a
    /// non-breaking space so the example never splits across two lines.
    private var thisMonthsLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM ''yy"
        let label = formatter.string(from: .now).uppercased() + "🔥"
        return label.replacingOccurrences(of: " ", with: "\u{00A0}")
    }

    /// Opens the Spotify app, or Spotify on the web if the app isn't installed.
    private func openSpotify() {
        guard let app = URL(string: "spotify:"), let web = URL(string: "https://open.spotify.com") else { return }
        openURL(app) { opened in
            if !opened { openURL(web) }
        }
    }
}

#Preview("This month") {
    let model = AmberModel(defaults: UserDefaults(suiteName: "HomePreview")!)
    model.signIn()
    model.saveOtherPersonName("Your baby")
    return HomeView(model: model)
}

#Preview("No playlist yet") {
    let model = AmberModel(defaults: UserDefaults(suiteName: "HomePreview")!, includesThisMonth: false)
    model.signIn()
    model.saveOtherPersonName("Your baby")
    return HomeView(model: model)
}
