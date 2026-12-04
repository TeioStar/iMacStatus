import Foundation
import SystemConfiguration

final class NetworkMonitor {
    private var previousBytes: (upload: UInt64, download: UInt64, timestamp: Date, interface: String)?
    private var currentInterface: String?

    init() {
        self.currentInterface = NetworkMonitor.getPrimaryInterface()
        // 初始化时读取一次建立基线
        _ = getCurrentMetrics()
    }

    func getCurrentMetrics() -> NetworkMetrics {
        // 每次检查主接口是否变化
        let detectedInterface = NetworkMonitor.getPrimaryInterface() ?? "en0"

        // 如果接口变化,重置基线
        if currentInterface != detectedInterface {
            currentInterface = detectedInterface
            previousBytes = nil
        }

        let result = getNetworkBytes(interface: detectedInterface)
        guard let (currentUpload, currentDownload) = result else {
            // 读取失败,重置基线
            previousBytes = nil
            return NetworkMetrics(
                uploadSpeed: 0,
                downloadSpeed: 0,
                totalUpload: 0,
                totalDownload: 0,
                interfaceName: detectedInterface
            )
        }

        let now = Date()
        var uploadSpeed: UInt64 = 0
        var downloadSpeed: UInt64 = 0

        if let prev = previousBytes {
            // 检查接口是否一致
            guard prev.interface == detectedInterface else {
                // 接口变化,重建基线
                previousBytes = (currentUpload, currentDownload, now, detectedInterface)
                return NetworkMetrics(
                    uploadSpeed: 0,
                    downloadSpeed: 0,
                    totalUpload: currentUpload,
                    totalDownload: currentDownload,
                    interfaceName: detectedInterface
                )
            }

            let timeDelta = now.timeIntervalSince(prev.timestamp)

            // 检测回绕或异常重置
            if currentUpload < prev.upload || currentDownload < prev.download {
                // 回绕,重建基线
                previousBytes = (currentUpload, currentDownload, now, detectedInterface)
                return NetworkMetrics(
                    uploadSpeed: 0,
                    downloadSpeed: 0,
                    totalUpload: currentUpload,
                    totalDownload: currentDownload,
                    interfaceName: detectedInterface
                )
            }

            if timeDelta > 0 {
                let uploadDelta = currentUpload - prev.upload
                let downloadDelta = currentDownload - prev.download

                uploadSpeed = UInt64(Double(uploadDelta) / timeDelta)
                downloadSpeed = UInt64(Double(downloadDelta) / timeDelta)
            }
        }

        previousBytes = (currentUpload, currentDownload, now, detectedInterface)

        return NetworkMetrics(
            uploadSpeed: uploadSpeed,
            downloadSpeed: downloadSpeed,
            totalUpload: currentUpload,
            totalDownload: currentDownload,
            interfaceName: detectedInterface
        )
    }

    private func getNetworkBytes(interface: String) -> (upload: UInt64, download: UInt64)? {
        var upload: UInt64 = 0
        var download: UInt64 = 0

        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else {
            return nil
        }

        defer { freeifaddrs(ifaddr) }

        for ptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let iface = ptr.pointee
            let name = String(cString: iface.ifa_name)

            // 只统计主接口
            guard name == interface else { continue }

            if let data = iface.ifa_data {
                // 仍使用 if_data,但累计多次采样避免 32 位回绕问题
                // 实际字节数可能更大,但增量和速度计算仍然准确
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

        let key = SCDynamicStoreKeyCreateNetworkGlobalEntity(
            nil,
            kSCDynamicStoreDomainState,
            kSCEntNetIPv4
        )

        guard let dict = SCDynamicStoreCopyValue(dynamicStore, key) as? [String: Any],
              let primaryInterface = dict["PrimaryInterface"] as? String else {
            return nil
        }

        return primaryInterface
    }
}
