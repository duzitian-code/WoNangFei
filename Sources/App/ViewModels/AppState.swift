import Foundation
import Combine

@MainActor
final class AppState: ObservableObject {
    @Published var profile: UserProfile?
    @Published var isWorking = false
    @Published var overtimeMode: OvertimeMode = .none
    @Published var status: WorkStatus = .idle
    @Published var warningMessage: String?

    @Published var currentPerSecond: Double = 0
    @Published var todayEarnings: Double = 0
    @Published var invalidOvertimeSeconds: Int = 0
    @Published var todayNormalSeconds: Int = 0
    @Published var todayPaidOvertimeSeconds: Int = 0
    @Published var todayUnpaidOvertimeSeconds: Int = 0
    @Published var todayLostIncome: Double = 0

    private let calendarService = HolidayCalendarService()
    private let notificationService = NotificationService()
    private let defaults = UserDefaults.standard
    private var timerCancellable: AnyCancellable?

    private var currentDayKey: String
    private var workedSecondsToday: Int = 0
    private var summaries: [String: DailySummary] = [:]
    private var lastStatus: WorkStatus = .idle

    init() {
        self.currentDayKey = Self.dayKey(for: Date())
        loadProfile()
        loadSummaries()
        startTimer()

        Task {
            await warmUpCalendar()
        }
        notificationService.requestPermissionIfNeeded()
    }

    func saveProfile(monthlySalary: Double, dailyWorkHours: Double) {
        let safeSalary = max(monthlySalary, 0)
        let safeHours = max(dailyWorkHours, 0.5)
        profile = UserProfile.makeDefault(monthlySalary: safeSalary, dailyWorkHours: safeHours)
        persistProfile()
    }

    func updateProfile(
        monthlySalary: Double,
        dailyWorkHours: Double,
        weekdayOvertimeMultiplier: Double,
        weekendOvertimeMultiplier: Double,
        holidayOvertimeMultiplier: Double
    ) {
        guard var profile else { return }
        profile.monthlySalary = max(monthlySalary, 0)
        profile.dailyWorkHours = max(dailyWorkHours, 0.5)
        profile.weekdayOvertimeMultiplier = max(weekdayOvertimeMultiplier, 1.0)
        profile.weekendOvertimeMultiplier = max(weekendOvertimeMultiplier, 1.0)
        profile.holidayOvertimeMultiplier = max(holidayOvertimeMultiplier, 1.0)
        self.profile = profile
        persistProfile()
    }

    func startWorking() {
        isWorking = true
    }

    func stopWorking() {
        isWorking = false
        overtimeMode = .none
        status = .idle
        warningMessage = nil
        notificationService.cancelUnpaidOvertimeReminders()
    }

    func startPaidOvertime(multiplier: Double) {
        overtimeMode = .paid(multiplier: max(multiplier, 1.0))
    }

    func suggestedOvertimeMultiplier(for date: Date = Date()) -> Double {
        guard let profile else { return 1.5 }
        switch calendarService.dayType(for: date) {
        case .standardWorkday, .makeupWorkday:
            return profile.weekdayOvertimeMultiplier
        case .weekend:
            return profile.weekendOvertimeMultiplier
        case .legalHoliday:
            return profile.holidayOvertimeMultiplier
        }
    }

    func monthlyWorkdayCount(for date: Date = Date()) -> Int {
        calendarService.monthlyWorkdayCount(for: date)
    }

    func currentDayType(for date: Date = Date()) -> WorkdayType {
        calendarService.dayType(for: date)
    }

    func formattedDuration(seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }

    func startUnpaidOvertime() {
        overtimeMode = .unpaid
    }

    func clearOvertime() {
        overtimeMode = .none
    }

    func refreshCalendarNow() async {
        await calendarService.warmUp(for: Date())
    }

    func weekTrend(referenceDate: Date = Date()) -> [DailySummary] {
        var result: [DailySummary] = []
        for offset in stride(from: 6, through: 0, by: -1) {
            guard let date = Calendar.current.date(byAdding: .day, value: -offset, to: referenceDate) else {
                continue
            }
            let key = Self.dayKey(for: date)
            if key == currentDayKey {
                result.append(currentSummary())
            } else {
                result.append(summaries[key] ?? .empty(dateKey: key))
            }
        }
        return result
    }

