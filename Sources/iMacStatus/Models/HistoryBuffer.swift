import Foundation

/// 主线程隔离的固定容量环形缓冲区，用于向 SwiftUI 发布最近的监控样本。
@MainActor
final class HistoryBuffer<Value: Sendable>: ObservableObject {
    struct DataPoint: Identifiable, Sendable {
        let id: UUID
        let timestamp: Date
        let value: Value

        init(id: UUID = UUID(), timestamp: Date, value: Value) {
            self.id = id
            self.timestamp = timestamp
            self.value = value
        }
    }

    @Published private(set) var dataPoints: [DataPoint] = []

    let capacity: Int

    private var storage: [DataPoint?]
    private var nextInsertionIndex = 0
    private var storedCount = 0

    init(maxSize: Int = 60) {
        precondition(maxSize > 0, "HistoryBuffer capacity must be greater than zero")
        capacity = maxSize
        storage = Array(repeating: nil, count: maxSize)
    }

    func append(_ value: Value, timestamp: Date = Date()) {
        storage[nextInsertionIndex] = DataPoint(timestamp: timestamp, value: value)
        nextInsertionIndex = (nextInsertionIndex + 1) % capacity
        storedCount = min(storedCount + 1, capacity)
        dataPoints = orderedDataPoints()
    }

    func getRecent(_ count: Int) -> [DataPoint] {
        guard count > 0 else {
            return []
        }
        return Array(dataPoints.suffix(count))
    }

    func clear() {
        storage = Array(repeating: nil, count: capacity)
        nextInsertionIndex = 0
        storedCount = 0
        dataPoints = []
    }

    private func orderedDataPoints() -> [DataPoint] {
        guard storedCount > 0 else {
            return []
        }

        let oldestIndex = storedCount == capacity ? nextInsertionIndex : 0
        return (0..<storedCount).compactMap { offset in
            storage[(oldestIndex + offset) % capacity]
        }
    }
}
