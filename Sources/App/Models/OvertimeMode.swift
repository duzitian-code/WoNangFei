import Foundation

enum OvertimeMode: Equatable {
    case none
    case paid(multiplier: Double)
    case unpaid
}
