import Foundation
import Testing

@Suite("Month Playlist")
struct MonthPlaylistTests {
    let calendar = TestCalendar.mexicoCity

    @Test("Month Playlists come newest first, without other playlists or future months")
    func newestFirstWithoutOthersOrFuture() {
        let november = Playlist(id: "1", name: "NOV '26❤️")
        let december = Playlist(id: "2", name: "DEC '26🔥")
        let playlists = [
            Playlist(id: "0", name: "Road trip"),
            november,
            december,
            Playlist(id: "3", name: "JAN '27✨"),
        ]

        let found = MonthPlaylist.all(in: playlists, now: calendar.date(2026, 12, 10), calendar: calendar)

        #expect(found == [
            MonthPlaylist(month: Month(year: 2026, month: 12), playlist: december),
            MonthPlaylist(month: Month(year: 2026, month: 11), playlist: november),
        ])
    }
}
