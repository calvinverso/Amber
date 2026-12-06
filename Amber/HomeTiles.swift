import SwiftUI

/// This month's Month Playlist: its name, its Completion and how far into the month it is.
struct MonthTile: View {
    let summary: MonthSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("This month")
                .font(.subheadline.weight(.semibold))
            // A step below the large title, so the playlist doesn't outshine "Amber" above it.
            Text(verbatim: summary.monthPlaylist.playlist.name)
                .font(.title.bold())
            CompletionText(completion: summary.tally.completion)
                .font(.title2.bold())
            ProgressView(value: summary.tally.completion)
                .accessibilityHidden(true)
            Text("^[\(summary.tally.expectedDays) day](inflect: true) so far")
                .font(.subheadline)
        }
        .amberTile()
        .accessibilityElement(children: .combine)
    }
}

/// A Completion as a whole percentage. VoiceOver hears "92% complete": on screen the bar or the
/// card around it says what the number is, but a bare "92%" read aloud doesn't.
struct CompletionText: View {
    let completion: Double

    var body: some View {
        Text(completion, format: .percent.precision(.fractionLength(0)))
            .accessibilityLabel(Text("\(completion, format: .percent.precision(.fractionLength(0))) complete"))
    }
}

/// One Person this month: Today's Song first, then their Songs and how many they're Missing.
struct PersonTile: View {
    let name: String
    /// Their Spotify profile photo; only mine, since Spotify doesn't share the other Person's.
    var imageURL: URL? = nil
    let tally: PersonTally

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                PersonBadge(name: name, imageURL: imageURL)
                Text(verbatim: name)
                    .font(.title3.bold())
            }
            TodaysSongRow(song: tally.todaysSong, extraSongs: tally.extraSongs)
            Group {
                if tally.missing > 0 {
                    Text("^[\(tally.songCount) song](inflect: true) added · \(tally.missing) missing")
                } else {
                    Text("^[\(tally.songCount) song](inflect: true) added · up to date")
                }
            }
            .font(.subheadline)
        }
        .amberTile()
        .accessibilityElement(children: .combine)
    }
}

/// A Person's Spotify profile photo in a circle, or their initial in a red one: Spotify doesn't
/// share the other Person's picture.
struct PersonBadge: View {
    let name: String
    var imageURL: URL? = nil

    /// Grows with the text size, like the name beside it.
    @ScaledMetric(relativeTo: .title3) private var size = 36.0

    var body: some View {
        Group {
            if let imageURL {
                AsyncImage(url: imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    initial
                }
            } else {
                initial
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
    }

    private var initial: some View {
        Circle()
            .fill(LinearGradient.amberFlame)
            .overlay {
                Text(verbatim: name.first.map { String($0).uppercased() } ?? "")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
    }
}

/// Today's Song with its cover, or a note that there isn't one yet.
struct TodaysSongRow: View {
    let song: Song?
    let extraSongs: Int

    /// Grows with the text size, like the title beside it.
    @ScaledMetric(relativeTo: .body) private var artworkSize = 64.0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // At accessibility sizes the cover sits above the title: beside it, the grown cover
        // squeezes the title to a word per line.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Artwork(url: song?.artworkURL)
                .frame(width: artworkSize, height: artworkSize)
            VStack(alignment: .leading, spacing: 2) {
                if let song {
                    Text(verbatim: song.title)
                        .font(.body.weight(.semibold))
                        // On screen the "Songs of the Day" heading says what this is; VoiceOver
                        // reads the card on its own, so it says it here.
                        .accessibilityLabel(Text("Song of the day, \(song.title)"))
                    Text(verbatim: song.artist)
                        .font(.subheadline)
                    if extraSongs > 0 {
                        Text("+\(extraSongs) more today")
                            .font(.subheadline)
                    }
                } else {
                    Text("No song yet today")
                        .font(.body.weight(.semibold))
                }
            }
            // No line limit: Spotify asks that titles can be read in full.
        }
    }
}

/// Artwork as Spotify serves it, for a Song or a playlist: never cropped, covered or blurred,
/// with Spotify's 4-point corners. Without artwork, an amber placeholder with a symbol.
struct Artwork: View {
    let url: URL?
    var symbol = "music.note"

    var body: some View {
        Group {
            if let url {
                AsyncImage(url: url) { image in
                    // A cover that isn't square (playlists can have any photo) is fitted, not
                    // cropped, and centered in the space a square one takes, so every cover
                    // takes the same room and the text below lines up.
                    image.resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(.rect(cornerRadius: 4))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } placeholder: {
                    placeholder
                        .clipShape(.rect(cornerRadius: 4))
                }
            } else {
                placeholder
                    .clipShape(.rect(cornerRadius: 4))
            }
        }
        .accessibilityHidden(true)
    }

    private var placeholder: some View {
        LinearGradient.amberFlame
            .overlay {
                // The symbol is a share of the square, so a big cover gets a big symbol.
                GeometryReader { proxy in
                    Image(systemName: symbol)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(.white)
                        .padding(proxy.size.width * 0.3)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                }
            }
    }
}

/// The Streak, or "Broken". Each Person's Days Since is left off so the tile stays the size of
/// the others; where to show it is still open.
struct StreakTile: View {
    let activity: Activity

