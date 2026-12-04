import Foundation

final class DiskMonitor {
    private var previousIO: (read: UInt64, write: UInt64, timestamp: Date)?

    func getCurrentMetrics() -> [DiskMetrics] {
        var metrics: [DiskMetrics] = []

        // 获取所有挂载点
        let fileManager = FileManager.default
        guard let mountedVolumes = fileManager.mountedVolumeURLs(
            includingResourceValuesForKeys: [
                .volumeNameKey,
                .volumeTotalCapacityKey,
                .volumeAvailableCapacityKey
            ]
        ) else {
            return []
        }

        let now = Date()
        let (currentRead, currentWrite) = getDiskIO()

        var readSpeed: UInt64 = 0
        var writeSpeed: UInt64 = 0

        if let prev = previousIO {
            let timeDelta = now.timeIntervalSince(prev.timestamp)
            if timeDelta > 0 {
                let readDelta = currentRead > prev.read ? currentRead - prev.read : 0
                let writeDelta = currentWrite > prev.write ? currentWrite - prev.write : 0

                readSpeed = UInt64(Double(readDelta) / timeDelta)
                writeSpeed = UInt64(Double(writeDelta) / timeDelta)
            }
        }

        previousIO = (currentRead, currentWrite, now)

        for volume in mountedVolumes {
            do {
                let resourceValues = try volume.resourceValues(
                    forKeys: [.volumeNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityKey]
                )

                guard let name = resourceValues.volumeName,
                      let totalCapacity = resourceValues.volumeTotalCapacity,
                      let availableCapacity = resourceValues.volumeAvailableCapacity else {
                    continue
                }

                let total = UInt64(totalCapacity)
                let free = UInt64(availableCapacity)
                let used = total - free

                // 只显示主要磁盘(过滤 Time Machine、网络等)
                let path = volume.path
                guard !path.hasPrefix("/Volumes/com.apple.TimeMachine"),
                      !path.contains("/."),
                      total > 0 else {
                    continue
                }

                let metric = DiskMetrics(
                    name: name,
                    mountPath: path,
                    total: total,
                    used: used,
                    free: free,
                    readSpeed: readSpeed,
                    writeSpeed: writeSpeed
                )

                metrics.append(metric)
            } catch {
                continue
            }
        }

        return metrics
    }

    private func getDiskIO() -> (read: UInt64, write: UInt64) {
        // 通过 sysctl 读取磁盘 I/O 统计
        // 注意:这是系统级统计,不是单个磁盘
        var read: UInt64 = 0
        var write: UInt64 = 0

        // 简化版本:实际应该使用 IOKit 获取更精确的数据
        // 这里返回占位值,完整实现需要 IOKit 的 IOServiceMatching
        return (read, write)
    }
}
