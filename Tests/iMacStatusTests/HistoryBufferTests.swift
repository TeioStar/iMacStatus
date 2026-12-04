import Foundation
import Testing
@testable import iMacStatus

@MainActor
@Test func historyBufferMaintainsChronologicalRingOrder() {
    let history = HistoryBuffer<Int>(maxSize: 3)
    let start = Date(timeIntervalSince1970: 1_000)

    history.append(1, timestamp: start)
    history.append(2, timestamp: start.addingTimeInterval(1))
    history.append(3, timestamp: start.addingTimeInterval(2))
    history.append(4, timestamp: start.addingTimeInterval(3))

    #expect(history.dataPoints.map(\.value) == [2, 3, 4])
    #expect(history.dataPoints.map(\.timestamp) == [
        start.addingTimeInterval(1),
        start.addingTimeInterval(2),
        start.addingTimeInterval(3),
    ])
}

@MainActor
@Test func historyBufferReturnsRecentPointsAndClearsStorage() {
    let history = HistoryBuffer<String>(maxSize: 4)

    history.append("A")
    history.append("B")
    history.append("C")

    #expect(history.getRecent(2).map(\.value) == ["B", "C"])
    #expect(history.getRecent(0).isEmpty)

    history.clear()

    #expect(history.dataPoints.isEmpty)
    #expect(history.getRecent(4).isEmpty)
}
