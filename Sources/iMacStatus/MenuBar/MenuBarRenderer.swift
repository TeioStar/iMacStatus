import AppKit

/// 将历史采样渲染为适合菜单栏高度的迷你趋势图。
@MainActor
enum MenuBarRenderer {
    private static let chartSize = NSSize(width: 44, height: 16)

    static func render(
        mode: Settings.MenuBarDisplayMode,
        samples: [Double],
        color: NSColor,
        maximumValue: Double? = nil,
        overlayText: String? = nil
    ) -> NSImage? {
        guard mode != .text else {
            return nil
        }

        let values = samples.isEmpty ? [0] : samples.map { max($0, 0) }
        let scaleMaximum = max(maximumValue ?? values.max() ?? 0, 1)
        let textWidth = overlayText.map { textWidth(for: $0) + 5 } ?? 0
        let size = NSSize(width: chartSize.width + textWidth, height: chartSize.height)

        let image = NSImage(size: size, flipped: false) { rect in
            let chartRect = NSRect(
                x: rect.minX,
                y: rect.minY + 1,
                width: Self.chartSize.width,
                height: Self.chartSize.height - 2
            )

            switch mode {
            case .text:
                break
            case .sparkline:
                drawSparkline(values, in: chartRect, maximum: scaleMaximum, color: color)
            case .bar:
                drawBars(values, in: chartRect, maximum: scaleMaximum, color: color)
            }

            if let overlayText {
                drawOverlay(overlayText, x: chartRect.maxX + 5, in: rect, color: color)
            }
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func drawSparkline(
        _ values: [Double],
        in rect: NSRect,
        maximum: Double,
        color: NSColor
    ) {
        let path = NSBezierPath()
        path.lineWidth = 1.5
        path.lineCapStyle = .round
        path.lineJoinStyle = .round

        let denominator = max(values.count - 1, 1)
        for (index, value) in values.enumerated() {
            let x = rect.minX + CGFloat(index) / CGFloat(denominator) * rect.width
            let y = rect.minY + CGFloat(min(value / maximum, 1)) * rect.height
            if index == 0 {
                path.move(to: NSPoint(x: x, y: y))
            } else {
                path.line(to: NSPoint(x: x, y: y))
            }
        }

        color.setStroke()
        path.stroke()
    }

    private static func drawBars(
        _ values: [Double],
        in rect: NSRect,
        maximum: Double,
        color: NSColor
    ) {
        let visibleValues = Array(values.suffix(12))
        let spacing: CGFloat = 1
        let barWidth = max((rect.width - spacing * CGFloat(visibleValues.count - 1)) / CGFloat(visibleValues.count), 1)

        color.withAlphaComponent(0.16).setFill()
        NSBezierPath(roundedRect: rect, xRadius: 2, yRadius: 2).fill()

        color.setFill()
        for (index, value) in visibleValues.enumerated() {
            let height = max(CGFloat(min(value / maximum, 1)) * rect.height, 1)
            let barRect = NSRect(
                x: rect.minX + CGFloat(index) * (barWidth + spacing),
                y: rect.minY,
                width: barWidth,
                height: height
            )
            NSBezierPath(roundedRect: barRect, xRadius: 0.8, yRadius: 0.8).fill()
        }
    }

    private static func drawOverlay(
        _ text: String,
        x: CGFloat,
        in rect: NSRect,
        color: NSColor
    ) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .medium),
            .foregroundColor: color,
        ]
        let attributedText = NSAttributedString(string: text, attributes: attributes)
        let textSize = attributedText.size()
        attributedText.draw(at: NSPoint(
            x: x,
            y: rect.midY - textSize.height / 2
        ))
    }

    private static func textWidth(for text: String) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .medium),
        ]
        return ceil(NSAttributedString(string: text, attributes: attributes).size().width)
    }
}
