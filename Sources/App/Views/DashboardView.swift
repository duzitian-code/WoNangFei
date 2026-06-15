import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showOvertimeSheet = false

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 8) {
                Text(appState.status.rawValue)
                    .font(.headline)
                    .foregroundStyle(statusColor)

                Text(daySummary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Text(currency(appState.currentPerSecond) + " / 秒")
                    .font(.system(size: 38, weight: .bold, design: .rounded))

                if let warning = appState.warningMessage {
                    Text(warning)
                        .foregroundStyle(.red)
                        .font(.subheadline)
                }
            }
            .padding(.top, 20)

            GroupBox("今日统计") {
                VStack(alignment: .leading, spacing: 8) {
                    row("今日累计", currency(appState.todayEarnings))
                    row("正常工作", appState.formattedDuration(seconds: appState.todayNormalSeconds))
                    row("有偿加班", appState.formattedDuration(seconds: appState.todayPaidOvertimeSeconds))
                    row("无偿加班", appState.formattedDuration(seconds: appState.todayUnpaidOvertimeSeconds))
                    row("应得未得", currency(appState.todayLostIncome))
                }
            }

            HStack(spacing: 12) {
                Button(appState.isWorking ? "结束工作" : "开始工作") {
                    if appState.isWorking {
                        appState.stopWorking()
                    } else {
                        appState.startWorking()
                    }
                }
                .buttonStyle(.borderedProminent)

                Button("临时加班") {
                    showOvertimeSheet = true
                }
                .buttonStyle(.bordered)
                .disabled(!appState.isWorking)
            }

            Button("清除临时加班状态") {
                appState.clearOvertime()
            }
            .disabled(!appState.isWorking)

            if appState.isWorking {
                Text("建议有偿加班倍率: \(String(format: "%.1f", appState.suggestedOvertimeMultiplier()))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
        .sheet(isPresented: $showOvertimeSheet) {
            OvertimeSheetView()
                .environmentObject(appState)
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .bold()
        }
    }

    private func currency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "CNY"
        formatter.maximumFractionDigits = 4
        return formatter.string(from: NSNumber(value: value)) ?? "¥0"
    }

    private var statusColor: Color {
        switch appState.status {
        case .idle:
            return .secondary
        case .normal:
            return .green
        case .paidOvertime:
            return .blue
        case .unpaidOvertime:
            return .red
        }
    }

    private var daySummary: String {
        let dayType = appState.currentDayType().title
        let monthlyDays = appState.monthlyWorkdayCount()
        return "今日类型: \(dayType) | 本月应工作日: \(monthlyDays)"
    }
}

#Preview {
    DashboardView()
        .environmentObject(AppState())
}
