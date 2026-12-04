import SwiftUI

struct CPUChartView: View {
    @ObservedObject var history: HistoryBuffer<CPUMetrics>

    private var series: [LineChartSeries] {
        let currentUsage = history.dataPoints.last?.value.usage ?? 0
        return [
            makeSeries(id: "cpu-total", name: "总体", color: AppColorScheme.cpuColor(usage: currentUsage), value: \CPUMetrics.usage),
            makeSeries(id: "cpu-user", name: "用户", color: .green, value: \CPUMetrics.user),
            makeSeries(id: "cpu-system", name: "系统", color: .orange, value: \CPUMetrics.system),
        ]
    }

    var body: some View {
        LineChartView(
            series: series,
            yDomain: 0...100,
            valueFormat: .percentage
        )
        .frame(height: 150)
        .accessibilityLabel("CPU 使用率历史")
    }

    private func makeSeries(
        id: String,
        name: String,
        color: Color,
        value keyPath: KeyPath<CPUMetrics, Double>
    ) -> LineChartSeries {
        LineChartSeries(
            id: id,
            name: name,
            color: color,
            points: history.dataPoints.map { point in
                LineChartPoint(
                    id: point.id,
                    timestamp: point.timestamp,
                    value: point.value[keyPath: keyPath]
                )
            }
        )
    }
}
