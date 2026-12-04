import AppKit
import SwiftUI

/// SF Symbols 图标提供者，支持动态图标和颜色
@MainActor
struct IconProvider {
    // MARK: - CPU 图标

    /// 获取 CPU 图标名称
    static func cpuIcon(usage: Double) -> String {
        let style = Settings.shared.iconStyle
        switch style {
        case .emoji:
            return "⚙️"
        case .sfSymbols:
            // 高负载时使用填充版本
            return usage > 80 ? "cpu.fill" : "cpu"
        }
    }

    /// 获取 CPU 图标颜色
    static func cpuColor(usage: Double) -> NSColor {
        AppColorScheme.cpuNSColor(usage: usage)
    }

    // MARK: - 内存图标

    /// 获取内存图标名称
    static func memoryIcon(percentage: Double) -> String {
        let style = Settings.shared.iconStyle
        switch style {
        case .emoji:
            return "🧠"
        case .sfSymbols:
            return percentage > 80 ? "memorychip.fill" : "memorychip"
        }
    }

    /// 获取内存图标颜色
    static func memoryColor(percentage: Double) -> NSColor {
        AppColorScheme.memoryNSColor(percentage: percentage)
    }

    // MARK: - 网络图标

    /// 获取网络图标名称
    static func networkIcon() -> String {
        let style = Settings.shared.iconStyle
        switch style {
        case .emoji:
            return "🌐"
        case .sfSymbols:
            return "network"
        }
    }

    /// 获取网络图标颜色
    static var networkColor: NSColor {
        AppColorScheme.networkNSColor
    }

    // MARK: - 磁盘图标

    /// 获取磁盘图标名称
    static func diskIcon(percentage: Double) -> String {
        let style = Settings.shared.iconStyle
        switch style {
        case .emoji:
            return "💾"
        case .sfSymbols:
            return percentage > 90 ? "externaldrive.fill.badge.exclamationmark" : "externaldrive"
        }
    }

    /// 获取磁盘图标颜色
    static func diskColor(percentage: Double) -> NSColor {
        AppColorScheme.diskNSColor(percentage: percentage)
    }

    // MARK: - SF Symbols 图标创建

    /// 创建带颜色的 SF Symbol 图标（用于状态栏）
    static func createSymbolImage(
        systemName: String,
        color: NSColor,
        pointSize: CGFloat = 13,
        weight: NSFont.Weight = .regular
    ) -> NSImage? {
        // 使用 SymbolConfiguration 配置图标
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
            .applying(NSImage.SymbolConfiguration(paletteColors: [color]))

        return NSImage(
            systemSymbolName: systemName,
            accessibilityDescription: nil
        )?.withSymbolConfiguration(config)
    }

    // MARK: - 格式化辅助

    /// 根据设置的小数位数格式化数值
    static func formatValue(_ value: Double) -> String {
        let places = Settings.shared.decimalPlaces
        return String(format: "%.\(places)f", value)
    }
}
