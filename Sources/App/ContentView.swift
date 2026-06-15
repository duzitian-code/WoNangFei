import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        if appState.profile == nil {
            NavigationStack {
                OnboardingView()
                    .navigationTitle("窝囊费")
            }
        } else {
            TabView {
                NavigationStack {
                    DashboardView()
                        .navigationTitle("窝囊费")
                }
                .tabItem {
                    Label("实时", systemImage: "speedometer")
                }

                NavigationStack {
                    ReportView()
                        .navigationTitle("统计")
                }
                .tabItem {
                    Label("统计", systemImage: "chart.bar.fill")
                }

                NavigationStack {
                    SettingsView()
                        .navigationTitle("设置")
                }
                .tabItem {
                    Label("设置", systemImage: "slider.horizontal.3")
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
