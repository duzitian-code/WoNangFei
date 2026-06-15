import Foundation

struct DailySummary: Codable, Identifiable {
    let dateKey: String
    var earnings: Double
    var lostIncome: Double
    var normalSeconds: Int
    var paidOvertimeSeconds: Int
    var unpaidOvertimeSeconds: Int

    var id: String { dateKey }

    static func empty(dateKey: String) -> DailySummary {
        DailySummary(
            dateKey: dateKey,
            earnings: 0,
            lostIncome: 0,
            normalSeconds: 0,
            paidOvertimeSeconds: 0,
            unpaidOvertimeSeconds: 0
        )
    }
}
