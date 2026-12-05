import Darwin
import Foundation

/// 通过动态加载 IOReport 读取可用的 SoC 分项能耗计数器。
/// IOReport 是非公开接口，因此任何初始化或采样失败都会安全降级为无分项数据。
@MainActor
final class IOReportPowerReader {
    struct Reading {
        var cpuWatts: Double?
        var gpuWatts: Double?
        var aneWatts: Double?
        var memoryWatts: Double?
    }

    private typealias CopyChannelsFunction = @convention(c) (
        CFString,
        UnsafeRawPointer?,
        CFIndex,
        CFIndex,
        CFIndex
    ) -> UnsafeRawPointer?
    private typealias CreateSubscriptionFunction = @convention(c) (
        UnsafeRawPointer?,
        UnsafeRawPointer,
        UnsafeMutablePointer<UnsafeRawPointer?>,
        CFIndex,
        UnsafeRawPointer?
    ) -> UnsafeRawPointer?
    private typealias CreateSamplesFunction = @convention(c) (
        UnsafeRawPointer,
        UnsafeRawPointer,
        UnsafeRawPointer?
    ) -> UnsafeRawPointer?
    private typealias CreateDeltaFunction = @convention(c) (
        UnsafeRawPointer,
        UnsafeRawPointer,
        UnsafeRawPointer?
    ) -> UnsafeRawPointer?
    private typealias IntegerValueFunction = @convention(c) (UnsafeRawPointer, CFIndex) -> Int64
    private typealias StringValueFunction = @convention(c) (UnsafeRawPointer) -> Unmanaged<CFString>?
    private typealias IterateFunction = @convention(c) (
        UnsafeRawPointer,
        @convention(block) (UnsafeRawPointer) -> Int32
    ) -> Int32

    private let createSamples: CreateSamplesFunction
    private let createDelta: CreateDeltaFunction
    private let integerValue: IntegerValueFunction
    private let channelName: StringValueFunction
    private let channelUnit: StringValueFunction
    private let iterate: IterateFunction
    private let subscription: UnsafeRawPointer
    private let subscribedChannels: UnsafeRawPointer
    private let requestPointer: UnsafeRawPointer
    private var previousSample: UnsafeRawPointer
    private var previousTime: ContinuousClock.Instant

    init?() {
        guard let handle = dlopen("/usr/lib/libIOReport.dylib", RTLD_NOW),
              let copyPointer = dlsym(handle, "IOReportCopyChannelsInGroup"),
              let subscriptionPointer = dlsym(handle, "IOReportCreateSubscription"),
              let samplesPointer = dlsym(handle, "IOReportCreateSamples"),
              let deltaPointer = dlsym(handle, "IOReportCreateSamplesDelta"),
              let integerPointer = dlsym(handle, "IOReportSimpleGetIntegerValue"),
              let namePointer = dlsym(handle, "IOReportChannelGetChannelName"),
              let unitPointer = dlsym(handle, "IOReportChannelGetUnitLabel"),
              let iteratePointer = dlsym(handle, "IOReportIterate") else {
            return nil
        }

        let copyChannels = unsafeBitCast(copyPointer, to: CopyChannelsFunction.self)
        let createSubscription = unsafeBitCast(
            subscriptionPointer,
            to: CreateSubscriptionFunction.self
        )
        createSamples = unsafeBitCast(samplesPointer, to: CreateSamplesFunction.self)
        createDelta = unsafeBitCast(deltaPointer, to: CreateDeltaFunction.self)
        integerValue = unsafeBitCast(integerPointer, to: IntegerValueFunction.self)
        channelName = unsafeBitCast(namePointer, to: StringValueFunction.self)
        channelUnit = unsafeBitCast(unitPointer, to: StringValueFunction.self)
        iterate = unsafeBitCast(iteratePointer, to: IterateFunction.self)

        guard let copiedChannels = copyChannels("Energy Model" as CFString, nil, 0, 0, 0) else {
            return nil
        }
        let immutableChannels = Unmanaged<CFDictionary>
            .fromOpaque(copiedChannels)
            .takeRetainedValue()
        let request = NSMutableDictionary(dictionary: immutableChannels)
        let requestPointer = UnsafeRawPointer(Unmanaged.passRetained(request).toOpaque())

        var selectedChannels: UnsafeRawPointer?
        guard let subscription = createSubscription(
            nil,
            requestPointer,
            &selectedChannels,
            0,
            nil
        ) else {
            Unmanaged<NSMutableDictionary>.fromOpaque(requestPointer).release()
            return nil
        }

        let subscribedChannels = selectedChannels ?? requestPointer
        guard let firstSample = createSamples(subscription, subscribedChannels, nil) else {
            Unmanaged<NSMutableDictionary>.fromOpaque(requestPointer).release()
            return nil
        }

        self.subscription = subscription
        self.subscribedChannels = subscribedChannels
        self.requestPointer = requestPointer
        previousSample = firstSample
        previousTime = .now
    }

