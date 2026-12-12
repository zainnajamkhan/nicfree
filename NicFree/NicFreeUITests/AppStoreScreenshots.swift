//
//  AppStoreScreenshots.swift
//  NicFreeUITests
//

import XCTest

/// Captures the App Store screenshots in listing order, on believable data, unlocked, in
/// US English. Skipped in normal runs; `tools/screenshots.sh` turns it on.
final class AppStoreScreenshots: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
        try XCTSkipUnless(
            ProcessInfo.processInfo.environment["SCREENSHOTS"] == "1",
            "Run through tools/screenshots.sh"
        )
        XCUIDevice.shared.orientation = .portrait
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func button(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", label)).firstMatch
    }

    private func openTab(_ app: XCUIApplication, _ name: String) {
        let inTabBar = app.tabBars.buttons[name]
        (inTabBar.exists ? inTabBar : app.buttons[name].firstMatch).tap()
    }

    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-seedScreenshotData", "-unlockForScreenshots", "-fixedPuzzleForScreenshots",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US"
        ] + extra
        app.launch()
        return app
    }

    /// Scrolls by an exact share of the screen and stops dead, so the shot never depends on momentum.
    private func scroll(_ app: XCUIApplication, by share: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.78))
        let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.78 - share))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: 350, thenHoldForDuration: 0.6)
    }

    /// The tiles to turn on the fixed puzzle, in the order the water runs.
    private let pipes = ["Pipe 1, 1", "Pipe 1, 2", "Pipe 2, 2", "Pipe 2, 3", "Pipe 3, 3", "Pipe 3, 4", "Pipe 4, 4"]

    @MainActor
    func testCaptureListingScreenshots() throws {
        var app = launch(["-eveningForUITests"])

        // 1. Today: the free days, the sprout, the week, the day's mission.
        XCTAssertTrue(app.buttons["craving"].firstMatch.waitForExistence(timeout: 10))
        sleep(1)
        shot("01-today")

        // 2. A craving: breathing, the timer, their own reason.
        app.buttons["craving"].firstMatch.tap()
        sleep(5)
        shot("02-craving")

        // 3. The pipe puzzle, most of the way there.
        app.buttons["tool-water"].tap()
        XCTAssertTrue(app.buttons[pipes[0]].waitForExistence(timeout: 5))
        for pipe in pipes.prefix(5) { app.buttons[pipe].tap() }
        sleep(1)
        shot("03-puzzle")
        app.buttons["closeCraving"].tap()

        // 4. Progress, from the top: milestones and the calendar.
        XCTAssertTrue(button(app, "Log a slip").waitForExistence(timeout: 5))
        openTab(app, "Progress")
        XCTAssertTrue(app.buttons["allMilestones"].waitForExistence(timeout: 5))
        sleep(2)
        shot("04-progress")

        // 5. What sets the cravings off. On iPad it's already on the first screen.
        if UIDevice.current.userInterfaceIdiom == .phone { scroll(app, by: 0.52) }
        sleep(1)
        shot("05-triggers")
        if UIDevice.current.userInterfaceIdiom == .phone { app.swipeDown() }

        // 6. Every milestone.
        app.buttons["allMilestones"].tap()
        sleep(2)
        shot("06-path")

        // 7. A slip, without shame: every free day already had is still there.
        openTab(app, "Today")
        XCTAssertTrue(button(app, "Log a slip").waitForExistence(timeout: 5))
        sleep(1)
        button(app, "Log a slip").tap()
        button(app, "Just a little").tap()
        button(app, "Save").tap()
        XCTAssertTrue(app.staticTexts["Every free day you’ve already had is still there."].waitForExistence(timeout: 3))
        sleep(1)
        shot("07-slip")

        // 8. The plan, a few days in.
        app.terminate()
        app = launch(["-seedEarlyPlanForScreenshots"])
        XCTAssertTrue(app.buttons["craving"].firstMatch.waitForExistence(timeout: 10))
        openTab(app, "Plan")
        sleep(2)
        shot("08-plan")
    }

    /// Captures each tab in one language, for checking a translation's layout by eye. Tabs are
    /// found by position, so it works whatever the labels say. Run with TEST_RUNNER_L10N=<code>.
    @MainActor
    func testTourInLanguage() throws {
        let language = try XCTUnwrap(ProcessInfo.processInfo.environment["L10N"], "Set L10N to a language code")
        let dark = ProcessInfo.processInfo.environment["DARK"] == "1"
        let tag = dark ? "\(language)-dark" : language
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-unlockForScreenshots", "-eveningForUITests", "-AppleLanguages", "(\(language))"]
            + (dark ? ["-forceDarkForUITests"] : [])
        app.launch()

        // By symbol name: iPad puts the tabs in a top bar, which isn't a tab bar element.
        let tabs = ["house.fill", "checklist", "chart.bar.fill"].map { app.buttons[$0].firstMatch }
        XCTAssertTrue(tabs[0].waitForExistence(timeout: 10))
        sleep(1)
        shot("\(tag)-1-today")
        app.swipeUp()
        sleep(1)
        shot("\(tag)-1b-today-down")
        app.swipeUp()
        sleep(1)
        shot("\(tag)-1c-today-end")

        tabs[1].tap()
        sleep(2)
        shot("\(tag)-2-plan")
        app.swipeUp()
        sleep(1)
        shot("\(tag)-2b-plan-down")

        tabs[2].tap()
        sleep(2)
        shot("\(tag)-3-progress")
        for step in ["b", "c", "d"] {
            app.swipeUp()
            sleep(1)
            shot("\(tag)-3\(step)-progress")
        }

        // The craving screen and each tool.
        tabs[0].tap()
        app.buttons["craving"].firstMatch.tap()
        sleep(3)
        shot("\(tag)-4-craving")
        for tool in ["water", "squeeze", "plan"] {
            let button = app.buttons["tool-\(tool)"]
            guard button.exists else { continue }
            button.tap()
            sleep(1)
            shot("\(tag)-4-tool-\(tool)")
        }
        app.buttons["closeCraving"].tap()

        // The evening note.
        app.buttons["evening"].firstMatch.tap()
        sleep(1)
        shot("\(tag)-5-evening")
        app.swipeDown(velocity: .fast)
        sleep(1)

        // Settings, then its first page.
        app.buttons["settings"].firstMatch.tap()
        sleep(1)
        shot("\(tag)-6-settings")
        app.swipeUp()
        sleep(1)
        shot("\(tag)-6b-settings")
    }

    /// Walks the app at a watchable pace while `tools/app-preview.sh` records the screen: the
    /// plan, Today, a craving ridden out with breathing and the puzzle, Progress, then a slip
    /// that keeps every free day. Prints when each part starts, which is where to cut.
    /// Skipped unless PREVIEW is set.
    @MainActor
    func testWalkForAppPreview() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["PREVIEW"] == "1", "Run through tools/app-preview.sh")
        func mark(_ name: String) { print("MARK \(name) \(Date().timeIntervalSince1970)") }

        var app = launch(["-seedEarlyPlanForScreenshots"])
        XCTAssertTrue(app.buttons["craving"].firstMatch.waitForExistence(timeout: 10))
        openTab(app, "Plan")
        sleep(1)
        mark("plan")
        sleep(1)
        scroll(app, by: 0.35)
        sleep(2)
        app.terminate()

        app = launch(["-eveningForUITests"])
        XCTAssertTrue(app.buttons["craving"].firstMatch.waitForExistence(timeout: 10))
        sleep(1)
        mark("today")
        sleep(4)

        mark("craving")
        app.buttons["craving"].firstMatch.tap()
        sleep(6)
        mark("puzzle")
        app.buttons["tool-water"].tap()
        for pipe in pipes { app.buttons[pipe].tap() }
        mark("solved")
        sleep(3)
        button(app, "It passed").tap()
        XCTAssertTrue(button(app, "Done").waitForExistence(timeout: 5))
        sleep(1)
        button(app, "Done").tap()
        if app.buttons["Not now"].waitForExistence(timeout: 4) { app.buttons["Not now"].tap() }

        XCTAssertTrue(button(app, "Log a slip").waitForExistence(timeout: 5))
        openTab(app, "Progress")
        sleep(1)
        mark("progress")
        sleep(1)
        scroll(app, by: 0.52)
        sleep(2)

        openTab(app, "Today")
        sleep(1)
        button(app, "Log a slip").tap()
        sleep(1)
        mark("slip")
        button(app, "Just a little").tap()
        button(app, "Save").tap()
        XCTAssertTrue(app.staticTexts["Every free day you’ve already had is still there."].waitForExistence(timeout: 3))
        mark("saved")
        sleep(4)
    }
}
