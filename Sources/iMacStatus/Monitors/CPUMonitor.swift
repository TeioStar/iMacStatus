import Foundation
import Darwin

final class CPUMonitor {
    private var previousCPUInfo: (user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)?

    init() {
        // 初始化时读取一次数据,为计算差值做准备
        _ = getCurrentMetrics()
    }

    func getCurrentMetrics() -> CPUMetrics {
        var cpuInfo = processor_info_array_t(bitPattern: 0)
        var numCPUInfo: mach_msg_type_number_t = 0
        var numCPUs: natural_t = 0

        let hostPort = mach_host_self()
        defer {
            // 释放 host port 的 send right
            mach_port_deallocate(mach_task_self_, hostPort)
        }

        let result = host_processor_info(
            hostPort,
            PROCESSOR_CPU_LOAD_INFO,
            &numCPUs,
            &cpuInfo,
            &numCPUInfo
        )

        guard result == KERN_SUCCESS, let cpuInfo = cpuInfo else {
            return CPUMetrics(
                usage: 0, system: 0, user: 0, idle: 100,
                coreCount: ProcessInfo.processInfo.processorCount,
                threadCount: ProcessInfo.processInfo.activeProcessorCount
            )
        }

        var totalUser: UInt64 = 0
        var totalSystem: UInt64 = 0
        var totalIdle: UInt64 = 0
        var totalNice: UInt64 = 0

        // 在 withMemoryRebound 闭包内完成数据读取,避免指针生命周期违规
        for i in 0..<Int(numCPUs) {
            cpuInfo.advanced(by: Int(i) * Int(CPU_STATE_MAX))
                .withMemoryRebound(to: integer_t.self, capacity: Int(CPU_STATE_MAX)) { cpuLoadInfo in
                    totalUser += UInt64(cpuLoadInfo[Int(CPU_STATE_USER)])
                    totalSystem += UInt64(cpuLoadInfo[Int(CPU_STATE_SYSTEM)])
                    totalIdle += UInt64(cpuLoadInfo[Int(CPU_STATE_IDLE)])
                    totalNice += UInt64(cpuLoadInfo[Int(CPU_STATE_NICE)])
                }
        }

        // 释放内存
        vm_deallocate(
            mach_task_self_,
            vm_address_t(bitPattern: cpuInfo),
            vm_size_t(numCPUInfo) * vm_size_t(MemoryLayout<integer_t>.size)
        )

        // 计算增量,处理 tick 回绕
        let usage: Double
        let system: Double
        let user: Double
        let idle: Double

        if let prev = previousCPUInfo {
            // 检测 tick 回绕或异常重置
            if totalUser < prev.user || totalSystem < prev.system ||
               totalIdle < prev.idle || totalNice < prev.nice {
                // 回绕或重置,重建基线
                previousCPUInfo = (totalUser, totalSystem, totalIdle, totalNice)
                return CPUMetrics(
                    usage: 0, system: 0, user: 0, idle: 100,
                    coreCount: ProcessInfo.processInfo.processorCount,
                    threadCount: ProcessInfo.processInfo.activeProcessorCount
                )
            }

            let deltaUser = totalUser - prev.user
            let deltaSystem = totalSystem - prev.system
            let deltaIdle = totalIdle - prev.idle
            let deltaNice = totalNice - prev.nice
            let deltaTotal = deltaUser + deltaSystem + deltaIdle + deltaNice

            if deltaTotal > 0 {
                user = Double(deltaUser) / Double(deltaTotal) * 100
                system = Double(deltaSystem) / Double(deltaTotal) * 100
                let nice = Double(deltaNice) / Double(deltaTotal) * 100
                idle = Double(deltaIdle) / Double(deltaTotal) * 100
                // 总使用率包含 nice 时间
                usage = user + system + nice
            } else {
                usage = 0
                system = 0
                user = 0
                idle = 100
            }
        } else {
            usage = 0
            system = 0
            user = 0
            idle = 100
        }

        // 保存当前数据供下次计算
        previousCPUInfo = (totalUser, totalSystem, totalIdle, totalNice)

        return CPUMetrics(
            usage: usage,
            system: system,
            user: user,
            idle: idle,
            coreCount: ProcessInfo.processInfo.processorCount,
            threadCount: ProcessInfo.processInfo.activeProcessorCount
        )
    }
}

