import SwiftUI

struct PowerChartView: View {
    @ObservedObject var history: HistoryBuffer<PowerMetrics>

    private var maximum: Double {
        max(history.dataPoints.compactMap(\.value.totalWatts).max() ?? 1, 1)
    }

    private var series: [LineChartSeries] {
        [
            LineChartSeries(
                id: "system-power",
                name: "系统功耗",
                color: .orange,
                points: history.dataPoints.compactMap { point in
                    guard let watts = point.value.totalWatts else {
                        return nil
                    }
                    return LineChartPoint(id: point.id, timestamp: point.timestamp, value: watts)
                }
            ),
        ]
    }

    var body: some View {
        LineChartView(series: series, yDomain: 0...maximum, valueFormat: .watts)
            .frame(height: 150)
            .accessibilityLabel("近 60 秒系统功耗")
    }
}
