import SwiftUI

struct DiskListView: View {
    let disks: [DiskMetrics]

    var body: some View {
        detailSection(title: "磁盘", systemImage: "internaldrive") {
            if disks.isEmpty {
                Text("未检测到可浏览的本地磁盘")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(disks) { disk in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(disk.name)
                                    .lineLimit(1)
                                Text(disk.mountPoint)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                            Spacer()
                            Text("可用 \(FormatUtils.formatBytes(disk.available))")
                                .foregroundStyle(.secondary)
                        }
                        .font(.caption)

                        ProgressView(value: disk.usagePercentage, total: 100)

                        HStack {
                            Text("已用 \(FormatUtils.formatBytes(disk.used))")
                            Spacer()
                            Text("共 \(FormatUtils.formatBytes(disk.total))")
                        }
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                        HStack {
                            Text("读取 \(formatSpeed(disk.readSpeed))")
                            Spacer()
                            Text("写入 \(formatSpeed(disk.writeSpeed))")
                        }
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 3)
                }
            }
        }
    }

    private func formatSpeed(_ speed: UInt64?) -> String {
        speed.map(FormatUtils.formatSpeed) ?? "--"
    }
}
