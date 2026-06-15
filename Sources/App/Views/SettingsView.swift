import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    @State private var salary = ""
    @State private var dailyHours = ""
    @State private var weekdayOvertime = ""
    @State private var weekendOvertime = ""
    @State private var holidayOvertime = ""
    @State private var saved = false
    @State private var calendarRefreshing = false
    @State private var calendarRefreshMessage = ""

    var body: some View {
        Form {
            Section("薪资与工时") {
                TextField("月薪 (元)", text: $salary)
                    .keyboardType(.decimalPad)
                TextField("每日标准工时", text: $dailyHours)
                    .keyboardType(.decimalPad)
            }

            Section("默认加班倍率") {
                TextField("工作日", text: $weekdayOvertime)
                    .keyboardType(.decimalPad)
                TextField("周末", text: $weekendOvertime)
                    .keyboardType(.decimalPad)
                TextField("法定节假日", text: $holidayOvertime)
                    .keyboardType(.decimalPad)
            }

            Section {
                Button("保存设置") {
                    save()
                }
                .disabled(!isValid)

                if saved {
                    Text("已保存")
                        .foregroundStyle(.green)
                        .font(.footnote)
                }
            }

            Section("说明") {
                Text("当处于临时加班录入时，会自动带出今天对应的默认倍率。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button(calendarRefreshing ? "刷新中..." : "刷新本年节假日数据") {
                    Task {
                        calendarRefreshing = true
                        await appState.refreshCalendarNow()
                        calendarRefreshing = false
                        calendarRefreshMessage = "节假日数据已刷新"
                    }
                }
                .disabled(calendarRefreshing)

                if !calendarRefreshMessage.isEmpty {
                    Text(calendarRefreshMessage)
                        .font(.footnote)
                        .foregroundStyle(.green)
                }
            }
        }
        .onAppear {
            loadCurrentValues()
        }
    }

    private var isValid: Bool {
        parse(salary) > 0 &&
        parse(dailyHours) > 0 &&
        parse(weekdayOvertime) >= 1 &&
        parse(weekendOvertime) >= 1 &&
        parse(holidayOvertime) >= 1
    }

    private func parse(_ value: String) -> Double {
        Double(value) ?? 0
    }

    private func loadCurrentValues() {
        guard let profile = appState.profile else { return }
        salary = String(format: "%.2f", profile.monthlySalary)
        dailyHours = String(format: "%.2f", profile.dailyWorkHours)
        weekdayOvertime = String(format: "%.1f", profile.weekdayOvertimeMultiplier)
        weekendOvertime = String(format: "%.1f", profile.weekendOvertimeMultiplier)
        holidayOvertime = String(format: "%.1f", profile.holidayOvertimeMultiplier)
    }

    private func save() {
        appState.updateProfile(
            monthlySalary: parse(salary),
            dailyWorkHours: parse(dailyHours),
            weekdayOvertimeMultiplier: parse(weekdayOvertime),
            weekendOvertimeMultiplier: parse(weekendOvertime),
            holidayOvertimeMultiplier: parse(holidayOvertime)
        )
        saved = true
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppState())
}
