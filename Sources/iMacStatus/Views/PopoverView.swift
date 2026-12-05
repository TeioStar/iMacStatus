import SwiftUI

@MainActor
final class CPUPopoverViewModel: ObservableObject {
    @Published private(set) var metrics: CPUMetrics

    init(metrics: CPUMetrics) {
        self.metrics = metrics
    }

    func update(with metrics: CPUMetrics) {
        self.metrics = metrics
    }
}

@MainActor
final class MemoryPopoverViewModel: ObservableObject {
    @Published private(set) var metrics: MemoryMetrics

    init(metrics: MemoryMetrics) {
        self.metrics = metrics
    }

    func update(with metrics: MemoryMetrics) {
        self.metrics = metrics
    }
}

@MainActor
final class NetworkPopoverViewModel: ObservableObject {
    @Published private(set) var metrics: NetworkMetrics
    @Published private(set) var interfaces: [NetworkInterfaceMetrics]
    @Published private(set) var primaryInterfaceName: String?

    init(
        metrics: NetworkMetrics,
        interfaces: [NetworkInterfaceMetrics],
        primaryInterfaceName: String?
    ) {
        self.metrics = metrics
        self.interfaces = interfaces
        self.primaryInterfaceName = primaryInterfaceName
    }

    func update(
        metrics: NetworkMetrics,
        interfaces: [NetworkInterfaceMetrics],
        primaryInterfaceName: String?
    ) {
        self.metrics = metrics
        self.interfaces = interfaces
        self.primaryInterfaceName = primaryInterfaceName
    }
}

@MainActor
final class DiskPopoverViewModel: ObservableObject {
    @Published private(set) var disks: [DiskMetrics]

    init(disks: [DiskMetrics]) {
        self.disks = disks
    }

    func update(with disks: [DiskMetrics]) {
        self.disks = disks
    }
}

struct PopoverView: View {
    @ObservedObject var viewModel: CPUPopoverViewModel
    @ObservedObject var history: HistoryBuffer<CPUMetrics>
    @ObservedObject var processMonitor: ProcessMonitor

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                popoverHeader(
                    title: "CPU",
                    systemImage: "cpu",
                    value: String(format: "%.1f%%", viewModel.metrics.usage),
                    color: AppColorScheme.cpuColor(usage: viewModel.metrics.usage)
                )

                metricCard {
                    ProgressView(value: viewModel.metrics.usage, total: 100)
                        .tint(AppColorScheme.cpuColor(usage: viewModel.metrics.usage))
                    CPUChartView(history: history)
                }

                metricCard {
                    Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 8) {
                        percentageRow(title: "用户", value: viewModel.metrics.user)
                        percentageRow(title: "系统", value: viewModel.metrics.system)
                        percentageRow(title: "空闲", value: viewModel.metrics.idle)
                    }

                    HStack {
                        Label("\(viewModel.metrics.coreCount) 核", systemImage: "square.grid.2x2")
                        Spacer()
                        Text("\(viewModel.metrics.threadCount) 个逻辑处理器")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                PerCoreView(metrics: viewModel.metrics.perCoreMetrics)
                Divider()
                ProcessListView(monitor: processMonitor)
            }
            .padding(18)
        }
        .frame(width: 380)
    }
}

struct MemoryPopoverView: View {
    @ObservedObject var viewModel: MemoryPopoverViewModel
    @ObservedObject var history: HistoryBuffer<MemoryMetrics>

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                popoverHeader(
                    title: "内存",
                    systemImage: "memorychip",
                    value: String(format: "%.1f%%", viewModel.metrics.usagePercentage),
                    color: AppColorScheme.memoryColor(percentage: viewModel.metrics.usagePercentage)
                )

                metricCard {
                    ProgressView(value: viewModel.metrics.usagePercentage, total: 100)
                        .tint(AppColorScheme.memoryColor(percentage: viewModel.metrics.usagePercentage))
                    MemoryChartView(history: history)
                }

