import SwiftUI
import Charts

struct ReportView: View {
    @EnvironmentObject private var appState: AppState
    @State private var exportURL: URL?

    var body: some View {
        List {
            Section("今日总览") {
                row("今日累计收入", currency(appState.todayEarnings))
                row("当前秒薪", currency(appState.currentPerSecond) + " / 秒")
                row("应得未得", currency(appState.todayLostIncome))
            }

            Section("近7天收入趋势") {
                Chart(appState.weekTrend()) { item in
                    BarMark(
                        x: .value("日期", shortDate(item.dateKey)),
                        y: .value("收入", item.earnings)
                    )
                    .foregroundStyle(.blue)
                }
                .frame(height: 180)
            }

            Section("当月应得未得趋势") {
                Chart(appState.monthTrend()) { item in
                    LineMark(
                        x: .value("日期", dayOfMonth(item.dateKey)),
                        y: .value("应得未得", item.lostIncome)
                    )
                    .foregroundStyle(.red)
                }
                .frame(height: 180)
            }

            Section("工时结构") {
                row("正常工作", appState.formattedDuration(seconds: appState.todayNormalSeconds))
                row("有偿加班", appState.formattedDuration(seconds: appState.todayPaidOvertimeSeconds))
                row("无偿加班", appState.formattedDuration(seconds: appState.todayUnpaidOvertimeSeconds))
            }

            Section("日历规则") {
                row("今日日期类型", appState.currentDayType().title)
                row("本月应工作日", "\(appState.monthlyWorkdayCount()) 天")
            }

            Section("导出") {
                Button("生成 CSV") {
                    exportURL = appState.exportCSV()
                }

                if let exportURL {
                    ShareLink(item: exportURL) {
                        Label("分享 CSV", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
    }

    private func shortDate(_ dateKey: String) -> String {
        let parts = dateKey.split(separator: "-")
        guard parts.count == 3 else { return dateKey }
        return "\(parts[1])/\(parts[2])"
    }

    private func dayOfMonth(_ dateKey: String) -> Int {
        let parts = dateKey.split(separator: "-")
        guard parts.count == 3 else { return 0 }
        return Int(parts[2]) ?? 0
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }

    private func currency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "CNY"
        formatter.maximumFractionDigits = 4
        return formatter.string(from: NSNumber(value: value)) ?? "¥0"
    }
}

#Preview {
    ReportView()
        .environmentObject(AppState())
}
