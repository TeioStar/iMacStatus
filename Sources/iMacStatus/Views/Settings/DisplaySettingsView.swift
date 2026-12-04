import SwiftUI

/// 显示设置视图
struct DisplaySettingsView: View {
    @ObservedObject var settings = Settings.shared

    var body: some View {
        Form {
            Section(header: Text("图标样式")) {
                Picker("状态栏图标:", selection: $settings.iconStyle) {
                    ForEach(Settings.IconStyle.allCases, id: \.self) { style in
                        Text(style.displayName).tag(style)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section(header: Text("数值格式")) {
                Picker("小数位数:", selection: $settings.decimalPlaces) {
                    Text("0").tag(0)
                    Text("1").tag(1)
                    Text("2").tag(2)
                }
                .pickerStyle(.segmented)
            }
        }
        .padding()
    }
}
