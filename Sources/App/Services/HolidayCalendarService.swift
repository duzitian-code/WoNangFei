import Foundation

final class HolidayCalendarService {
    struct CalendarData: Codable {
        let year: Int
        let legalHolidayDates: Set<String>
        let makeupWorkdayDates: Set<String>
    }

    private let calendar: Calendar
    private let defaults: UserDefaults
    private let apiClient: HolidayAPIClient
    private var yearData: [Int: CalendarData] = [:]

    init(
        calendar: Calendar = .current,
        defaults: UserDefaults = .standard,
        apiClient: HolidayAPIClient = HolidayAPIClient()
    ) {
        self.calendar = calendar
        self.defaults = defaults
        self.apiClient = apiClient
        loadCachedData()
    }

    func warmUp(for date: Date = Date()) async {
        let year = calendar.component(.year, from: date)
        await ensureYearLoaded(year)
    }

    func dayType(for date: Date) -> WorkdayType {
        let year = calendar.component(.year, from: date)
        let key = dateKey(for: date)

        if let data = yearData[year] {
            if data.legalHolidayDates.contains(key) {
                return .legalHoliday
            }
            if data.makeupWorkdayDates.contains(key) {
                return .makeupWorkday
            }
        }

        let weekday = calendar.component(.weekday, from: date)
        if weekday == 1 || weekday == 7 {
            return .weekend
        }
        return .standardWorkday
    }

    func monthlyWorkdayCount(for date: Date) -> Int {
        guard let range = calendar.range(of: .day, in: .month, for: date),
              let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: date)) else {
            return 0
        }

        var count = 0
        for day in range {
            guard let current = calendar.date(byAdding: .day, value: day - 1, to: startOfMonth) else {
                continue
            }
            if dayType(for: current).countsTowardMonthlyBase {
                count += 1
            }
        }
        return count
    }

    func ensureYearLoaded(_ year: Int) async {
        if yearData[year] != nil {
            return
        }

        do {
            let data = try await apiClient.fetchCalendar(for: year)
            yearData[year] = data
            persistData(data)
        } catch {
            // Keep weekend fallback if network is unavailable.
        }
    }

    private func loadCachedData() {
        guard let raw = defaults.data(forKey: "holiday_calendar_year_data"),
              let list = try? JSONDecoder().decode([CalendarData].self, from: raw) else {
            return
        }

        for item in list {
            yearData[item.year] = item
        }
    }

    private func persistData(_ data: CalendarData) {
        var list = Array(yearData.values)
        list.sort { $0.year < $1.year }
        guard let raw = try? JSONEncoder().encode(list) else {
            return
        }
        defaults.set(raw, forKey: "holiday_calendar_year_data")
    }

    private func dateKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
