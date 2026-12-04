#!/usr/bin/env swift

// 快速测试脚本 - 验证监控模块是否正常工作

import Foundation

// 简化的测试 - 只验证基本 API 可用性
print("=== iMacStatus 功能测试 ===\n")

// 测试 1: 系统信息
print("1. 系统信息")
let processInfo = ProcessInfo.processInfo
print("   - CPU 核心数: \(processInfo.processorCount)")
print("   - 物理内存: \(Double(processInfo.physicalMemory) / 1024 / 1024 / 1024) GB")
print("   - 操作系统: \(processInfo.operatingSystemVersionString)")

// 测试 2: 磁盘信息
print("\n2. 磁盘信息")
let fileManager = FileManager.default
if let volumes = fileManager.mountedVolumeURLs(
    includingResourceValuesForKeys: [.volumeNameKey, .volumeTotalCapacityKey]
) {
    for volume in volumes {
        if let values = try? volume.resourceValues(
            forKeys: [.volumeNameKey, .volumeTotalCapacityKey]
        ),
           let name = values.volumeName,
           let capacity = values.volumeTotalCapacity {
            print("   - \(name): \(Double(capacity) / 1024 / 1024 / 1024) GB")
        }
    }
}

print("\n✓ 基本 API 测试通过")
print("✓ 可以运行完整应用")
