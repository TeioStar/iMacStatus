import AppKit

/// 将历史采样渲染为适合菜单栏高度的迷你趋势图。
@MainActor
enum MenuBarRenderer {
    static let chartSize = NSSize(width: 44, height: 16)
    static let networkOverlayWidth: CGFloat = 60
    static let powerOverlayWidth: CGFloat = 43

    private static let networkTextSize = NSSize(width: 166, height: 18)
    private static let powerTextSize = NSSize(width: 73, height: 18)

    static func render(
        mode: Settings.MenuBarDisplayMode,
        samples: [Double],
        color: NSColor,
        maximumValue: Double? = nil,
        overlayText: String? = nil,
        reservedOverlayWidth: CGFloat? = nil
    ) -> NSImage? {
        guard mode != .text else {
            return nil
        }

        let values = samples.isEmpty ? [0] : samples.map { max($0, 0) }
        let scaleMaximum = max(maximumValue ?? values.max() ?? 0, 1)
        let textWidth = reservedOverlayWidth
            ?? overlayText.map { textWidth(for: $0) + 5 }
            ?? 0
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

    /// 固定宽度的网络文字画布，数值列右对齐、单位列固定，避免速率变化推动其它状态项。
    static func renderNetworkText(
        downloadBytesPerSecond: UInt64,
        uploadBytesPerSecond: UInt64,
        iconStyle: Settings.IconStyle
    ) -> NSImage {
        let download = speedColumns(downloadBytesPerSecond)
        let upload = speedColumns(uploadBytesPerSecond)
        let color = IconProvider.networkColor

        let image = NSImage(size: networkTextSize, flipped: false) { rect in
            drawStatusIcon(
                emoji: "🌐",
                symbolName: "network",
                iconStyle: iconStyle,
                color: color,
                in: NSRect(x: rect.minX, y: rect.minY, width: 18, height: rect.height)
            )
            drawSpeedColumns(download, arrow: "↓", x: 21, in: rect, color: color)
            drawSpeedColumns(upload, arrow: "↑", x: 94, in: rect, color: color)
            return true
        }
        image.isTemplate = false
        return image
    }

    /// 固定宽度的功耗文字画布。缺失读数仍占据相同空间。
    static func renderPowerText(watts: Double?, iconStyle: Settings.IconStyle) -> NSImage {
        let color = NSColor.systemOrange
        let image = NSImage(size: powerTextSize, flipped: false) { rect in
            drawStatusIcon(
                emoji: "⚡",
                symbolName: "bolt.fill",
                iconStyle: iconStyle,
                color: color,
                in: NSRect(x: rect.minX, y: rect.minY, width: 18, height: rect.height)
            )

            let value = watts.map { String(format: "%.1f", $0) } ?? "—"
            let valueRect = NSRect(x: 20, y: rect.minY, width: 34, height: rect.height)
            drawRightAligned(value, in: valueRect, color: color)
            drawLeftAligned("W", in: NSRect(x: 58, y: rect.minY, width: 15, height: rect.height), color: color)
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

    private static func drawSpeedColumns(
        _ columns: (value: String, unit: String),
        arrow: String,
        x: CGFloat,
        in rect: NSRect,
        color: NSColor
    ) {
        drawLeftAligned(arrow, in: NSRect(x: x, y: rect.minY, width: 10, height: rect.height), color: color)
        drawRightAligned(columns.value, in: NSRect(x: x + 10, y: rect.minY, width: 31, height: rect.height), color: color)
        drawLeftAligned(columns.unit, in: NSRect(x: x + 44, y: rect.minY, width: 29, height: rect.height), color: color)
    }

    private static func speedColumns(_ bytesPerSecond: UInt64) -> (value: String, unit: String) {
        let units = ["B/s", "K/s", "M/s", "G/s", "T/s", "P/s", "E/s"]
        var value = Double(bytesPerSecond)
        var unitIndex = 0
        while value >= 1000, unitIndex < units.count - 1 {
            value /= 1024
            unitIndex += 1
        }
        let formatted = value < 100 ? String(format: "%.1f", value) : String(format: "%.0f", value)
        return (formatted, units[unitIndex])
    }

    private static func drawStatusIcon(
        emoji: String,
        symbolName: String,
        iconStyle: Settings.IconStyle,
        color: NSColor,
        in rect: NSRect
    ) {
        switch iconStyle {
        case .emoji:
            let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 12)]
            let text = NSAttributedString(string: emoji, attributes: attributes)
            let size = text.size()
            text.draw(at: NSPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2))
        case .sfSymbols:
            guard let image = IconProvider.createSymbolImage(systemName: symbolName, color: color, pointSize: 12) else {
                return
            }
            let size = image.size
            image.draw(
                in: NSRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2, width: size.width, height: size.height)
            )
        }
    }

    private static func drawRightAligned(_ text: String, in rect: NSRect, color: NSColor) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .right
        drawText(text, in: rect, color: color, paragraph: paragraph)
    }

    private static func drawLeftAligned(_ text: String, in rect: NSRect, color: NSColor) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .left
        drawText(text, in: rect, color: color, paragraph: paragraph)
    }

    private static func drawText(
        _ text: String,
        in rect: NSRect,
        color: NSColor,
        paragraph: NSParagraphStyle
    ) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular),
            .foregroundColor: color,
            .paragraphStyle: paragraph,
        ]
        let attributedText = NSAttributedString(string: text, attributes: attributes)
        let height = attributedText.size().height
        attributedText.draw(in: NSRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height))
    }

    private static func textWidth(for text: String) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .medium),
        ]
        return ceil(NSAttributedString(string: text, attributes: attributes).size().width)
    }
}
