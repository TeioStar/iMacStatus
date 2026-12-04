import Foundation
import Darwin

final class MemoryMonitor {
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
            return MemoryMetrics(
                total: 0, used: 0, free: 0,
                active: 0, inactive: 0, wired: 0,
                compressed: 0, swapUsed: 0
            )
        }

        // 动态获取页面大小 (Intel: 4KB, Apple Silicon: 16KB)
        // 通过 host_page_size 获取,避免直接访问 vm_page_size 全局变量
        var pageSize: vm_size_t = 0
        host_page_size(hostPort, &pageSize)
        let pageSizeBytes = UInt64(pageSize)
        let total = ProcessInfo.processInfo.physicalMemory

        let active = UInt64(stats.active_count) * pageSizeBytes
        let inactive = UInt64(stats.inactive_count) * pageSizeBytes
        let wired = UInt64(stats.wire_count) * pageSizeBytes
        let compressed = UInt64(stats.compressor_page_count) * pageSizeBytes
        let free = UInt64(stats.free_count) * pageSizeBytes

        let used = active + inactive + wired + compressed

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

        return MemoryMetrics(
            total: total,
            used: used,
            free: free,
            active: active,
            inactive: inactive,
            wired: wired,
            compressed: compressed,
            swapUsed: swapUsed
        )
    }
}
