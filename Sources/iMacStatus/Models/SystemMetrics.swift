import Foundation

enum CoreType: String, Sendable {
    case performance
    case efficiency
    case unknown
}

struct PerCoreMetrics: Identifiable, Sendable {
    var id: Int { coreIndex }

    let coreIndex: Int
    let usage: Double
    let type: CoreType
}

/// CPU 指标数据
struct CPUMetrics: Sendable {
    let usage: Double          // 总体使用率 (0-100)
    let system: Double         // 系统态使用率
    let user: Double           // 用户态使用率
    let idle: Double           // 空闲率
    let coreCount: Int         // 核心数
    let threadCount: Int       // 线程数
    let perCoreMetrics: [PerCoreMetrics]
}

/// 内存指标数据
struct MemoryMetrics: Sendable {
    let total: UInt64          // 总内存 (bytes)
    let used: UInt64           // 已用内存 (App Memory + Wired + Compressed)
    let free: UInt64           // 空闲内存
    let active: UInt64         // 活跃内存
    let inactive: UInt64       // 非活跃内存
    let wired: UInt64          // 联动内存
    let compressed: UInt64     // 压缩内存
    let appMemory: UInt64      // 应用内存
    let cachedFiles: UInt64    // 缓存文件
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

    var categories: [(name: String, bytes: UInt64)] {
        [
            ("App Memory", appMemory),
            ("Wired", wired),
            ("Compressed", compressed),
            ("Cached", cachedFiles),
            ("Free", free),
        ]
    }
}

/// 网络指标数据
struct NetworkMetrics: Sendable {
    let uploadSpeed: UInt64    // 上传速度 (bytes/s)
    let downloadSpeed: UInt64  // 下载速度 (bytes/s)
    let totalUpload: UInt64    // 总上传量
    let totalDownload: UInt64  // 总下载量
    let interfaceName: String  // 接口名称
}

struct NetworkInterfaceMetrics: Identifiable, Sendable {
    var id: String { name }

    let name: String
    let uploadSpeed: UInt64
    let downloadSpeed: UInt64
    let totalUploaded: UInt64
    let totalDownloaded: UInt64
}

/// 磁盘指标数据
struct DiskMetrics: Identifiable, Sendable {
    var id: String { mountPath }

    let name: String           // 磁盘名称
    let mountPath: String      // 挂载路径
    let total: UInt64          // 总空间 (bytes)
    let used: UInt64           // 已用空间
    let available: UInt64      // 可用空间
    let readSpeed: UInt64?     // 读取速度 (bytes/s)，nil 表示当前不可用
    let writeSpeed: UInt64?    // 写入速度 (bytes/s)，nil 表示当前不可用

    var mountPoint: String { mountPath }
    var free: UInt64 { available }

    var usagePercentage: Double {
        guard total > 0 else { return 0 }
        return Double(used) / Double(total) * 100
    }
}

struct DiskUsageSample: Sendable {
    let usagePercentage: Double
}

/// 功耗分项。IOReport 并非所有系统都公开这些通道，因此每项均可缺失。
struct PowerBreakdown: Sendable {
    let cpuWatts: Double?
    let gpuWatts: Double?
    let aneWatts: Double?
    let memoryWatts: Double?
    let otherWatts: Double?

    var availableComponents: [(name: String, watts: Double)] {
        [
            ("CPU", cpuWatts),
            ("GPU", gpuWatts),
            ("ANE", aneWatts),
            ("内存", memoryWatts),
            ("其它", otherWatts),
        ].compactMap { name, watts in
            watts.map { (name, $0) }
        }
    }
}

/// 系统输入功耗快照。
struct PowerMetrics: Sendable {
    let totalWatts: Double?
    let breakdown: PowerBreakdown?
}
