//
//  DemoVideoTests.swift
//  DevDeckIOSUITests
//

import XCTest

/// Drives the app through its demo data so the simulator can record the
/// website's video. Skipped unless run with TEST_RUNNER_DEVDECK_RECORD_DEMO=1
/// (see scripts/record-demo.sh).
final class DemoVideoTests: XCTestCase {
    @MainActor
    func testRecordDemo() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["DEVDECK_RECORD_DEMO"] == "1")

        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-hasSeenIntro", "YES", "-hasRequestedPermissions", "YES"]
        app.launch()
        pause(2.5)

        for title in ["Play/Pause", "Mute", "Keep Awake"] {
            let button = app.buttons[title]
            if button.waitForExistence(timeout: 3) { button.tap() }
            pause(1.4)
        }

        app.swipeLeft()
        pause(3)
        app.swipeRight()
        pause(1.2)

        let kiosk = app.buttons["Kiosk"]
        if kiosk.waitForExistence(timeout: 3) { kiosk.tap() }
        pause(3.5)
        for light in ["Desk Lamp", "Ceiling"] {
            let button = app.buttons[light]
            if button.waitForExistence(timeout: 3) { button.tap() }
            pause(1.4)
        }
        pause(2.5)
    }

    private func pause(_ seconds: Double) {
        Thread.sleep(forTimeInterval: seconds)
    }
}
