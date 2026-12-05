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

            Section(header: Text("菜单栏显示")) {
                displayModePicker("CPU", selection: $settings.cpuMenuBarDisplayMode)
                displayModePicker("内存", selection: $settings.memoryMenuBarDisplayMode)
                displayModePicker("网络", selection: $settings.networkMenuBarDisplayMode)
                displayModePicker("磁盘", selection: $settings.diskMenuBarDisplayMode)
                displayModePicker("功耗", selection: $settings.powerMenuBarDisplayMode)

                Toggle("显示功耗状态项", isOn: $settings.powerItemVisible)
                Toggle("固定网络状态项宽度", isOn: $settings.networkFixedWidth)

                Text("趋势线会叠加当前值，柱状图仅显示最近采样。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }

    @ViewBuilder
    private func displayModePicker(
        _ title: String,
        selection: Binding<Settings.MenuBarDisplayMode>
    ) -> some View {
        Picker(title, selection: selection) {
            ForEach(Settings.MenuBarDisplayMode.allCases, id: \.self) { mode in
                Text(mode.displayName).tag(mode)
            }
        }
        .pickerStyle(.segmented)
    }
}