    var body: some View {
        StatTile(title: Text("Current Streak")) {
            AmberFlame()
        } value: {
            if activity.streak > 0 {
                Text("^[\(activity.streak) day](inflect: true)")
            } else {
                Text("Broken")
            }
        }
    }
}

/// One number on Home, laid out like the Health app's summaries: an icon, then what it
/// counts in gray above the value.
struct StatTile<Icon: View, Value: View>: View {
    let title: Text
    @ViewBuilder let icon: Icon
    @ViewBuilder let value: Value

    /// Grows with the text size, like the value beside it.
    @ScaledMetric(relativeTo: .title3) private var iconSize = 32.0
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // At accessibility sizes the icon sits above the text, so the text gets the full width.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        layout {
            icon
                .frame(width: iconSize, height: iconSize)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                title
                    .font(.subheadline)
                    // Gray in light mode, like Health; not `.secondary`, which goes dull on glass.
                    // In dark mode the glass turns red and any gray falls below 4.5:1 on it, so
                    // the title stays white and only its size and weight set it below the value.
                    .foregroundStyle(colorScheme == .dark ? Color.primary : Color.primary.opacity(0.6))
                value
                    .font(.title3.bold())
            }
        }
        .amberTile()
        .accessibilityElement(children: .combine)
    }
}

/// A Stat Tile's icon: an SF Symbol in the flame's colors.
struct StatSymbol: View {
    let name: String

    var body: some View {
        Image(systemName: name)
            .resizable()
            .scaledToFit()
            .amberGlyph()
    }
}

/// The app icon's flame with the heart inside, without its white tile.
struct AmberFlame: View {
    var body: some View {
        ZStack {
            Image(.flame)
                .resizable()
                .amberGlyph()
            Image(.heart)
                .resizable()
                .amberGlyph(inner: true)
        }
        .scaledToFit()
        // The shapes come from the icon's 1024-point canvas, where the flame is only 740 points
        // tall. Scaling by the difference makes it fill its frame like an SF Symbol does; the
        // flame is centered on the canvas, so it stays centered.
        .scaleEffect(1024.0 / 740.0)
    }
}

/// Colors a small mark on a tile with the icon's flame gradient, or the heart's pink for the
/// part inside it. In dark mode they swap: the tiles turn red there, and a red mark on them
/// all but disappears, so the pink goes outside.
private struct AmberGlyph: ViewModifier {
    let inner: Bool
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let usesFlame = (colorScheme == .dark) == inner
        content.foregroundStyle(usesFlame
            ? AnyShapeStyle(LinearGradient.amberFlame)
            : AnyShapeStyle(Color.amberHeart))
    }
}

extension View {
    /// See `AmberGlyph`. `inner` is for the part drawn inside another mark, like the heart.
    func amberGlyph(inner: Bool = false) -> some View {
        modifier(AmberGlyph(inner: inner))
    }
}

/// The title of a group of Home tiles, so each group reads as its own section.
struct SectionHeading: View {
    let title: LocalizedStringKey
    /// True when the heading opens a screen of its own.
    var showsChevron = false

    init(_ title: LocalizedStringKey, showsChevron: Bool = false) {
        self.title = title
        self.showsChevron = showsChevron
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .accessibilityHidden(true)
            }
        }
        .font(.title2.bold())
        .accessibilityAddTraits(.isHeader)
        .padding(.top, 8)
    }
}

/// The latest Month Playlists before this one, newest first, as small covers. Opens the full grid.
struct PastPlaylistsTile: View {
    let months: [MonthSummary]

    /// Grows with the text size, so large text gets fewer, wider columns.
    @ScaledMetric(relativeTo: .subheadline) private var minimumColumnWidth = 110.0

    /// Six fill the grid evenly in two or three columns: all six, or five and a count of the rest.
    private var shown: ArraySlice<MonthSummary> {
        months.prefix(months.count > 6 ? 5 : 6)
    }

    private var remaining: Int {
        months.count - shown.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if months.isEmpty {
                Text("Your earlier months show up here.")
                    .font(.subheadline)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumColumnWidth), spacing: 12, alignment: .top)],
                          alignment: .leading, spacing: 12) {
                    ForEach(shown) { month in
                        VStack(alignment: .leading, spacing: 4) {
                            Artwork(url: month.monthPlaylist.playlist.artworkURL, symbol: "music.note.list")
                                .aspectRatio(1, contentMode: .fit)
                            Text(verbatim: month.monthPlaylist.playlist.name)
                                .font(.subheadline.weight(.semibold))
                            CompletionText(completion: month.tally.completion)
                                .font(.subheadline)
                                .monospacedDigit()
                        }
                    }
                    if remaining > 0 {
                        // The rest, as a count where the sixth cover would be: a quiet circle, so
                        // it doesn't compete with the covers.
                        // Half as wide as a cover, centered in the space one takes.
                        Color.clear
                            .aspectRatio(1, contentMode: .fit)
                            .overlay {
                                GeometryReader { proxy in
                                    Circle()
                                        .fill(Color.primary.opacity(0.08))
                                        .overlay {
                                            Text("+\(remaining)")
                                                .font(.title2.bold())
                                        }
                                        .frame(width: proxy.size.width / 2, height: proxy.size.width / 2)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                }
                            }
                    }
                }
            }
        }
        .amberTile()
        .accessibilityElement(children: .combine)
    }
}