    isolated deinit {
        Unmanaged<AnyObject>.fromOpaque(previousSample).release()
        Unmanaged<NSMutableDictionary>.fromOpaque(requestPointer).release()
    }

    /// 返回上次调用到当前调用之间的平均功耗。macOS 27 上受限的冻结通道会隐藏。
    func sample() -> Reading? {
        let oldSample = previousSample
        guard let newSample = createSamples(subscription, subscribedChannels, nil) else {
            return nil
        }

        let now = ContinuousClock.now
        let interval = (now - previousTime).seconds
        defer {
            Unmanaged<AnyObject>.fromOpaque(oldSample).release()
            previousSample = newSample
            previousTime = now
        }

        guard interval > 0.01,
              let delta = createDelta(oldSample, newSample, nil) else {
            return nil
        }
        defer { Unmanaged<AnyObject>.fromOpaque(delta).release() }

        var cpu = 0.0
        var gpu = 0.0
        var ane = 0.0
        var memory = 0.0

        _ = iterate(delta) { [integerValue, channelName, channelUnit] channel in
            let rawValue = integerValue(channel, 0)
            guard rawValue >= 0 else {
                return 0
            }

            let name = (channelName(channel)?.takeUnretainedValue() as String?) ?? ""
            let unit = (channelUnit(channel)?.takeUnretainedValue() as String?)?
                .trimmingCharacters(in: .whitespaces) ?? "nJ"
            let divisor: Double
            switch unit {
            case "mJ": divisor = 1_000
            case "uJ": divisor = 1_000_000
            default: divisor = 1_000_000_000
            }
            let watts = Double(rawValue) / divisor / interval

            if name.hasSuffix(" Energy") {
                if name.contains("CPU") {
                    cpu += watts
                } else if name.hasPrefix("GPU") {
                    gpu += watts
                }
                return 0
            }

            if name.hasPrefix("ANE") {
                ane += watts
            } else if name.hasPrefix("DRAM") || name.hasPrefix("DCS") || name.hasPrefix("AMCC") {
                memory += watts
            }
            return 0
        }

        // macOS 27 对普通应用冻结了 CPU/ANE/DRAM 的 Energy Model 计数器。
        // 这些值显示为 0 会产生误导，所以只保留仍可靠的 GPU 通道。
        let freezesRestrictedChannels = Foundation.ProcessInfo.processInfo
            .operatingSystemVersion.majorVersion >= 27
        return Reading(
            cpuWatts: freezesRestrictedChannels ? nil : availableWatts(cpu),
            gpuWatts: availableWatts(gpu),
            aneWatts: freezesRestrictedChannels ? nil : availableWatts(ane),
            memoryWatts: freezesRestrictedChannels ? nil : availableWatts(memory)
        )
    }

    private func availableWatts(_ watts: Double) -> Double? {
        watts > 0 && watts.isFinite ? watts : nil
    }
}

private extension Duration {
    var seconds: Double {
        let components = self.components
        return Double(components.seconds) + Double(components.attoseconds) / 1e18
    }
}
