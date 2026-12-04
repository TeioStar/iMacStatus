import Foundation

enum FormatUtils {
    /// 格式化字节数为易读形式 (KB, MB, GB, TB)
    static func formatBytes(_ bytes: UInt64) -> String {
        let units = ["B", "KB", "MB", "GB", "TB"]
        var value = Double(bytes)
        var unitIndex = 0

        while value >= 1024 && unitIndex < units.count - 1 {
            value /= 1024
            unitIndex += 1
        }

        if unitIndex == 0 {
            return String(format: "%.0f %@", value, units[unitIndex])
        } else {
            return String(format: "%.2f %@", value, units[unitIndex])
        }
    }

    /// 格式化速度 (Bps -> KB/s, MB/s)
    static func formatSpeed(_ bytesPerSecond: UInt64) -> String {
        return formatBytes(bytesPerSecond) + "/s"
    }

    /// 格式化百分比
    static func formatPercentage(_ value: Double) -> String {
        return String(format: "%.1f%%", value)
    }

    /// 格式化为固定宽度的百分比(用于状态栏)
    static func formatCompactPercentage(_ value: Double) -> String {
        if value >= 100 {
            return "100%"
        } else if value >= 10 {
            return String(format: "%.0f%%", value)
        } else {
            return String(format: "%.1f%%", value)
        }
    }
}
