import Foundation
import Darwin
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
        let interfaceIndex = interface.withCString(if_nametoindex)
        guard interfaceIndex > 0 else {
            return nil
        }

        var networkData = ifmibdata()
        var dataSize = MemoryLayout<ifmibdata>.size

        // Older macOS releases expose the per-interface MIB through this
        // sysctl name. Keep it as the primary path requested by the monitor
        // contract, but use the numeric MIB below when the name is absent.
        let sysctlName = "net.link.generic.ifdata.\(interfaceIndex).\(IFDATA_GENERAL)"
        let namedResult = sysctlName.withCString { name in
            withUnsafeMutablePointer(to: &networkData) { dataPointer in
                sysctlbyname(name, dataPointer, &dataSize, nil, 0)
            }
        }

        if namedResult != 0 {
            var mib = [
                CTL_NET,
                PF_LINK,
                NETLINK_GENERIC,
                IFMIB_IFDATA,
                Int32(interfaceIndex),
                IFDATA_GENERAL
            ]
            let mibCount = mib.count
            dataSize = MemoryLayout<ifmibdata>.size
            let mibResult = mib.withUnsafeMutableBufferPointer { mibPointer in
                withUnsafeMutablePointer(to: &networkData) { dataPointer in
                    sysctl(
                        mibPointer.baseAddress,
                        u_int(mibCount),
                        dataPointer,
                        &dataSize,
                        nil,
                        0
                    )
                }
            }

            guard mibResult == 0 else {
                return nil
            }
        }

        return (
            upload: networkData.ifmd_data.ifi_obytes,
            download: networkData.ifmd_data.ifi_ibytes
        )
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
