import SwiftUI

struct NetworkChartView: View {
    @ObservedObject var history: HistoryBuffer<NetworkMetrics>

    private var series: [LineChartSeries] {
        [
            makeSeries(id: "network-download", name: "下载", color: AppColorScheme.networkDownloadColor, value: \NetworkMetrics.downloadSpeed),
            makeSeries(id: "network-upload", name: "上传", color: AppColorScheme.networkUploadColor, value: \NetworkMetrics.uploadSpeed),
        ]
    }

    private var yDomain: ClosedRange<Double> {
        let maximumValue = series
            .flatMap(\.points)
            .map(\.value)
            .max() ?? 0
        return 0...max(maximumValue * 1.1, 1)
    }

    var body: some View {
        LineChartView(
            series: series,
            yDomain: yDomain,
            valueFormat: .bytesPerSecond
        )
        .frame(height: 150)
        .accessibilityLabel("网络速度历史")
    }

    private func makeSeries(
        id: String,
        name: String,
        color: Color,
        value keyPath: KeyPath<NetworkMetrics, UInt64>
    ) -> LineChartSeries {
        LineChartSeries(
            id: id,
            name: name,
            color: color,
            points: history.dataPoints.map { point in
                LineChartPoint(
                    id: point.id,
                    timestamp: point.timestamp,
                    value: Double(point.value[keyPath: keyPath])
                )
            }
        )
    }
}
