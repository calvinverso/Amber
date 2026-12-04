import SwiftUI

/// Every Month Playlist, newest first, with how each Person did in it.
struct PastPlaylistsView: View {
    let months: [MonthSummary]
    let name: (String) -> String

    var body: some View {
        ScrollView {
            // As many columns as fit, so it reads as a grid when unfolded and a list when folded.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 16)], spacing: 16) {
                ForEach(months) { month in
                    MonthCell(month: month, name: name)
                }
            }
            .frame(maxWidth: 720)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Past playlists")
        .background { AmberBackground() }
    }
}

/// One Month Playlist in the grid: its cover on top, then its name, its Completion, and each
/// Person's result.
private struct MonthCell: View {
    let month: MonthSummary
    let name: (String) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Artwork(url: month.monthPlaylist.playlist.artworkURL, symbol: "music.note.list")
                .aspectRatio(1, contentMode: .fit)
                .padding(.bottom, 4)
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: month.monthPlaylist.playlist.name)
                    .font(.title3.bold())
                Spacer()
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
        PastPlaylistsView(months: model.overview?.months ?? []) { id in
            model.name(for: id)
        }
    }
}
