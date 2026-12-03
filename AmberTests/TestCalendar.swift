import Foundation

/// The calendar every test runs on, so "today" never depends on the Mac running the tests.
enum TestCalendar {
    static let mexicoCity: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Mexico_City")!
        return calendar
    }()
}

extension Calendar {
    /// A fixed moment for tests, like `date(2026, 12, 10, hour: 9)`. Noon unless `hour` is given.
    func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0) -> Date {
        date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
}
