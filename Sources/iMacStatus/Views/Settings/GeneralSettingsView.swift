import SwiftUI

/// 通用设置视图
struct GeneralSettingsView: View {
    @ObservedObject var settings = Settings.shared

    var body: some View {
        Form {
            Section(header: Text("刷新间隔")) {
                VStack(alignment: .leading, spacing: 12) {
                    // CPU 和内存
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("CPU / 内存:")
                            Spacer()
                            Text("\(String(format: "%.1f", settings.cpuRefreshInterval)) 秒")
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $settings.cpuRefreshInterval, in: 1...10, step: 0.5)
                        Slider(value: $settings.memoryRefreshInterval, in: 1...10, step: 0.5)
                            .hidden()
                    }

                    Divider()

                    // 网络
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("网络:")
                            Spacer()
                            Text("\(String(format: "%.1f", settings.networkRefreshInterval)) 秒")
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $settings.networkRefreshInterval, in: 0.5...5, step: 0.5)
                    }

                    Divider()

                    // 磁盘
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("磁盘:")
                            Spacer()
                            Text("\(String(format: "%.1f", settings.diskRefreshInterval)) 秒")
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $settings.diskRefreshInterval, in: 1...10, step: 0.5)
                    }
                }
            }

            Section(header: Text("启动")) {
                Toggle("开机自动启动", isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { newValue in
                        settings.launchAtLogin = newValue
                        LaunchAtLogin.setEnabled(newValue)
                    }
                ))
            }
        }
        .padding()
    }
}
