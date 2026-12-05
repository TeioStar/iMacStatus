import Foundation
import IOKit

/// 无特权功耗监控器。总功耗来自 AppleSmartBattery，分项来自可选 IOReport。
@MainActor
final class PowerMonitor {
    let history = HistoryBuffer<PowerMetrics>(maxSize: 60)

    private let componentReader = IOReportPowerReader()

    func getCurrentMetrics() -> PowerMetrics {
        let totalWatts = readSystemPower()
        let componentReading = componentReader?.sample()
        let breakdown = makeBreakdown(totalWatts: totalWatts, reading: componentReading)
        let metrics = PowerMetrics(totalWatts: totalWatts, breakdown: breakdown)
        history.append(metrics)
        return metrics
    }

    private func readSystemPower() -> Double? {
        guard let matching = IOServiceMatching("AppleSmartBattery") else {
            return nil
        }
        let service = IOServiceGetMatchingService(kIOMainPortDefault, matching)
        guard service != 0 else {
            return nil
        }
        defer { IOObjectRelease(service) }

        guard let telemetry = IORegistryEntryCreateCFProperty(
            service,
            "PowerTelemetryData" as CFString,
            kCFAllocatorDefault,
            0
        )?.takeRetainedValue() as? NSDictionary else {
            return nil
        }

        if let milliwatts = number(telemetry["SystemPowerIn"]) {
            return validWatts(abs(milliwatts) / 1_000)
        }

        guard let millivolts = number(telemetry["SystemVoltageIn"]),
              let milliamps = number(telemetry["SystemCurrentIn"]) else {
            return nil
        }
        return validWatts(abs(millivolts * milliamps) / 1_000_000)
    }

    private func number(_ value: Any?) -> Double? {
        if let number = value as? NSNumber {
            return number.doubleValue
        }
        if let string = value as? String {
            return Double(string)
        }
        return nil
    }

    private func validWatts(_ value: Double) -> Double? {
        guard value.isFinite, value >= 0 else {
            return nil
        }
        return value
    }

    private func makeBreakdown(
        totalWatts: Double?,
        reading: IOReportPowerReader.Reading?
    ) -> PowerBreakdown? {
        guard let reading else {
            return nil
        }

        let knownComponents = [
            reading.cpuWatts,
            reading.gpuWatts,
            reading.aneWatts,
            reading.memoryWatts,
        ].compactMap { $0 }
        guard !knownComponents.isEmpty else {
            return nil
        }

        let hasCompleteBreakdown = reading.cpuWatts != nil
            && reading.gpuWatts != nil
            && reading.aneWatts != nil
            && reading.memoryWatts != nil
        let otherWatts = hasCompleteBreakdown ? totalWatts.map { total in
            max(0, total - knownComponents.reduce(0, +))
        } : nil
        return PowerBreakdown(
            cpuWatts: reading.cpuWatts,
            gpuWatts: reading.gpuWatts,
            aneWatts: reading.aneWatts,
            memoryWatts: reading.memoryWatts,
            otherWatts: otherWatts
        )
    }
}
