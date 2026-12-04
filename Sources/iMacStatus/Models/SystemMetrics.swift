import Foundation

/// CPU 指标数据
struct CPUMetrics {
    let usage: Double          // 总体使用率 (0-100)
    let system: Double         // 系统态使用率
    let user: Double           // 用户态使用率
    let idle: Double           // 空闲率
    let coreCount: Int         // 核心数
    let threadCount: Int       // 线程数
}

/// 内存指标数据
struct MemoryMetrics {
    let total: UInt64          // 总内存 (bytes)
    let used: UInt64           // 已用内存 (App Memory + Wired + Compressed)
    let free: UInt64           // 空闲内存
    let active: UInt64         // 活跃内存
    let inactive: UInt64       // 非活跃内存
    let wired: UInt64          // 联动内存
    let compressed: UInt64     // 压缩内存
    let swapUsed: UInt64       // 交换区使用
    let pressureLevel: Int     // 内存压力 (1=正常, 2=警告, 4=严重)

    var usagePercentage: Double {
        guard total > 0 else { return 0 }
        return Double(used) / Double(total) * 100
    }

    var pressureStatus: String {
        switch pressureLevel {
        case 1: return "正常"
        case 2: return "警告"
        case 4: return "严重"
        default: return "未知"
        }
    }
}

/// 网络指标数据
struct NetworkMetrics {
    let uploadSpeed: UInt64    // 上传速度 (bytes/s)
    let downloadSpeed: UInt64  // 下载速度 (bytes/s)
    let totalUpload: UInt64    // 总上传量
    let totalDownload: UInt64  // 总下载量
    let interfaceName: String  // 接口名称
}

/// 磁盘指标数据
struct DiskMetrics {
    let name: String           // 磁盘名称
    let mountPath: String      // 挂载路径
    let total: UInt64          // 总空间 (bytes)
    let used: UInt64           // 已用空间
    let free: UInt64           // 可用空间
    let readSpeed: UInt64      // 读取速度 (bytes/s)
    let writeSpeed: UInt64     // 写入速度 (bytes/s)

    var usagePercentage: Double {
        guard total > 0 else { return 0 }
        return Double(used) / Double(total) * 100
    }
}
