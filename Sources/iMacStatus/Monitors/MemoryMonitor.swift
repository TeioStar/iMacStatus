import Foundation
import Darwin

@MainActor
final class MemoryMonitor {
    let history = HistoryBuffer<MemoryMetrics>(maxSize: 60)

    func getCurrentMetrics() -> MemoryMetrics {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size
        )

        let hostPort = mach_host_self()
        defer {
            // 释放 host port 的 send right
            mach_port_deallocate(mach_task_self_, hostPort)
        }

        let result = withUnsafeMutablePointer(to: &stats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(
                    hostPort,
                    HOST_VM_INFO64,
                    intPtr,
                    &count
                )
            }
        }

        guard result == KERN_SUCCESS else {
            return record(MemoryMetrics(
                total: 0, used: 0, free: 0,
                active: 0, inactive: 0, wired: 0,
                compressed: 0, appMemory: 0, cachedFiles: 0,
                swapUsed: 0, pressureLevel: 1
            ))
        }

        // 动态获取页面大小 (Intel: 4KB, Apple Silicon: 16KB)
        // 通过 host_page_size 获取,避免直接访问 vm_page_size 全局变量
        var pageSize: vm_size_t = 0
        host_page_size(hostPort, &pageSize)
        let pageSizeBytes = UInt64(pageSize)
        let total = Foundation.ProcessInfo.processInfo.physicalMemory

        let active = UInt64(stats.active_count) * pageSizeBytes
        let inactive = UInt64(stats.inactive_count) * pageSizeBytes
        let wired = UInt64(stats.wire_count) * pageSizeBytes
        let compressed = UInt64(stats.compressor_page_count) * pageSizeBytes
        let free = UInt64(stats.free_count) * pageSizeBytes
        let purgeable = UInt64(stats.purgeable_count) * pageSizeBytes
        let internalPages = UInt64(stats.internal_page_count) * pageSizeBytes

        // App Memory = internal pages - purgeable (Activity Monitor 算法)
        let appMemory = internalPages > purgeable ? internalPages - purgeable : 0

        // 已用内存 = App Memory + Wired + Compressed (与 Activity Monitor 一致)
        let used = appMemory + wired + compressed

        // 获取 swap 信息
        var swapUsed: UInt64 = 0
        var swapInfo = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size

        let swapResult = sysctlbyname(
            "vm.swapusage",
            &swapInfo,
            &size,
            nil,
            0
        )

        if swapResult == 0 {
            swapUsed = swapInfo.xsu_used
        }

        // 获取内存压力级别 (1=正常, 2=警告, 4=严重)
        var pressureLevel: Int32 = 0
        var pressureSize = MemoryLayout<Int32>.size
        sysctlbyname(
            "kern.memorystatus_vm_pressure_level",
            &pressureLevel,
            &pressureSize,
            nil,
            0
        )

        return record(MemoryMetrics(
            total: total,
            used: used,
            free: free,
            active: active,
            inactive: inactive,
            wired: wired,
            compressed: compressed,
            appMemory: appMemory,
            cachedFiles: inactive,
            swapUsed: swapUsed,
            pressureLevel: Int(pressureLevel)
        ))
    }

    private func record(_ metrics: MemoryMetrics) -> MemoryMetrics {
        history.append(metrics)
        return metrics
    }
}
