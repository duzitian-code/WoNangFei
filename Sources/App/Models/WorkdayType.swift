import Foundation

enum WorkdayType {
    case standardWorkday
    case makeupWorkday
    case legalHoliday
    case weekend

    var title: String {
        switch self {
        case .standardWorkday:
            return "工作日"
        case .makeupWorkday:
            return "调休上班日"
        case .legalHoliday:
            return "法定节假日"
        case .weekend:
            return "周末"
        }
    }

    var countsTowardMonthlyBase: Bool {
        switch self {
        case .standardWorkday, .makeupWorkday:
            return true
        case .legalHoliday, .weekend:
            return false
        }
    }
}
