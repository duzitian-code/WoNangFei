import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var appState: AppState
    @State private var salaryInput = ""
    @State private var dailyHoursInput = "8"

    var body: some View {
        Form {
            Section("基础信息") {
                TextField("月薪 (元)", text: $salaryInput)
                    .keyboardType(.decimalPad)

                TextField("每天工作时长 (小时)", text: $dailyHoursInput)
                    .keyboardType(.decimalPad)
            }

            Section {
                Button("开始使用") {
                    save()
                }
                .disabled(!isValid)
            }

            Section("说明") {
                Text("系统会按法定节假日和调休日动态计算当月工作日，不再固定 21.75。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var isValid: Bool {
        guard let salary = Double(salaryInput),
              let hours = Double(dailyHoursInput) else {
            return false
        }
        return salary > 0 && hours > 0
    }

    private func save() {
        guard let salary = Double(salaryInput),
              let hours = Double(dailyHoursInput) else {
            return
        }
        appState.saveProfile(monthlySalary: salary, dailyWorkHours: hours)
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppState())
}
