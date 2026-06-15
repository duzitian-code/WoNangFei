import Foundation

struct HolidayAPIClient {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchCalendar(for year: Int) async throws -> HolidayCalendarService.CalendarData {
        let url = URL(string: "https://timor.tech/api/holiday/year/\(year)")!
        let (data, _) = try await session.data(from: url)
        let response = try JSONDecoder().decode(TimorResponse.self, from: data)

        var legalHolidayDates = Set<String>()
        var makeupWorkdayDates = Set<String>()

        for (dateKey, detail) in response.holiday {
            if detail.holiday {
                legalHolidayDates.insert(dateKey)
            } else {
                makeupWorkdayDates.insert(dateKey)
            }
        }

        return HolidayCalendarService.CalendarData(
            year: year,
            legalHolidayDates: legalHolidayDates,
            makeupWorkdayDates: makeupWorkdayDates
        )
    }
}

private struct TimorResponse: Decodable {
    let holiday: [String: TimorHolidayDetail]
}

private struct TimorHolidayDetail: Decodable {
    let holiday: Bool
}