    func monthTrend(referenceDate: Date = Date()) -> [DailySummary] {
        guard let range = Calendar.current.range(of: .day, in: .month, for: referenceDate),
              let monthStart = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: referenceDate)) else {
            return []
        }

        var result: [DailySummary] = []
        for day in range {
            guard let date = Calendar.current.date(byAdding: .day, value: day - 1, to: monthStart) else {
                continue
            }
            let key = Self.dayKey(for: date)
            if key == currentDayKey {
                result.append(currentSummary())
            } else {
                result.append(summaries[key] ?? .empty(dateKey: key))
            }
        }
        return result
    }

    func exportCSV() -> URL? {
        let all = summaries.values.sorted { $0.dateKey < $1.dateKey }
        var lines = ["date,earnings,lost_income,normal_seconds,paid_overtime_seconds,unpaid_overtime_seconds"]
        for item in all {
            lines.append("\(item.dateKey),\(item.earnings),\(item.lostIncome),\(item.normalSeconds),\(item.paidOvertimeSeconds),\(item.unpaidOvertimeSeconds)")
        }

        let csv = lines.joined(separator: "\n")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("wonangfei_report.csv")
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    private func startTimer() {
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in
                self?.tick(now: now)
            }
    }

    private func tick(now: Date) {
        rollOverIfNeeded(now: now)

        guard isWorking else {
            currentPerSecond = 0
            status = .idle
            warningMessage = nil
            handleStatusTransition(to: .idle)
            return
        }

        let delta = computePerSecondDelta(at: now)
        currentPerSecond = delta
        todayEarnings += delta
        workedSecondsToday += 1

        switch status {
        case .normal:
            todayNormalSeconds += 1
        case .paidOvertime:
            todayPaidOvertimeSeconds += 1
        case .unpaidOvertime:
            todayUnpaidOvertimeSeconds += 1
        case .idle:
            break
        }

        if delta < 0 {
            invalidOvertimeSeconds += 1
            todayLostIncome += abs(delta)
            warningMessage = "你当前的工作是没有薪水的"
        }

        handleStatusTransition(to: status)
        persistCurrentSummary()
    }

    private func computePerSecondDelta(at date: Date) -> Double {
        guard let profile else { return 0 }

        let monthlyDays = max(calendarService.monthlyWorkdayCount(for: date), 1)
        let hourly = profile.monthlySalary / (Double(monthlyDays) * profile.dailyWorkHours)
        let basePerSecond = hourly / 3600

        switch overtimeMode {
        case .paid(let multiplier):
            status = .paidOvertime
            warningMessage = nil
            return basePerSecond * multiplier
        case .unpaid:
            status = .unpaidOvertime
            warningMessage = "你当前的工作是没有薪水的"
            return -basePerSecond
        case .none:
            break
        }

        let dayType = calendarService.dayType(for: date)
        let maxNormalSeconds = Int(profile.dailyWorkHours * 3600)
        let exceededNormalHours = workedSecondsToday >= maxNormalSeconds

        if dayType.countsTowardMonthlyBase && !exceededNormalHours {
            status = .normal
            warningMessage = nil
            return basePerSecond
        }

        status = .unpaidOvertime
        warningMessage = "你当前的工作是没有薪水的"
        return -basePerSecond
    }

    private func handleStatusTransition(to newStatus: WorkStatus) {
        if newStatus == lastStatus {
            return
        }

        if newStatus == .unpaidOvertime {
            notificationService.scheduleUnpaidOvertimeReminders()
        } else {
            notificationService.cancelUnpaidOvertimeReminders()
        }
        lastStatus = newStatus
    }

    private func rollOverIfNeeded(now: Date) {
        let key = Self.dayKey(for: now)
        if key == currentDayKey { return }

        persistCurrentSummary()

        currentDayKey = key
        workedSecondsToday = 0
        todayEarnings = 0
        invalidOvertimeSeconds = 0
        todayNormalSeconds = 0
        todayPaidOvertimeSeconds = 0
        todayUnpaidOvertimeSeconds = 0
        todayLostIncome = 0
        overtimeMode = .none
        lastStatus = .idle

        Task {
            await warmUpCalendar(for: now)
        }
    }

    private func warmUpCalendar(for date: Date = Date()) async {
        await calendarService.warmUp(for: date)
        let nextYearDate = Calendar.current.date(byAdding: .year, value: 1, to: date) ?? date
        await calendarService.warmUp(for: nextYearDate)
    }

    private func loadProfile() {
        guard let data = defaults.data(forKey: "user_profile"),
              let decoded = try? JSONDecoder().decode(UserProfile.self, from: data) else {
            return
        }
        profile = decoded
    }

    private func persistProfile() {
        guard let profile,
              let encoded = try? JSONEncoder().encode(profile) else {
            return
        }
        defaults.set(encoded, forKey: "user_profile")
    }

    private func currentSummary() -> DailySummary {
        DailySummary(
            dateKey: currentDayKey,
            earnings: todayEarnings,
            lostIncome: todayLostIncome,
            normalSeconds: todayNormalSeconds,
            paidOvertimeSeconds: todayPaidOvertimeSeconds,
            unpaidOvertimeSeconds: todayUnpaidOvertimeSeconds
        )
    }

    private func persistCurrentSummary() {
        summaries[currentDayKey] = currentSummary()
        guard let encoded = try? JSONEncoder().encode(Array(summaries.values)) else {
            return
        }
        defaults.set(encoded, forKey: "daily_summaries")
    }

    private func loadSummaries() {
        guard let raw = defaults.data(forKey: "daily_summaries"),
              let decoded = try? JSONDecoder().decode([DailySummary].self, from: raw) else {
            return
        }

        for summary in decoded {
            summaries[summary.dateKey] = summary
        }

        if let today = summaries[currentDayKey] {
            todayEarnings = today.earnings
            todayLostIncome = today.lostIncome
            todayNormalSeconds = today.normalSeconds
            todayPaidOvertimeSeconds = today.paidOvertimeSeconds
            todayUnpaidOvertimeSeconds = today.unpaidOvertimeSeconds
            invalidOvertimeSeconds = today.unpaidOvertimeSeconds
            workedSecondsToday = today.normalSeconds + today.paidOvertimeSeconds + today.unpaidOvertimeSeconds
        }
    }

    private static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
