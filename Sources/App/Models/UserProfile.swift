import Foundation

struct UserProfile: Codable {
    var monthlySalary: Double
    var dailyWorkHours: Double
    var region: String
    var weekdayOvertimeMultiplier: Double
    var weekendOvertimeMultiplier: Double
    var holidayOvertimeMultiplier: Double

    static let defaultRegion = "CN-Mainland"

    static func makeDefault(monthlySalary: Double, dailyWorkHours: Double) -> UserProfile {
        UserProfile(
            monthlySalary: monthlySalary,
            dailyWorkHours: dailyWorkHours,
            region: defaultRegion,
            weekdayOvertimeMultiplier: 1.5,
            weekendOvertimeMultiplier: 2.0,
            holidayOvertimeMultiplier: 3.0
        )
    }
}
