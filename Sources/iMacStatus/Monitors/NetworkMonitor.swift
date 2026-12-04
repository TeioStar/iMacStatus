import Foundation
import SystemConfiguration

@MainActor
final class NetworkMonitor: ObservableObject {
    let history = HistoryBuffer<NetworkMetrics>(maxSize: 60)
    @Published private(set) var allInterfaces: [NetworkInterfaceMetrics] = []
    @Published private(set) var primaryInterface: NetworkInterfaceMetrics?

    private struct InterfaceSample {
        let upload: UInt64
        let download: UInt64
        let timestamp: Date
    }

    private var previousInterfaceSamples: [String: InterfaceSample] = [:]

    init() {
        // 初始化时读取一次建立基线
        _ = getCurrentMetrics()
    }

    func getCurrentMetrics() -> NetworkMetrics {
        // 每次检查主接口是否变化
        let detectedInterface = NetworkMonitor.getPrimaryInterface() ?? "en0"
        let currentBytes = getAllNetworkBytes()
        let now = Date()

        guard !currentBytes.isEmpty else {
            previousInterfaceSamples = [:]
            allInterfaces = []
            primaryInterface = nil
            return record(NetworkMetrics(
                uploadSpeed: 0,
                downloadSpeed: 0,
                totalUpload: 0,
                totalDownload: 0,
                interfaceName: detectedInterface
            ))
        }

        var nextSamples: [String: InterfaceSample] = [:]
        var interfaceMetrics: [NetworkInterfaceMetrics] = []

        for (name, bytes) in currentBytes {
            var uploadSpeed: UInt64 = 0
            var downloadSpeed: UInt64 = 0

            if let previous = previousInterfaceSamples[name],
               bytes.upload >= previous.upload,
               bytes.download >= previous.download {
                let elapsed = now.timeIntervalSince(previous.timestamp)
                if elapsed > 0 {
                    uploadSpeed = UInt64(Double(bytes.upload - previous.upload) / elapsed)
                    downloadSpeed = UInt64(Double(bytes.download - previous.download) / elapsed)
                }
            }

            nextSamples[name] = InterfaceSample(
                upload: bytes.upload,
                download: bytes.download,
                timestamp: now
            )
            interfaceMetrics.append(NetworkInterfaceMetrics(
                name: name,
                uploadSpeed: uploadSpeed,
                downloadSpeed: downloadSpeed,
                totalUploaded: bytes.upload,
                totalDownloaded: bytes.download
            ))
        }

        previousInterfaceSamples = nextSamples
        allInterfaces = interfaceMetrics.sorted { lhs, rhs in
            if lhs.name == detectedInterface { return true }
            if rhs.name == detectedInterface { return false }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
        primaryInterface = allInterfaces.first(where: { $0.name == detectedInterface })
            ?? allInterfaces.first

        let primary = primaryInterface

        return record(NetworkMetrics(
            uploadSpeed: primary?.uploadSpeed ?? 0,
            downloadSpeed: primary?.downloadSpeed ?? 0,
            totalUpload: primary?.totalUploaded ?? 0,
            totalDownload: primary?.totalDownloaded ?? 0,
            interfaceName: primary?.name ?? detectedInterface
        ))
    }

    private func record(_ metrics: NetworkMetrics) -> NetworkMetrics {
        history.append(metrics)
        return metrics
    }

    private func getAllNetworkBytes() -> [String: (upload: UInt64, download: UInt64)] {
        var result: [String: (upload: UInt64, download: UInt64)] = [:]
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else {
            return [:]
        }

        defer { freeifaddrs(ifaddr) }

        for ptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let iface = ptr.pointee
            let name = String(cString: iface.ifa_name)
            guard name != "lo0",
                  iface.ifa_addr?.pointee.sa_family == UInt8(AF_LINK),
                  (iface.ifa_flags & UInt32(IFF_UP)) != 0,
                  let data = iface.ifa_data else { continue }

            let networkData = data.assumingMemoryBound(to: if_data.self).pointee
            result[name] = (
                upload: UInt64(networkData.ifi_obytes),
                download: UInt64(networkData.ifi_ibytes)
            )
        }

        return result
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
