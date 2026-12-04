import SwiftUI

struct MemoryChartView: View {
    @ObservedObject var history: HistoryBuffer<MemoryMetrics>

    private var series: [LineChartSeries] {
        let currentPercentage = history.dataPoints.last.map {
            (Double($0.value.used) / Double($0.value.total)) * 100
        } ?? 0
        return [
            makeSeries(id: "memory-used", name: "已用", color: AppColorScheme.memoryColor(percentage: currentPercentage)) { metrics in
                Double(metrics.used)
            },
            makeSeries(id: "memory-available", name: "可用", color: .cyan) { metrics in
                Double(metrics.total > metrics.used ? metrics.total - metrics.used : 0)
            },
        ]
    }

    private var yDomain: ClosedRange<Double> {
        let total = history.dataPoints.map { Double($0.value.total) }.max() ?? 1
        return 0...max(total, 1)
    }

    var body: some View {
        LineChartView(
            series: series,
            yDomain: yDomain,
            valueFormat: .bytes
        )
        .frame(height: 150)
        .accessibilityLabel("内存使用历史")
    }

    private func makeSeries(
        id: String,
        name: String,
        color: Color,
        value: (MemoryMetrics) -> Double
    ) -> LineChartSeries {
        LineChartSeries(
            id: id,
            name: name,
            color: color,
            points: history.dataPoints.map { point in
                LineChartPoint(
                    id: point.id,
                    timestamp: point.timestamp,
                    value: value(point.value)
                )
            }
        )
    }
}
