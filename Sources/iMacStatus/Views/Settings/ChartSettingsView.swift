import SwiftUI

/// 图表设置视图
struct ChartSettingsView: View {
    @ObservedObject var settings = Settings.shared

    var body: some View {
        Form {
            Section(header: Text("历史数据")) {
                Picker("数据点数量:", selection: $settings.historyDataPoints) {
                    Text("30 秒").tag(30)
                    Text("60 秒").tag(60)
                    Text("120 秒").tag(120)
                    Text("300 秒").tag(300)
                }
                .pickerStyle(.radioGroup)

                Text("控制图表中显示的历史数据长度")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section(header: Text("外观")) {
                Text("图表颜色主题（待实现）")
                    .foregroundColor(.secondary)
            }
        }
        .padding()
    }
}
