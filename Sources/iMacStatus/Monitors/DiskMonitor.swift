import Foundation
import IOKit
import IOKit.storage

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
                .volumeAvailableCapacityKey,
                .volumeIsLocalKey,
                .volumeIsBrowsableKey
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
                    forKeys: [
                        .volumeNameKey,
                        .volumeTotalCapacityKey,
                        .volumeAvailableCapacityKey,
                        .volumeIsLocalKey,
                        .volumeIsBrowsableKey
                    ]
                )

                guard let name = resourceValues.volumeName,
                      let totalCapacity = resourceValues.volumeTotalCapacity,
                      let availableCapacity = resourceValues.volumeAvailableCapacity,
                      let isLocal = resourceValues.volumeIsLocal,
                      let isBrowsable = resourceValues.volumeIsBrowsable else {
                    continue
                }

                let total = UInt64(totalCapacity)
                let free = UInt64(availableCapacity)
                let used = total - free

                // 只显示本地可浏览的磁盘,过滤网络卷、隐藏卷、系统辅助卷
                let path = volume.path
                guard isLocal,
                      isBrowsable,
                      !path.hasPrefix("/Volumes/com.apple.TimeMachine"),
                      !path.contains("/."),
                      !path.hasPrefix("/System/Volumes/"),
                      !path.hasPrefix("/private/var/vm"),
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

        // 按挂载路径排序,根分区优先
        return metrics.sorted { lhs, rhs in
            if lhs.mountPath == "/" { return true }
            if rhs.mountPath == "/" { return false }
            return lhs.name < rhs.name
        }
    }

    private func getDiskIO() -> (read: UInt64, write: UInt64) {
        guard let matching = IOServiceMatching("IOBlockStorageDriver") else {
            return (read: 0, write: 0)
        }

        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(
            kIOMainPortDefault,
            matching,
            &iterator
        ) == KERN_SUCCESS else {
            return (read: 0, write: 0)
        }
        defer { IOObjectRelease(iterator) }

        var totalRead: UInt64 = 0
        var totalWrite: UInt64 = 0

        while true {
            let service = IOIteratorNext(iterator)
            guard service != 0 else {
                break
            }
            defer { IOObjectRelease(service) }

            var properties: Unmanaged<CFMutableDictionary>?
            guard IORegistryEntryCreateCFProperties(
                service,
                &properties,
                kCFAllocatorDefault,
                0
            ) == KERN_SUCCESS,
            let properties else {
                continue
            }

            let dictionary = properties.takeRetainedValue() as NSDictionary
            guard let statistics = dictionary.object(
                forKey: kIOBlockStorageDriverStatisticsKey
            ) as? NSDictionary else {
                continue
            }

            if let read = statistics.object(
                forKey: kIOBlockStorageDriverStatisticsBytesReadKey
            ) as? NSNumber {
                totalRead += read.uint64Value
            }

            if let write = statistics.object(
                forKey: kIOBlockStorageDriverStatisticsBytesWrittenKey
            ) as? NSNumber {
                totalWrite += write.uint64Value
            }
        }

        return (read: totalRead, write: totalWrite)
    }
}
