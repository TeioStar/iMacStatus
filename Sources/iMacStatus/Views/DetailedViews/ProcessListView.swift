import SwiftUI

struct ProcessListView: View {
    @ObservedObject var monitor: ProcessMonitor

    var body: some View {
        detailSection(title: "Top 10 进程", systemImage: "list.number") {
            if monitor.topCPUProcesses.isEmpty && monitor.topMemoryProcesses.isEmpty {
                Text(monitor.lastError ?? "正在采样进程数据…")
                    .foregroundStyle(.secondary)
            } else {
                processTable(title: "CPU", processes: monitor.topCPUProcesses, showsCPU: true)
                processTable(title: "内存", processes: monitor.topMemoryProcesses, showsCPU: false)
            }
        }
    }

    @ViewBuilder
    private func processTable(
        title: String,
        processes: [ProcessInfo],
        showsCPU: Bool
    ) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

        ForEach(Array(processes.enumerated()), id: \.element.id) { index, process in
            HStack(spacing: 7) {
                Text("\(index + 1)")
                    .frame(width: 16, alignment: .trailing)
                    .foregroundStyle(.tertiary)
                VStack(alignment: .leading, spacing: 1) {
                    Text(process.name)
                        .lineLimit(1)
                    Text("PID \(process.pid)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 6)
                if showsCPU {
                    Text(process.cpuUsage, format: .number.precision(.fractionLength(1)))
                        .monospacedDigit()
                    + Text("%")
                } else {
                    Text(FormatUtils.formatBytes(process.memoryUsage))
                        .monospacedDigit()
                }
            }
            .font(.caption)
        }
    }
}
