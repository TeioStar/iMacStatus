import Foundation
import Darwin

final class MemoryMonitor {
    func getCurrentMetrics() -> MemoryMetrics {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size
        )

        let result = withUnsafeMutablePointer(to: &stats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(
                    mach_host_self(),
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

        // 在 Apple Silicon 上,page size 固定为 16KB
        let pageSize: UInt64 = 16384
        let total = ProcessInfo.processInfo.physicalMemory

        let active = UInt64(stats.active_count) * pageSize
        let inactive = UInt64(stats.inactive_count) * pageSize
        let wired = UInt64(stats.wire_count) * pageSize
        let compressed = UInt64(stats.compressor_page_count) * pageSize
        let free = UInt64(stats.free_count) * pageSize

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
