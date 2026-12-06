import SwiftUI

/// Home: this month's playlist and the two People, then what they've done together, in a
/// scrolling bento.
struct HomeView: View {
    let model: AmberModel

    @Environment(\.openURL) private var openURL
    /// Ties the past playlists tile to the grid it zooms into.
    @Namespace private var zoom
    private static let pastPlaylistsZoomID = "pastPlaylists"
    @State private var isShowingSettings = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                if let overview = model.overview {
                    bento(overview, in: proxy)
                } else if model.loadError != nil {
                    // The first fetch failed: nothing to show but the error.
                    pane { loadError }
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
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

    /// One scrolling bento, or two when iPhone Duo is partially open: this month on one side of
    /// the fold, the stats and past playlists on the other. Scroll views don't split around the
    /// fold on their own, so Home reads it (the fold is a `.division` reserved region, active
    /// only while the device is partially open).
    @ViewBuilder
    private func bento(_ overview: Overview, in proxy: GeometryProxy) -> some View {
        if let fold = proxy.reservedRegions(kind: .division).first?.frame {
            if fold.height > fold.width {
                // Folded like a book: the fold runs down the middle, so the halves sit side by side.
                HStack(spacing: 0) {
                    pane { thisMonth(overview) }
                        .frame(width: fold.minX)
                    Color.clear
                        .frame(width: fold.width)
                    pane { together(overview) }
                        .frame(width: proxy.size.width - fold.maxX)
                }
            } else {
                // Folded like a laptop: the fold runs across, so the halves stack.
                VStack(spacing: 0) {
                    pane { thisMonth(overview) }
                        .frame(height: fold.minY)
                    Color.clear
                        .frame(height: fold.height)
                    pane { together(overview) }
                        .frame(height: proxy.size.height - fold.maxY)
                }
            }
        } else {
            pane {
                thisMonth(overview)
                together(overview)
            }
        }
    }

    /// A scrolling column of tiles, no wider than reads well. Pull down to fetch again.
    private func pane(@ViewBuilder content: () -> some View) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                content()
            }
            .frame(maxWidth: 720)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .refreshable {
            await model.refresh()
        }
    }

    /// Why the last fetch didn't work, if it didn't.
    @ViewBuilder
    private var loadError: some View {
        if let error = model.loadError {
            LoadErrorTile(error: error) {
                Task { await model.refresh() }
            }
        }
    }

    /// This month's Month Playlist and each Person's Today's Song.
    @ViewBuilder
    private func thisMonth(_ overview: Overview) -> some View {
        loadError
        if let current = overview.currentMonth {
            MonthTile(summary: current)
            SectionHeading("Songs of the Day")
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
    }

    /// What the two People have done together: the stats, then the past playlists.
    @ViewBuilder
    private func together(_ overview: Overview) -> some View {
        SectionHeading("Together")
        stats(overview)
        pastPlaylists(overview)
    }

    @ViewBuilder
    private func personTiles(_ current: MonthSummary) -> some View {
        ForEach(current.tally.people, id: \.person) { tally in
            PersonTile(name: model.name(for: tally.person), tally: tally)
        }
    }

    /// The Streak and the numbers that go with it: in a row when all four fit, two by two
    /// otherwise, one per row at accessibility text sizes. Never three, so the grid splits
    /// evenly at iPhone Duo's fold.
    @ViewBuilder
    private func stats(_ overview: Overview) -> some View {
        // Text size first: at accessibility sizes four can still fit in a row on a wide screen,
        // but each would be too narrow for its text.
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 16) { statTiles(overview) }
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 16) { statTiles(overview) }
                    .fixedSize(horizontal: false, vertical: true)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .top), count: 2),
                          spacing: 16) {
                    statTiles(overview)
                }
            }
        }
    }

    @ViewBuilder
    private func statTiles(_ overview: Overview) -> some View {
        StreakTile(activity: overview.activity) { id in
            model.name(for: id)
        }
        StatTile(title: Text("Longest Streak")) {
            StatSymbol(name: "trophy.fill")
        } value: {
            Text("^[\(overview.activity.longestStreak) day](inflect: true)")
        }
        StatTile(title: Text("Complete Months")) {
            StatSymbol(name: "checkmark.seal.fill")
        } value: {
            Text("\(overview.completeMonths) of \(overview.pastMonths.count)")
        }
        StatTile(title: Text("Songs Together")) {
            StatSymbol(name: "music.note.list")
        } value: {
            Text(overview.songsTogether, format: .number)
        }
    }

    @ViewBuilder
    private func pastPlaylists(_ overview: Overview) -> some View {
        // Tapping the tile zooms it open into the full grid; back shrinks the grid into it.
        NavigationLink {
            PastPlaylistsView(months: overview.months, currentMonthID: overview.currentMonth?.id) { id in
                model.name(for: id)
            }
            .navigationTransition(.zoom(sourceID: Self.pastPlaylistsZoomID, in: zoom))
        } label: {
            // The heading is part of the link, so its chevron opens the grid too.
            VStack(alignment: .leading, spacing: 16) {
                SectionHeading("Past Playlists", showsChevron: true)
                PastPlaylistsTile(months: overview.pastMonths)
                    .matchedTransitionSource(id: Self.pastPlaylistsZoomID, in: zoom)
            }
        }
        .buttonStyle(.plain)
        // Just the name: reading every cover's name and Completion makes a long button, and the
        // grid it opens says it all again.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Past Playlists"))
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("Opens all past playlists"))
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
    HomeView(model: .preview())
}

#Preview("No playlist yet") {
    HomeView(model: .preview(includesThisMonth: false))
}