                metricCard {
                    HStack {
                        Text("已用 \(FormatUtils.formatBytes(viewModel.metrics.used))")
                        Spacer()
                        Text("共 \(FormatUtils.formatBytes(viewModel.metrics.total))")
                    }
                    .font(.caption.monospacedDigit())
                    Text("内存压力：\(viewModel.metrics.pressureStatus)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                MemoryCategoriesView(metrics: viewModel.metrics)
            }
            .padding(18)
        }
        .frame(width: 380)
    }
}

struct NetworkPopoverView: View {
    @ObservedObject var viewModel: NetworkPopoverViewModel
    @ObservedObject var history: HistoryBuffer<NetworkMetrics>

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                popoverHeader(
                    title: "网络",
                    systemImage: "network",
                    value: "↓ \(FormatUtils.formatSpeed(viewModel.metrics.downloadSpeed))",
                    color: AppColorScheme.networkDownloadColor
                )

                metricCard {
                    HStack {
                        Label(FormatUtils.formatSpeed(viewModel.metrics.downloadSpeed), systemImage: "arrow.down")
                            .foregroundStyle(AppColorScheme.networkDownloadColor)
                        Spacer()
                        Label(FormatUtils.formatSpeed(viewModel.metrics.uploadSpeed), systemImage: "arrow.up")
                            .foregroundStyle(AppColorScheme.networkUploadColor)
                    }
                    .font(.callout.monospacedDigit())
                    NetworkChartView(history: history)
                }

                NetworkInterfacesView(
                    interfaces: viewModel.interfaces,
                    primaryName: viewModel.primaryInterfaceName
                )
            }
            .padding(18)
        }
        .frame(width: 400)
    }
}

struct DiskPopoverView: View {
    @ObservedObject var viewModel: DiskPopoverViewModel

    private var rootDisk: DiskMetrics? {
        viewModel.disks.first(where: { $0.mountPath == "/" }) ?? viewModel.disks.first
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                popoverHeader(
                    title: "磁盘",
                    systemImage: "internaldrive",
                    value: rootDisk.map { "可用 \(FormatUtils.formatBytes($0.available))" } ?? "--",
                    color: rootDisk.map { AppColorScheme.diskColor(percentage: $0.usagePercentage) } ?? .secondary
                )

                if let rootDisk {
                    metricCard {
                        ProgressView(value: rootDisk.usagePercentage, total: 100)
                            .tint(AppColorScheme.diskColor(percentage: rootDisk.usagePercentage))
                        HStack {
                            Label("读 \(formatOptionalSpeed(rootDisk.readSpeed))", systemImage: "arrow.down.to.line")
                            Spacer()
                            Label("写 \(formatOptionalSpeed(rootDisk.writeSpeed))", systemImage: "arrow.up.to.line")
                        }
                        .font(.caption.monospacedDigit())
                    }
                }

                DiskListView(disks: viewModel.disks)
            }
            .padding(18)
        }
        .frame(width: 400)
    }

    private func formatOptionalSpeed(_ speed: UInt64?) -> String {
        speed.map(FormatUtils.formatSpeed) ?? "--"
    }
}

@ViewBuilder
@MainActor
private func popoverHeader(
    title: String,
    systemImage: String,
    value: String,
    color: Color
) -> some View {
    HStack {
        Image(systemName: systemImage)
            .font(.title2)
            .foregroundStyle(color)
        Text(title)
            .font(.headline)
        Spacer()
        Text(value)
            .font(.title3.monospacedDigit())
    }
    .padding()
    .background(AppColorScheme.gradientBackground)
}

@ViewBuilder
@MainActor
private func metricCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    VStack(spacing: 12, content: content)
        .padding()
        .background(AppColorScheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppColorScheme.cardCornerRadius))
        .shadow(radius: AppColorScheme.cardShadowRadius)
}

@ViewBuilder
private func percentageRow(title: String, value: Double) -> some View {
    GridRow {
        Text(title)
            .foregroundStyle(.secondary)
        Text(value, format: .number.precision(.fractionLength(1)))
            .monospacedDigit()
        Text("%")
            .foregroundStyle(.secondary)
    }
}
