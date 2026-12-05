import Darwin
import Testing
@testable import iMacStatus

@MainActor
@Test func cpuMonitorPublishesPerCoreMetrics() {
    let monitor = CPUMonitor()
    usleep(20_000)
    let metrics = monitor.getCurrentMetrics()

    #expect(metrics.perCoreMetrics.count == metrics.coreCount)
    #expect(metrics.perCoreMetrics.allSatisfy { 0...100 ~= $0.usage })
}

@MainActor
@Test func memoryMonitorPublishesExpectedCategories() {
    let metrics = MemoryMonitor().getCurrentMetrics()

    #expect(metrics.used == metrics.appMemory + metrics.wired + metrics.compressed)
    #expect(metrics.categories.map(\.name) == [
        "App Memory", "Wired", "Compressed", "Cached", "Free",
    ])
}

@MainActor
@Test func networkMonitorKeepsPrimaryInterfaceInDetailedList() {
    let monitor = NetworkMonitor()
    _ = monitor.getCurrentMetrics()

    if let primary = monitor.primaryInterface {
        #expect(monitor.allInterfaces.contains { $0.name == primary.name })
    }
}

@MainActor
@Test func diskMonitorPublishesReturnedVolumes() {
    let monitor = DiskMonitor()
    let disks = monitor.getCurrentMetrics()

    #expect(disks.map(\.mountPoint) == monitor.allDisks.map(\.mountPoint))
    #expect(disks.allSatisfy { $0.used <= $0.total && $0.available <= $0.total })
    if !disks.isEmpty {
        #expect(monitor.history.dataPoints.last != nil)
    }
}

@MainActor
@Test func powerMonitorRecordsSafeOptionalSamples() {
    let monitor = PowerMonitor()
    let metrics = monitor.getCurrentMetrics()

    #expect(monitor.history.dataPoints.last != nil)
    if let watts = metrics.totalWatts {
        #expect(watts.isFinite)
        #expect(watts >= 0)
    }
    #expect(metrics.breakdown?.availableComponents.allSatisfy { $0.watts >= 0 } ?? true)
}

@MainActor
@Test func processMonitorLimitsAndSortsRankings() {
    let monitor = ProcessMonitor()
    monitor.updateProcessList()
    usleep(20_000)
    monitor.updateProcessList()

    #expect(monitor.topCPUProcesses.count <= 10)
    #expect(monitor.topMemoryProcesses.count <= 10)
    #expect(!monitor.topMemoryProcesses.isEmpty || monitor.lastError != nil)
    #expect(zip(monitor.topCPUProcesses, monitor.topCPUProcesses.dropFirst()).allSatisfy {
        $0.cpuUsage >= $1.cpuUsage
    })
    #expect(zip(monitor.topMemoryProcesses, monitor.topMemoryProcesses.dropFirst()).allSatisfy {
        $0.memoryUsage >= $1.memoryUsage
    })
}
