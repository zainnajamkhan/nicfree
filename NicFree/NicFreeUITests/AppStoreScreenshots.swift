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

    @MainActor
    func testCaptureListingScreenshots() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-seedScreenshotData", "-unlockForScreenshots",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US"
        ]
        app.launch()

        // 1. Home: the free days, the sprout, the next milestone.
        XCTAssertTrue(button(app, "craving").waitForExistence(timeout: 10))
        sleep(1)
        shot("01-home")

        // 2. A craving: breathing, the timer, their own reason.
        button(app, "craving").tap()
        sleep(5)
        shot("02-craving")
        button(app, "It passed").tap()
        XCTAssertTrue(button(app, "Done").waitForExistence(timeout: 5))
        button(app, "Done").tap()
        if app.buttons["Not now"].waitForExistence(timeout: 5) { app.buttons["Not now"].tap() }

        // 3. The milestone path.
        XCTAssertTrue(button(app, "Log a slip").waitForExistence(timeout: 5))
        openTab(app, "Path")
        sleep(1)
        // From the top, so the sprout card shows under the header.
        app.swipeDown()
        sleep(1)
        shot("03-path")

        // 4. Insights, unlocked.
        openTab(app, "Insights")
        sleep(2)
        shot("04-insights")

        // 5. History, unlocked: the year grid and the total over time.
        openTab(app, "History")
        sleep(2)
        shot("05-history")

        // 6. A slip, without shame: every free day already had is still there.
        openTab(app, "Home")
        XCTAssertTrue(button(app, "Log a slip").waitForExistence(timeout: 5))
        button(app, "Log a slip").tap()
        button(app, "Just a little").tap()
        button(app, "Save").tap()
        XCTAssertTrue(app.staticTexts["Every free day you’ve already had is still there."].waitForExistence(timeout: 3))
        shot("06-slip-unchanged")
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

    /// Walks the app at a watchable pace while `tools/app-preview.sh` records the screen:
    /// a milestone celebration, Home, a craving ridden out, then a slip that keeps every
    /// free day. Skipped unless PREVIEW is set.
    @MainActor
    func testWalkForAppPreview() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["PREVIEW"] == "1", "Run through tools/app-preview.sh")
        let app = XCUIApplication()
        app.launchArguments = [
            "-seedScreenshotData", "-celebrateMilestoneForUITests", "-unlockForScreenshots",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US"
        ]
        app.launch()

        XCTAssertTrue(app.staticTexts["Two months free!"].waitForExistence(timeout: 10))
        sleep(4)
        button(app, "Yay!").tap()

        XCTAssertTrue(button(app, "craving").waitForExistence(timeout: 5))
        sleep(2)
        button(app, "craving").tap()
        sleep(7)
        button(app, "It passed").tap()
        XCTAssertTrue(button(app, "Done").waitForExistence(timeout: 5))
        sleep(2)
        button(app, "Done").tap()
        if app.buttons["Not now"].waitForExistence(timeout: 5) { app.buttons["Not now"].tap() }

        XCTAssertTrue(button(app, "Log a slip").waitForExistence(timeout: 5))
        sleep(1)
        button(app, "Log a slip").tap()
        sleep(1)
        button(app, "Just a little").tap()
        button(app, "Save").tap()
        XCTAssertTrue(app.staticTexts["Every free day you’ve already had is still there."].waitForExistence(timeout: 3))
        sleep(4)
    }
}
