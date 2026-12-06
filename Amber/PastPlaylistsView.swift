import SwiftUI

/// Every Month Playlist, newest first, with how each Person did in it.
struct PastPlaylistsView: View {
    let months: [MonthSummary]
    /// This month's Month Playlist, labeled so it doesn't read as a past one.
    let currentMonthID: MonthSummary.ID?
    let name: (String) -> String

    /// Two columns on a normal iPhone, more when unfolded. Grows with the text size, so very
    /// large text drops to one column.
    @ScaledMetric(relativeTo: .subheadline) private var minimumColumnWidth = 150.0

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumColumnWidth), spacing: 16)], spacing: 16) {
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
                Text(month.tally.completion, format: .percent.precision(.fractionLength(0)))
                    .font(.headline)
                    .monospacedDigit()
            }
            ForEach(month.tally.people, id: \.person) { person in
                HStack {
                    Text(verbatim: name(person.person))
                    Spacer()
                    if person.missing == 0 {
                        Text("Complete")
                    } else {
                        Text("\(person.missing) missing")
                    }
                }
                .font(.subheadline)
            }
        }
        .amberTile()
        .accessibilityElement(children: .combine)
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
