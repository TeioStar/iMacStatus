import Charts
import SwiftUI

struct LineChartPoint: Identifiable {
    let id: UUID
    let timestamp: Date
    let value: Double
}

struct LineChartSeries: Identifiable {
    let id: String
    let name: String
    let color: Color
    let points: [LineChartPoint]
}

enum LineChartValueFormat {
    case percentage
    case bytes
    case bytesPerSecond

    func label(for value: Double) -> String {
        switch self {
        case .percentage:
            return String(format: "%.0f%%", value)
        case .bytes:
            return Self.compactByteLabel(value)
        case .bytesPerSecond:
            return "\(Self.compactByteLabel(value))/s"
        }
    }

    private static func compactByteLabel(_ bytes: Double) -> String {
        let units = ["B", "KB", "MB", "GB", "TB"]
        var value = max(bytes, 0)
        var unitIndex = 0

        while value >= 1024, unitIndex < units.count - 1 {
            value /= 1024
            unitIndex += 1
        }

        let precision = value >= 10 || unitIndex == 0 ? 0 : 1
        return String(format: "%.*f %@", precision, value, units[unitIndex])
    }
}

/// 可复用的多系列实时折线图。
struct LineChartView: View {
    let series: [LineChartSeries]
    let yDomain: ClosedRange<Double>
    let valueFormat: LineChartValueFormat

    private var animationValue: [UUID] {
        series.flatMap { series in
            series.points.map(\.id)
        }
    }

    var body: some View {
        Chart {
            ForEach(series) { series in
                ForEach(series.points) { point in
                    LineMark(
                        x: .value("时间", point.timestamp),
                        y: .value("数值", point.value),
                        series: .value("系列", series.name)
                    )
                    .foregroundStyle(by: .value("系列", series.name))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .chartForegroundStyleScale(
            domain: series.map(\.name),
            range: series.map(\.color)
        )
        .chartXScale(range: .plotDimension(startPadding: 2, endPadding: 2))
        .chartYScale(domain: yDomain)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(.quaternary)
                AxisValueLabel {
                    if let numericValue = value.as(Double.self) {
                        Text(valueFormat.label(for: numericValue))
                    }
                }
            }
        }
        .chartLegend(position: .top, alignment: .leading, spacing: 12)
        .chartPlotStyle { plotArea in
            plotArea
                .background(.quaternary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .animation(.easeInOut(duration: 0.35), value: animationValue)
        .accessibilityElement(children: .contain)
    }
}
