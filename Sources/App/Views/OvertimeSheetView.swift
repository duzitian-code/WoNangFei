import SwiftUI

struct OvertimeSheetView: View {
    @Environment(\\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState

    @State private var isPaid = true
    @State private var multiplier = ""

    var body: some View {
        NavigationStack {
            Form {
                Toggle("有加班费", isOn: $isPaid)

                if isPaid {
                    TextField("倍率，例如 1.5 / 2 / 3", text: $multiplier)
                        .keyboardType(.decimalPad)
                }

                Section {
                    Button("确认") {
                        apply()
                    }
                }
            }
            .navigationTitle("临时加班")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            multiplier = String(format: "%.1f", appState.suggestedOvertimeMultiplier())
        }
    }

    private func apply() {
        if isPaid {
            let value = Double(multiplier) ?? 1.5
            appState.startPaidOvertime(multiplier: value)
        } else {
            appState.startUnpaidOvertime()
        }
        dismiss()
    }
}

#Preview {
    OvertimeSheetView()
        .environmentObject(AppState())
}
