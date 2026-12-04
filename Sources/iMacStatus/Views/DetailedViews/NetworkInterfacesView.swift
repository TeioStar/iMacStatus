import SwiftUI

struct NetworkInterfacesView: View {
    let interfaces: [NetworkInterfaceMetrics]
    let primaryName: String?

    var body: some View {
        detailSection(title: "网络接口", systemImage: "network") {
            if interfaces.isEmpty {
                Text("未检测到活跃网络接口")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(interfaces) { interface in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(interface.name)
                                .fontWeight(interface.name == primaryName ? .semibold : .regular)
                            if interface.name == primaryName {
                                Text("主接口")
                                    .font(.caption2)
                                    .foregroundStyle(.blue)
                            }
                            Spacer()
                            Text("↓ \(FormatUtils.formatSpeed(interface.downloadSpeed))")
                                .foregroundStyle(.blue)
                            Text("↑ \(FormatUtils.formatSpeed(interface.uploadSpeed))")
                                .foregroundStyle(.orange)
                        }
                        HStack {
                            Text("累计下载 \(FormatUtils.formatBytes(interface.totalDownloaded))")
                            Spacer()
                            Text("累计上传 \(FormatUtils.formatBytes(interface.totalUploaded))")
                        }
                        .foregroundStyle(.secondary)
                    }
                    .font(.caption)
                    .padding(.vertical, 3)
                }
            }
        }
    }
}
