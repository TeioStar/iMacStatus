import SwiftUI

/// 设置窗口主视图
struct SettingsView: View {
    @ObservedObject var settings = Settings.shared

    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem {
                    Label("通用", systemImage: "gearshape")
                }

            DisplaySettingsView()
                .tabItem {
                    Label("显示", systemImage: "eye")
                }

            ChartSettingsView()
                .tabItem {
                    Label("图表", systemImage: "chart.line.uptrend.xyaxis")
                }
        }
        .frame(width: 500, height: 400)
    }
}
