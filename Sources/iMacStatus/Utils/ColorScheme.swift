import SwiftUI

/// 应用配色方案 - 适配深色模式，提供动态颜色
@MainActor
struct AppColorScheme {
    // MARK: - CPU 颜色

    /// 根据 CPU 使用率返回动态颜色
    static func cpuColor(usage: Double) -> Color {
        switch usage {
        case 0..<60:
            return .blue
        case 60..<80:
            return .orange
        default:
            return .red
        }
    }

    /// CPU 颜色（NSColor 版本，用于状态栏）
    static func cpuNSColor(usage: Double) -> NSColor {
        switch usage {
        case 0..<60:
            return .systemBlue
        case 60..<80:
            return .systemOrange
        default:
            return .systemRed
        }
    }

    // MARK: - 内存颜色

    /// 根据内存使用百分比返回动态颜色
    static func memoryColor(percentage: Double) -> Color {
        switch percentage {
        case 0..<60:
            return .green
        case 60..<80:
            return .orange
        default:
            return .red
        }
    }

    /// 内存颜色（NSColor 版本）
    static func memoryNSColor(percentage: Double) -> NSColor {
        switch percentage {
        case 0..<60:
            return .systemGreen
        case 60..<80:
            return .systemOrange
        default:
            return .systemRed
        }
    }

    // MARK: - 网络颜色

    /// 网络活动颜色（下载）
    static var networkDownloadColor: Color {
        .blue
    }

    /// 网络活动颜色（上传）
    static var networkUploadColor: Color {
        .green
    }

    /// 网络颜色（NSColor 版本）
    static var networkNSColor: NSColor {
        .systemBlue
    }

    // MARK: - 磁盘颜色

    /// 根据磁盘使用百分比返回动态颜色
    static func diskColor(percentage: Double) -> Color {
        switch percentage {
        case 0..<80:
            return .purple
        case 80..<90:
            return .orange
        default:
            return .red
        }
    }

    /// 磁盘颜色（NSColor 版本）
    static func diskNSColor(percentage: Double) -> NSColor {
        switch percentage {
        case 0..<80:
            return .systemPurple
        case 80..<90:
            return .systemOrange
        default:
            return .systemRed
        }
    }

    // MARK: - 渐变背景

    /// Popover 顶部渐变背景
    static var gradientBackground: LinearGradient {
        LinearGradient(
            colors: [
                Color.accentColor.opacity(0.15),
                Color.accentColor.opacity(0.05)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// 图表区域渐变填充（从顶到底透明度渐变）
    static func chartGradient(color: Color) -> LinearGradient {
        LinearGradient(
            colors: [
                color.opacity(0.4),
                color.opacity(0.1),
                color.opacity(0.0)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - 卡片样式

    /// 卡片背景色
    static var cardBackground: Color {
        Color(nsColor: .controlBackgroundColor)
    }

    /// 卡片圆角半径
    static let cardCornerRadius: CGFloat = 12

    /// 卡片阴影
    static let cardShadowRadius: CGFloat = 2
}
