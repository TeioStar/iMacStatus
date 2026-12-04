import SwiftUI

/// CPU 详情面板的数据源，由状态栏采样结果驱动更新。
@MainActor
final class CPUPopoverViewModel: ObservableObject {
    @Published private(set) var metrics: CPUMetrics
    @Published private(set) var memoryMetrics: MemoryMetrics
    @Published private(set) var networkInterfaces: [NetworkInterfaceMetrics]
    @Published private(set) var primaryInterfaceName: String?
    @Published private(set) var disks: [DiskMetrics]

    init(
        metrics: CPUMetrics,
        memoryMetrics: MemoryMetrics,
        networkInterfaces: [NetworkInterfaceMetrics],
        primaryInterfaceName: String?,
        disks: [DiskMetrics]
    ) {
        self.metrics = metrics
        self.memoryMetrics = memoryMetrics
        self.networkInterfaces = networkInterfaces
        self.primaryInterfaceName = primaryInterfaceName
        self.disks = disks
    }

    func update(with metrics: CPUMetrics) {
        self.metrics = metrics
    }

    func updateDetails(
        memoryMetrics: MemoryMetrics,
        networkInterfaces: [NetworkInterfaceMetrics],
        primaryInterfaceName: String?,
        disks: [DiskMetrics]
    ) {
        self.memoryMetrics = memoryMetrics
        self.networkInterfaces = networkInterfaces
        self.primaryInterfaceName = primaryInterfaceName
        self.disks = disks
    }
}

/// Popover 的基础 SwiftUI 内容，后续图表和详细指标可在此扩展。
struct PopoverView: View {
    @ObservedObject var viewModel: CPUPopoverViewModel
    @ObservedObject var history: HistoryBuffer<CPUMetrics>
    @ObservedObject var processMonitor: ProcessMonitor

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // 顶部标题栏（带渐变背景）
                HStack {
                    Image(systemName: "cpu")
                        .font(.title2)
                        .foregroundColor(AppColorScheme.cpuColor(usage: viewModel.metrics.usage))
                    Text("CPU")
                        .font(.headline)
                    Spacer()
                    Text(viewModel.metrics.usage, format: .number.precision(.fractionLength(1)))
                        .font(.title2.monospacedDigit())
                    Text("%")
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(AppColorScheme.gradientBackground)

                // 进度条和图表区域（卡片式）
                VStack(spacing: 12) {
                    ProgressView(value: viewModel.metrics.usage, total: 100)
                        .tint(AppColorScheme.cpuColor(usage: viewModel.metrics.usage))

                    CPUChartView(history: history)
                }
                .padding()
                .background(AppColorScheme.cardBackground)
                .cornerRadius(AppColorScheme.cardCornerRadius)
                .shadow(radius: AppColorScheme.cardShadowRadius)
                .padding(.horizontal)

                // 详细指标（卡片式）
                VStack(spacing: 12) {
                    Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 8) {
                        metricRow(title: "用户", value: viewModel.metrics.user)
                        metricRow(title: "系统", value: viewModel.metrics.system)
                        metricRow(title: "空闲", value: viewModel.metrics.idle)
                    }

                    HStack {
                        Label("\(viewModel.metrics.coreCount) 核", systemImage: "square.grid.2x2")
                        Spacer()
                        Text("\(viewModel.metrics.threadCount) 个逻辑处理器")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding()
                .background(AppColorScheme.cardBackground)
                .cornerRadius(AppColorScheme.cardCornerRadius)
                .shadow(radius: AppColorScheme.cardShadowRadius)
                .padding(.horizontal)

                Divider()
                PerCoreView(metrics: viewModel.metrics.perCoreMetrics)
                Divider()
                ProcessListView(monitor: processMonitor)
                Divider()
                MemoryCategoriesView(metrics: viewModel.memoryMetrics)
                Divider()
                NetworkInterfacesView(
                    interfaces: viewModel.networkInterfaces,
                    primaryName: viewModel.primaryInterfaceName
                )
                Divider()
                DiskListView(disks: viewModel.disks)
            }
            .padding(18)
        }
        .frame(width: 380)
    }

    @ViewBuilder
    private func metricRow(title: String, value: Double) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.secondary)
            Text(value, format: .number.precision(.fractionLength(1)))
                .monospacedDigit()
            Text("%")
                .foregroundStyle(.secondary)
        }
    }
}
