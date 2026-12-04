import Foundation
import SystemConfiguration

final class NetworkMonitor {
    private var previousBytes: (upload: UInt64, download: UInt64, timestamp: Date)?
    private let primaryInterface: String

    init() {
        self.primaryInterface = NetworkMonitor.getPrimaryInterface() ?? "en0"
        // 初始化时读取一次
        _ = getCurrentMetrics()
    }

    func getCurrentMetrics() -> NetworkMetrics {
        let (currentUpload, currentDownload) = getNetworkBytes()
        let now = Date()

        var uploadSpeed: UInt64 = 0
        var downloadSpeed: UInt64 = 0

        if let prev = previousBytes {
            let timeDelta = now.timeIntervalSince(prev.timestamp)
            if timeDelta > 0 {
                let uploadDelta = currentUpload > prev.upload ? currentUpload - prev.upload : 0
                let downloadDelta = currentDownload > prev.download ? currentDownload - prev.download : 0

                uploadSpeed = UInt64(Double(uploadDelta) / timeDelta)
                downloadSpeed = UInt64(Double(downloadDelta) / timeDelta)
            }
        }

        previousBytes = (currentUpload, currentDownload, now)

        return NetworkMetrics(
            uploadSpeed: uploadSpeed,
            downloadSpeed: downloadSpeed,
            totalUpload: currentUpload,
            totalDownload: currentDownload,
            interfaceName: primaryInterface
        )
    }

    private func getNetworkBytes() -> (upload: UInt64, download: UInt64) {
        var upload: UInt64 = 0
        var download: UInt64 = 0

        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else {
            return (0, 0)
        }

        defer { freeifaddrs(ifaddr) }

        for ptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let interface = ptr.pointee
            let name = String(cString: interface.ifa_name)

            // 只统计主接口
            guard name == primaryInterface else { continue }

            if let data = interface.ifa_data {
                let networkData = data.assumingMemoryBound(to: if_data.self).pointee
                upload += UInt64(networkData.ifi_obytes)
                download += UInt64(networkData.ifi_ibytes)
            }
        }

        return (upload, download)
    }

    private static func getPrimaryInterface() -> String? {
        guard let dynamicStore = SCDynamicStoreCreate(
            nil,
            "NetworkMonitor" as CFString,
            nil,
            nil
        ) else {
            return nil
        }

        guard let key = SCDynamicStoreKeyCreateNetworkGlobalEntity(
            nil,
            kSCDynamicStoreDomainState,
            kSCEntNetIPv4
        ) as? String else {
            return nil
        }

        guard let dict = SCDynamicStoreCopyValue(dynamicStore, key as CFString) as? [String: Any],
              let primaryInterface = dict["PrimaryInterface"] as? String else {
            return nil
        }

        return primaryInterface
    }
}
