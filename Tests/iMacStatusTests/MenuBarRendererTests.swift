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

@MainActor
@Test func networkRendererKeepsTextAndOverlayWidthsStable() {
    let idle = MenuBarRenderer.renderNetworkText(
        downloadBytesPerSecond: 0,
        uploadBytesPerSecond: 0,
        iconStyle: .sfSymbols
    )
    let busy = MenuBarRenderer.renderNetworkText(
        downloadBytesPerSecond: 9_876_543_210,
        uploadBytesPerSecond: 1_234_567_890,
        iconStyle: .sfSymbols
    )
    let shortOverlay = MenuBarRenderer.render(
        mode: .sparkline,
        samples: [1, 2],
        color: .systemBlue,
        overlayText: "1K/s",
        reservedOverlayWidth: MenuBarRenderer.networkOverlayWidth
    )
    let longOverlay = MenuBarRenderer.render(
        mode: .sparkline,
        samples: [1, 2],
        color: .systemBlue,
        overlayText: "999.9M/s",
        reservedOverlayWidth: MenuBarRenderer.networkOverlayWidth
    )

    #expect(idle.size == busy.size)
    #expect(shortOverlay?.size == longOverlay?.size)
    #expect(shortOverlay?.size.width == MenuBarRenderer.chartSize.width + MenuBarRenderer.networkOverlayWidth)
}

@MainActor
@Test func powerRendererKeepsUnavailableAndNumericWidthsStable() {
    let unavailable = MenuBarRenderer.renderPowerText(watts: nil, iconStyle: .emoji)
    let numeric = MenuBarRenderer.renderPowerText(watts: 123.4, iconStyle: .emoji)

    #expect(unavailable.size == numeric.size)
}

@Test func menuBarDisplayModesHaveStablePersistenceValues() {
    #expect(Settings.MenuBarDisplayMode.allCases.map(\.rawValue) == [
        "text", "sparkline", "bar",
    ])
}
