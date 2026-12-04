import Darwin
import Foundation

struct ProcessInfo: Identifiable, Sendable {
    var id: Int32 { pid }

    let pid: Int32
    let name: String
    let cpuUsage: Double
    let memoryUsage: UInt64
}

@MainActor
final class ProcessMonitor: ObservableObject {
    @Published private(set) var topCPUProcesses: [ProcessInfo] = []
    @Published private(set) var topMemoryProcesses: [ProcessInfo] = []
    @Published private(set) var lastError: String?

    private struct ProcessSample {
        let cpuTime: UInt64
        let timestamp: Date
    }

    private var previousSamples: [Int32: ProcessSample] = [:]

    func updateProcessList(limit: Int = 10) {
        let now = Date()
        let pids = listAllPIDs()
        guard !pids.isEmpty else {
            topCPUProcesses = []
            topMemoryProcesses = []
            lastError = "无法读取进程列表"
            previousSamples = [:]
            return
        }

        var currentSamples: [Int32: ProcessSample] = [:]
        var processes: [ProcessInfo] = []

        for pid in pids where pid > 0 {
            guard let taskInfo = readTaskInfo(for: pid) else { continue }

            let cpuTime = taskInfo.pti_total_user + taskInfo.pti_total_system
            currentSamples[pid] = ProcessSample(cpuTime: cpuTime, timestamp: now)

            var cpuUsage = 0.0
            if let previous = previousSamples[pid], cpuTime >= previous.cpuTime {
                let elapsed = now.timeIntervalSince(previous.timestamp)
                if elapsed > 0 {
                    let cpuSeconds = Double(cpuTime - previous.cpuTime) / 1_000_000_000
                    cpuUsage = min(
                        max(cpuSeconds / elapsed * 100, 0),
                        100 * Double(Foundation.ProcessInfo.processInfo.activeProcessorCount)
                    )
                }
            }

            processes.append(ProcessInfo(
                pid: pid,
                name: processName(for: pid),
                cpuUsage: cpuUsage,
                memoryUsage: taskInfo.pti_resident_size
            ))
        }

        previousSamples = currentSamples
        topCPUProcesses = Array(processes.sorted { lhs, rhs in
            if lhs.cpuUsage == rhs.cpuUsage { return lhs.memoryUsage > rhs.memoryUsage }
            return lhs.cpuUsage > rhs.cpuUsage
        }.prefix(limit))
        topMemoryProcesses = Array(processes.sorted { lhs, rhs in
            if lhs.memoryUsage == rhs.memoryUsage { return lhs.cpuUsage > rhs.cpuUsage }
            return lhs.memoryUsage > rhs.memoryUsage
        }.prefix(limit))
        lastError = processes.isEmpty ? "进程信息受系统权限限制" : nil
    }

    private func listAllPIDs() -> [Int32] {
        let requiredCount = proc_listallpids(nil, 0)
        guard requiredCount > 0 else { return [] }

        let capacity = max(Int(requiredCount) + 32, 128)
        var pids = [pid_t](repeating: 0, count: capacity)
        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        guard count > 0 else { return [] }
        return Array(pids.prefix(Int(count)))
    }

    private func readTaskInfo(for pid: Int32) -> proc_taskinfo? {
        var info = proc_taskinfo()
        let expectedSize = MemoryLayout<proc_taskinfo>.stride
        let bytesRead = withUnsafeMutablePointer(to: &info) { pointer in
            proc_pidinfo(pid, PROC_PIDTASKINFO, 0, pointer, Int32(expectedSize))
        }
        return bytesRead == expectedSize ? info : nil
    }

    private func processName(for pid: Int32) -> String {
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        let length = proc_name(pid, &buffer, UInt32(buffer.count))
        if length > 0 {
            return decodeCString(buffer)
        }

        let pathLength = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        if pathLength > 0 {
            return URL(fileURLWithPath: decodeCString(buffer)).lastPathComponent
        }
        return "PID \(pid)"
    }

    private func decodeCString(_ buffer: [CChar]) -> String {
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }
}
