import AppKit
import Testing
@testable import iMacStatus

@MainActor
@Test func menuBarRendererKeepsTextModeNative() {
    let image = MenuBarRenderer.render(
        mode: .text,
        samples: [10, 20, 30],
        color: .systemBlue,
        maximumValue: 100
    )

    #expect(image == nil)
}

@MainActor
@Test func menuBarRendererCreatesCompactGraphModes() {
    let sparkline = MenuBarRenderer.render(
        mode: .sparkline,
        samples: [10, 30, 20, 60],
        color: .systemBlue,
        maximumValue: 100,
        overlayText: "60%"
    )
    let bars = MenuBarRenderer.render(
        mode: .bar,
        samples: [10, 30, 20, 60],
        color: .systemGreen,
        maximumValue: 100
    )

    #expect(sparkline != nil)
    #expect(bars != nil)
    #expect(sparkline?.size.height == 16)
    #expect(bars?.size == NSSize(width: 44, height: 16))
    #expect((sparkline?.size.width ?? 0) > (bars?.size.width ?? 0))
}

@Test func menuBarDisplayModesHaveStablePersistenceValues() {
    #expect(Settings.MenuBarDisplayMode.allCases.map(\.rawValue) == [
        "text", "sparkline", "bar",
    ])
}
