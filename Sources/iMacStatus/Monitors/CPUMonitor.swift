import Foundation
import Darwin

@MainActor
final class CPUMonitor {
    let history = HistoryBuffer<CPUMetrics>(maxSize: 60)

    private var previousCPUInfo: (user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)?
    private var previousPerCoreInfo: [CPUTicks] = []
    private let efficiencyCoreCount = CPUMonitor.readEfficiencyCoreCount()

    private struct CPUTicks {
        let user: UInt64
        let system: UInt64
        let idle: UInt64
        let nice: UInt64
    }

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
            return record(CPUMetrics(
                usage: 0, system: 0, user: 0, idle: 100,
                coreCount: Foundation.ProcessInfo.processInfo.processorCount,
                threadCount: Foundation.ProcessInfo.processInfo.activeProcessorCount,
                perCoreMetrics: []
            ))
        }

        var totalUser: UInt64 = 0
        var totalSystem: UInt64 = 0
        var totalIdle: UInt64 = 0
        var totalNice: UInt64 = 0
        var currentPerCoreInfo: [CPUTicks] = []
        currentPerCoreInfo.reserveCapacity(Int(numCPUs))

        // 在 withMemoryRebound 闭包内完成数据读取,避免指针生命周期违规
        for i in 0..<Int(numCPUs) {
            cpuInfo.advanced(by: Int(i) * Int(CPU_STATE_MAX))
                .withMemoryRebound(to: integer_t.self, capacity: Int(CPU_STATE_MAX)) { cpuLoadInfo in
                    let ticks = CPUTicks(
                        user: UInt64(cpuLoadInfo[Int(CPU_STATE_USER)]),
                        system: UInt64(cpuLoadInfo[Int(CPU_STATE_SYSTEM)]),
                        idle: UInt64(cpuLoadInfo[Int(CPU_STATE_IDLE)]),
                        nice: UInt64(cpuLoadInfo[Int(CPU_STATE_NICE)])
                    )
                    currentPerCoreInfo.append(ticks)
                    totalUser += ticks.user
                    totalSystem += ticks.system
                    totalIdle += ticks.idle
                    totalNice += ticks.nice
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
                return record(CPUMetrics(
                    usage: 0, system: 0, user: 0, idle: 100,
                    coreCount: Foundation.ProcessInfo.processInfo.processorCount,
                    threadCount: Foundation.ProcessInfo.processInfo.activeProcessorCount,
                    perCoreMetrics: makePerCoreMetrics(current: currentPerCoreInfo)
                ))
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
        let perCoreMetrics = makePerCoreMetrics(current: currentPerCoreInfo)

        return record(CPUMetrics(
            usage: usage,
            system: system,
            user: user,
            idle: idle,
            coreCount: Foundation.ProcessInfo.processInfo.processorCount,
            threadCount: Foundation.ProcessInfo.processInfo.activeProcessorCount,
            perCoreMetrics: perCoreMetrics
        ))
    }

    private func makePerCoreMetrics(current: [CPUTicks]) -> [PerCoreMetrics] {
        defer { previousPerCoreInfo = current }

        guard previousPerCoreInfo.count == current.count else {
            return current.indices.map { index in
                PerCoreMetrics(
                    coreIndex: index,
                    usage: 0,
                    type: coreType(for: index, totalCoreCount: current.count)
                )
            }
        }

        return current.indices.map { index in
            let currentTicks = current[index]
            let previousTicks = previousPerCoreInfo[index]
            guard currentTicks.user >= previousTicks.user,
                  currentTicks.system >= previousTicks.system,
                  currentTicks.idle >= previousTicks.idle,
                  currentTicks.nice >= previousTicks.nice else {
                return PerCoreMetrics(
                    coreIndex: index,
                    usage: 0,
                    type: coreType(for: index, totalCoreCount: current.count)
                )
            }

            let active = (currentTicks.user - previousTicks.user)
                + (currentTicks.system - previousTicks.system)
                + (currentTicks.nice - previousTicks.nice)
            let idle = currentTicks.idle - previousTicks.idle
            let total = active + idle
            let usage = total > 0 ? Double(active) / Double(total) * 100 : 0
            return PerCoreMetrics(
                coreIndex: index,
                usage: usage,
                type: coreType(for: index, totalCoreCount: current.count)
            )
        }
    }

    private func coreType(for index: Int, totalCoreCount: Int) -> CoreType {
#if arch(arm64)
        guard let efficiencyCoreCount, efficiencyCoreCount > 0 else { return .unknown }
        let boundedEfficiencyCount = min(efficiencyCoreCount, totalCoreCount)
        return index < boundedEfficiencyCount ? .efficiency : .performance
#else
        return .unknown
#endif
    }

    private static func readSysctlInt(_ name: String) -> Int? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0, value > 0 else {
            return nil
        }
        return Int(value)
    }

    private static func readSysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 1 else {
            return nil
        }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else {
            return nil
        }
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }

    private static func readEfficiencyCoreCount() -> Int? {
        var total = 0
        for level in 0..<16 {
            guard let name = readSysctlString("hw.perflevel\(level).name"),
                  let count = readSysctlInt("hw.perflevel\(level).logicalcpu") else {
                continue
            }
            if name.localizedCaseInsensitiveContains("efficiency") {
                total += count
            }
        }
        return total > 0 ? total : nil
    }

    private func record(_ metrics: CPUMetrics) -> CPUMetrics {
        history.append(metrics)
        return metrics
    }
}