/// Shown while this month has no Month Playlist yet: how to make one, and Spotify.
struct NoPlaylistTile: View {
    let example: String
    let openSpotify: () -> Void

    /// See `SpotifyLinkText`.
    @AppStorage(OpenURLAction.spotifyIsMissingKey) private var spotifyIsMissing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("No playlist yet")
                .font(.title2.bold())
            Text("Make this month's playlist in Spotify and name it like \(example). Amber finds it by its name.")
                .font(.subheadline)
            if spotifyIsMissing {
                AmberActionButton("Get Spotify Free") {
                    openSpotify()
                }
            } else {
                AmberActionButton("Open Spotify") {
                    openSpotify()
                }
            }
        }
        .amberTile()
    }
}

/// Credits Spotify for the songs and covers with its full logo, as Spotify requires, and
/// links back to it.
struct SpotifyAttribution: View {
    @Environment(\.openURL) private var openURL
    /// At least 70 points wide, as Spotify asks; grows with the text size.
    @ScaledMetric(relativeTo: .footnote) private var logoHeight = 24.0

    var body: some View {
        Button {
            openURL.openSpotify()
        } label: {
            VStack(spacing: 8) {
                // Black on light, white on dark: Spotify's green logo is only for black or white.
                Image(.spotifyLogo)
                    .resizable()
                    .scaledToFit()
                    .frame(height: logoHeight)
                    .accessibilityHidden(true)
                SpotifyLinkText()
                    .font(.footnote.weight(.semibold))
            }
            // Clear space of half the logo's height on every side.
            .padding(logoHeight / 2)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }
}

/// The words on a link to Spotify, as Spotify requires: "Open Spotify" when the app is there,
/// "Get Spotify Free" when it isn't. Whether it's there is only learned by trying to open it
/// (iOS 27 deprecates checking first), so it starts as "Open Spotify" and is kept in
/// `spotifyIsMissing`.
struct SpotifyLinkText: View {
    @AppStorage(OpenURLAction.spotifyIsMissingKey) private var spotifyIsMissing = false

    var body: some View {
        if spotifyIsMissing {
            Text("Get Spotify Free")
        } else {
            Text("Open Spotify")
        }
    }
}

extension OpenURLAction {
    static let spotifyIsMissingKey = "spotifyIsMissing"

    /// Opens the Spotify app, or Spotify in the App Store if the app isn't installed, and
    /// remembers which, so links read "Open Spotify" or "Get Spotify Free".
    func openSpotify() {
        guard let app = URL(string: "spotify:"),
              let appStore = URL(string: "https://apps.apple.com/app/id324684580") else { return }
        callAsFunction(app) { opened in
            UserDefaults.standard.set(!opened, forKey: Self.spotifyIsMissingKey)
            if !opened { callAsFunction(appStore) }
        }
    }
}

/// Opens a Song or playlist in Spotify when tapped: Amber is a tracker, Spotify plays.
/// Its spotify.com link opens the Spotify app when it's installed.
private struct OpensInSpotify: ViewModifier {
    let link: URL?
    @Environment(\.openURL) private var openURL

    @ViewBuilder
    func body(content: Content) -> some View {
        if let link {
            Button {
                openURL(link)
            } label: {
                content
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Opens in Spotify"))
        } else {
            content
        }
    }
}

extension View {
    /// See `OpensInSpotify`. Without a link, nothing happens on tap.
    func opensInSpotify(_ link: URL?) -> some View {
        modifier(OpensInSpotify(link: link))
    }
}

/// Why the last fetch from Spotify didn't work, with Try Again.
struct LoadErrorTile: View {
    let error: AmberModel.LoadError
    let tryAgain: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch error {
            case .notCollaborator(let playlists):
                Text("You're not a collaborator on this playlist yet")
                    .font(.title3.bold())
                // Names which, so a month that counts as empty here isn't a mystery.
                Text("Spotify won't share \(playlists.formatted(.list(type: .and))) with you. Ask your listening partner to invite you, then try again.")
                    .font(.subheadline)
            case .notAllowed:
                Text("Your Spotify account can't use Amber yet")
                    .font(.title3.bold())
                Text("Ask whoever set up Amber to add your account to its Spotify app, then try again.")
                    .font(.subheadline)
            case .failed:
                Text("Couldn't reach Spotify")
                    .font(.title3.bold())
                Text("Check your connection, then try again.")
                    .font(.subheadline)
            }
            AmberActionButton("Try Again") {
                tryAgain()
            }
        }
        .amberTile()
    }
}

extension View {
    /// A Home tile: an Amber card that fills the height its row gives it, so tiles side by
    /// side line up.
    func amberTile() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .amberCard()
    }
}
