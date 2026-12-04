import Foundation

@MainActor
final class DiskMonitor: ObservableObject {
    @Published private(set) var allDisks: [DiskMetrics] = []

    func getCurrentMetrics() -> [DiskMetrics] {
        var metrics: [DiskMetrics] = []

        // 获取所有挂载点
        let fileManager = FileManager.default
        guard let mountedVolumes = fileManager.mountedVolumeURLs(
            includingResourceValuesForKeys: [
                .volumeNameKey,
                .volumeTotalCapacityKey,
                .volumeAvailableCapacityKey,
                .volumeIsBrowsableKey
            ]
        ) else {
            allDisks = []
            return []
        }

        for volume in mountedVolumes {
            do {
                let resourceValues = try volume.resourceValues(
                    forKeys: [
                        .volumeNameKey,
                        .volumeTotalCapacityKey,
                        .volumeAvailableCapacityKey,
                        .volumeIsBrowsableKey
                    ]
                )

                guard let name = resourceValues.volumeName,
                      let totalCapacity = resourceValues.volumeTotalCapacity,
                      let availableCapacity = resourceValues.volumeAvailableCapacity,
                      let isBrowsable = resourceValues.volumeIsBrowsable,
                      totalCapacity > 0,
                      availableCapacity >= 0 else {
                    continue
                }

                let total = UInt64(totalCapacity)
                let free = UInt64(availableCapacity)
                let used = total > free ? total - free : 0

                // 显示所有可浏览挂载卷，过滤隐藏卷和系统辅助卷。
                let path = volume.path
                guard isBrowsable,
                      !path.hasPrefix("/Volumes/com.apple.TimeMachine"),
                      !path.contains("/."),
                      !path.hasPrefix("/System/Volumes/"),
                      !path.hasPrefix("/private/var/vm") else {
                    continue
                }

                let metric = DiskMetrics(
                    name: name,
                    mountPath: path,
                    total: total,
                    used: used,
                    available: free,
                    readSpeed: nil,
                    writeSpeed: nil
                )

                metrics.append(metric)
            } catch {
                continue
            }
        }

        // 按挂载路径排序,根分区优先
        let sortedMetrics = metrics.sorted { lhs, rhs in
            if lhs.mountPath == "/" { return true }
            if rhs.mountPath == "/" { return false }
            return lhs.name < rhs.name
        }
        // TODO: 使用 IOKit 将块设备 I/O 统计可靠地映射到各挂载卷。
        allDisks = sortedMetrics
        return sortedMetrics
    }
}
