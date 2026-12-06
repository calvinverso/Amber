import SwiftUI

/// Every Month Playlist, newest first, with how each Person did in it.
struct PastPlaylistsView: View {
    let months: [MonthSummary]
    /// This month's Month Playlist, labeled so it doesn't read as a past one.
    let currentMonthID: MonthSummary.ID?
    let name: (String) -> String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Two columns on a normal iPhone, more when unfolded, and one at accessibility text sizes.
    /// The width doesn't grow with the text below those sizes, so the grid keeps two columns
    /// on an iPhone up to the largest standard size.
    private var columns: [GridItem] {
        dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.adaptive(minimum: 150), spacing: 16)]
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(months) { month in
                    MonthCell(month: month, isCurrent: month.id == currentMonthID, name: name)
                }
            }
            .frame(maxWidth: 720)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Past Playlists")
        .background { AmberBackground() }
    }
}

/// One Month Playlist in the grid: its cover on top, then its name, its Completion, and each
/// Person's result.
private struct MonthCell: View {
    let month: MonthSummary
    let isCurrent: Bool
    let name: (String) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Artwork(url: month.monthPlaylist.playlist.artworkURL, symbol: "music.note.list")
                .aspectRatio(1, contentMode: .fit)
                .padding(.bottom, 4)
            // Stacked rather than side by side: two columns leave no room for both on one line.
            VStack(alignment: .leading, spacing: 2) {
                if isCurrent {
                    Text("This month")
                        .font(.subheadline.weight(.semibold))
                }
                Text(verbatim: month.monthPlaylist.playlist.name)
                    .font(.title3.bold())
                CompletionText(completion: month.tally.completion)
                    .font(.headline)
                    .monospacedDigit()
            }
            ForEach(month.tally.people, id: \.person) { person in
                // Name and result on one line when they fit; on two at large text sizes, so
                // neither word breaks in the middle.
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Text(verbatim: name(person.person))
                        Spacer()
                        result(of: person)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: name(person.person))
                        result(of: person)
                    }
                }
                .font(.subheadline)
            }
        }
        .amberTile()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func result(of person: PersonTally) -> some View {
        if person.missing == 0 {
            Text("Complete")
        } else {
            Text("\(person.missing) missing")
        }
    }
}

#Preview {
    let model = AmberModel(defaults: UserDefaults(suiteName: "HomePreview")!)
    model.signIn()
    model.saveOtherPersonName("Your baby")
    return NavigationStack {
        PastPlaylistsView(months: model.overview?.months ?? [],
                          currentMonthID: model.overview?.currentMonth?.id) { id in
            model.name(for: id)
        }
    }
}
