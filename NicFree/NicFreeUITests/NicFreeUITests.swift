//
//  NicFreeUITests.swift
//  NicFreeUITests
//

import XCTest

/// Walks the whole first run as a nicotine pouch user, then the screens that follow.
/// Screenshots are attached to the result bundle so the design can be reviewed without
/// tapping through by hand.
final class NicFreeUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
        // The launch tests rotate the device and leave it that way.
        XCUIDevice.shared.orientation = .portrait
    }

    private func snap(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// iPhone shows tabs in a bottom tab bar; iPad shows them as buttons in a top bar.
    private func openTab(_ app: XCUIApplication, _ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let inTabBar = app.tabBars.buttons[name]
        let button = inTabBar.exists ? inTabBar : app.buttons[name].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "No tab named \(name)", file: file, line: line)
        button.tap()
    }

    /// The log sits at the end of Progress.
    private func openLog(_ app: XCUIApplication) {
        openTab(app, "Progress")
        let log = app.buttons["log"]
        XCTAssertTrue(log.waitForExistence(timeout: 8))
        for _ in 0..<8 where !log.isHittable || log.frame.maxY > app.frame.maxY - 170 { app.swipeUp() }
        log.tap()
        XCTAssertTrue(app.navigationBars["Your log"].waitForExistence(timeout: 5))
    }

    /// A row scrolled clear of the craving button and the tab bar, then tapped.
    private func tapRow(_ app: XCUIApplication, _ row: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(row.waitForExistence(timeout: 8), file: file, line: line)
        for _ in 0..<6 where !row.isHittable || row.frame.maxY > app.frame.maxY - 170 { app.swipeUp() }
        row.tap()
    }

    private func tap(_ app: XCUIApplication, _ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", label)).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "No button labelled \(label)", file: file, line: line)
        button.tap()
    }

    /// Like `tap`, but scrolls the button clear of the pinned Continue button first. At the largest
    /// text size an option row can sit underneath it, and a tap there lands on Continue instead.
    private func tapClear(_ app: XCUIApplication, _ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", label)).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "No button labelled \(label)", file: file, line: line)
        let pinned = app.buttons["Continue"]
        for _ in 0..<4 where !button.isHittable || (pinned.exists && button.frame.intersects(pinned.frame)) { app.swipeUp() }
        button.tap()
    }

    /// The whole label, ignoring case. "Done" also appears inside the Home plan card's label once
    /// a step is ticked, so a substring match would find the card instead of the button.
    private func tapExact(_ app: XCUIApplication, _ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons.matching(NSPredicate(format: "label ==[c] %@", label)).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "No button labelled \(label)", file: file, line: line)
        button.tap()
    }

    private func see(_ app: XCUIApplication, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 5), "Expected \(text)", file: file, line: line)
    }

    /// Onboarding with defaults and the given answers, stopping on the plan screen.
    private func onboard(
        _ app: XCUIApplication,
        firstUse: String? = nil,
        moments: [String] = ["Stress"],
        coming: Bool = false,
        setback: String? = nil,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        see(app, "What do you use?", file: file, line: line)
        tap(app, "Nicotine pouches")
        tap(app, "Continue")
        see(app, "How many pouches a day?", file: file, line: line)
        tap(app, "Continue")
        see(app, "How soon after waking do you have your first?", file: file, line: line)
        if let firstUse { tapClear(app, firstUse) }
        tap(app, "Continue")
        see(app, "When do you want one most?", file: file, line: line)
        for moment in moments { tap(app, moment) }
        tap(app, "Continue")
        see(app, "When’s your quit day?", file: file, line: line)
        if coming {
            tap(app, "A day coming up")
            snap("quit day ahead")
            tap(app, "Continue")
        } else {
            tap(app, "Today")
            tap(app, "Continue")
        }
        see(app, "Have you tried to stop before?", file: file, line: line)
        if let setback {
            tap(app, "Yes, I have")
            tap(app, setback)
            tap(app, "Continue")
        } else {
            tap(app, "No, this is my first time")
            tap(app, "Continue")
        }
        see(app, "Why are you stopping?", file: file, line: line)
        tap(app, "Continue")
        see(app, "What do you spend on pouches a week?", file: file, line: line)
        tap(app, "Skip")
    }

    /// A store that will not open must say so, not fall silently into onboarding.
    @MainActor
    func testDamagedStoreIsExplained() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests", "-simulateDamagedStore"]
        app.launch()

        XCTAssertTrue(app.staticTexts["We couldn’t open your saved history"].waitForExistence(timeout: 5))
        snap("00 damaged store")
        tap(app, "Carry on without saving")
        XCTAssertTrue(app.staticTexts["What do you use?"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testPouchUserFirstRun() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests"]
        app.launch()
        try firstRun(app)
    }

    /// Someone who hasn't stopped yet picks a day ahead: no free days are counted, Home says
    /// they're getting ready, and the first plan step is one to do beforehand.
    @MainActor
    func testQuitDayAheadStartsInGettingReady() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests"]
        app.launch()

        onboard(app, coming: true, setback: "Stress")
        see(app, "Here’s your plan")
        XCTAssertTrue(app.staticTexts["Until your quit day, one small step a day to get ready."].exists)
        snap("plan getting ready")
        tap(app, "Let’s go!")
        tap(app, "Not now")

        XCTAssertTrue(app.staticTexts["Your quit day’s coming up. Today’s a good day to get ready."].waitForExistence(timeout: 5))
        let total = app.descendants(matching: .any)["Free days, all time"]
        XCTAssertEqual(Int(total.value as? String ?? ""), 0, "Nothing counts as free before the quit day")
        let planCard = app.descendants(matching: .any)["planCard"]
        XCTAssertTrue(planCard.waitForExistence(timeout: 5))
        XCTAssertTrue(planCard.label.localizedCaseInsensitiveContains("Getting ready"))
        snap("home getting ready")
    }

    /// Later days of the plan are listed but can't be opened before their day, and nothing on
    /// the list says a step was missed.
    @MainActor
    func testPlanListHoldsLaterDaysUntilTheirDay() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests"]
        app.launch()

        onboard(app)
        tap(app, "Let’s go!")
        tap(app, "Not now")

        let planCard = app.descendants(matching: .any)["planCard"]
        XCTAssertTrue(planCard.waitForExistence(timeout: 5))
        planCard.tap()
        XCTAssertTrue(app.staticTexts["The one rule: not one"].waitForExistence(timeout: 5))
        app.buttons["Close"].firstMatch.tap()
        openTab(app, "Plan")
        let path = app.buttons["planPath"]
        XCTAssertTrue(path.waitForExistence(timeout: 5))
        path.tap()
        XCTAssertTrue(app.navigationBars["Your plan"].waitForExistence(timeout: 5))
        // Days after today aren't open yet, and days 4 to 14 wait behind the unlock.
        XCTAssertTrue(app.staticTexts["Opens on day 2"].exists)
        XCTAssertTrue(app.staticTexts["The rest of your 14 days are part of the unlock"].exists)
        snap("plan path locked")
        openTab(app, "Today")
        XCTAssertTrue(planCard.waitForExistence(timeout: 5))
    }

    /// A walk through the plan for review: the path and a few missions, snapped. Day 14, with
    /// the unlock, so every mission can be opened.
    @MainActor
    func testPlanMissionsTour() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests", "-unlockForScreenshots", "-planDayForUITests", "14"]
        app.launch()

        onboard(app, firstUse: "Within 5 minutes", moments: ["Stress", "Drinking"], setback: "One turned into more")
        see(app, "Here’s your plan")
        snap("plan summary")
        tap(app, "Let’s go!")

        let planCard = app.descendants(matching: .any)["planCard"]
        XCTAssertTrue(planCard.waitForExistence(timeout: 5))
        openTab(app, "Plan")
        snap("plan tab")
        app.buttons["planPath"].tap()
        XCTAssertTrue(app.navigationBars["Your plan"].waitForExistence(timeout: 5))
        snap("plan path")

        // Every day is reachable on day 14; each opens its mission from the path.
        for title in ["Clear it out", "Win the first ten minutes", "Know what’s coming", "Ride one wave", "If one happens"] {
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", title)).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 3), title)
            if !row.isHittable { app.swipeUp() }
            row.tap()
            XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "I did it")).firstMatch.waitForExistence(timeout: 3), "\(title) opens")
            snap("mission \(title)")
            app.buttons["Close"].firstMatch.tap()
            XCTAssertTrue(app.navigationBars["Your plan"].waitForExistence(timeout: 3))
        }
    }

    /// Back after three days away: the app asks about them once, and a picked day becomes
    /// a slip that the total reflects.
    @MainActor
    func testCatchUpAfterTimeAway() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-simulateAwayForUITests"]
        app.launch()

        let question = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Any nicotine since")).firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 10))
        snap("Catch-up 01 question")
        let total = app.descendants(matching: .any)["Free days, all time"]
        XCTAssertEqual(total.value as? String, "63")

        tap(app, "Yes, on some days")
        let firstDay = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "^[A-Za-z]{2,4}\\.? ?[0-9]{1,2}$")).firstMatch
        XCTAssertTrue(firstDay.waitForExistence(timeout: 3), "Expected day chips")
        firstDay.tap()
        snap("Catch-up 02 days")
        tap(app, "Save")

        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: question)
        wait(for: [gone], timeout: 5)
        XCTAssertEqual(total.value as? String, "62")
    }

    /// Before the unlock, Progress shows milestones and the last week for free, and crisp
    /// examples of the rest with a button that opens the paywall. Nothing is blurred.
    @MainActor
    func testLockedProgressShowsExamples() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData"]
        app.launch()

        openTab(app, "Progress")
        XCTAssertTrue(app.buttons["allMilestones"].waitForExistence(timeout: 10))
        snap("Locked 01 progress")
        app.buttons["log"].tap()
        XCTAssertTrue(app.navigationBars["Your log"].waitForExistence(timeout: 5))
        snap("Locked 02 log")
        app.navigationBars.buttons.element(boundBy: 0).tap()

        let unlock = app.buttons["See what unlocks"]
        for _ in 0..<6 where !unlock.isHittable { app.swipeUp() }
        XCTAssertTrue(app.staticTexts["What sets cravings off?"].exists)
        snap("Locked 03 examples")
        unlock.tap()
        XCTAssertTrue(app.staticTexts["Unlock NicFree"].waitForExistence(timeout: 5))
    }

    /// A finished free day is celebrated once, then Home is back.
    @MainActor
    func testFreeDayCelebration() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-celebrateForUITests"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Another free day!"].waitForExistence(timeout: 10))
        sleep(2)
        snap("Celebration 01 free day")
        tap(app, "Yay!")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "craving")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Another free day!"].exists)
    }

    @MainActor
    func testMilestoneCelebration() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-celebrateMilestoneForUITests"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Two months free!"].waitForExistence(timeout: 10))
        sleep(2)
        snap("Celebration 02 milestone")
        tap(app, "Yay!")
    }

    /// The unlocked History: the month grid, then the chart. Dragging across the chart, as
    /// when scrolling past it, must not pick a day.
    @MainActor
    func testHistoryChartIsTouchable() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-unlockForScreenshots"]
        app.launch()

        openLog(app)
        snap("History 01 grid")

        let hint = app.staticTexts["So far. Tap a dot to look back."]
        for _ in 0..<6 where !hint.isHittable { app.swipeUp() }
        XCTAssertTrue(hint.exists)
        snap("History 02 chart")

        let chart = app.otherElements["Total days free over time"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 3))
        let from = chart.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
        let to = chart.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0.3)
        XCTAssertFalse(app.buttons["Back to today"].exists, "A drag across the chart picks nothing")
        XCTAssertTrue(hint.exists)
        snap("History 03 chart dragged")
    }

    /// The same walk in dark mode, where contrast problems hide.
    @MainActor
    func testFirstRunInDarkMode() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests", "-forceDarkForUITests"]
        app.launch()
        try firstRun(app, prefix: "Dark ")
    }

    /// The same walk at the largest accessibility text size, where layouts break first.
    @MainActor
    func testFirstRunAtLargestText() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        try firstRun(app, prefix: "XXXL ")
    }

    @MainActor
    private func firstRun(_ app: XCUIApplication, prefix: String = "") throws {
        let snap: (String) -> Void = { self.snap(prefix + $0) }

        // Onboarding offers pouches, not only vaping.
        see(app, "What do you use?")
        snap("01 onboarding form")
        tap(app, "Nicotine pouches")
        tap(app, "Continue")

        see(app, "How many pouches a day?")
        snap("02 onboarding amount, pouches")
        tap(app, "Continue")
        see(app, "How soon after waking do you have your first?")
        tapClear(app, "Within 30 minutes")
        tap(app, "Continue")
        see(app, "When do you want one most?")
        tap(app, "Stress")
        tap(app, "On my phone")
        snap("02b onboarding moments")
        tap(app, "Continue")
        see(app, "When’s your quit day?")
        tap(app, "Today")
        tap(app, "Continue")
        see(app, "Have you tried to stop before?")
        tap(app, "No, this is my first time")
        tap(app, "Continue")
        see(app, "Why are you stopping?")
        tap(app, "For my health")
        snap("02c onboarding reasons")
        tap(app, "Continue")

        see(app, "What do you spend on pouches a week?")
        let spend = app.textFields["Optional"]
        XCTAssertTrue(spend.waitForExistence(timeout: 5))
        // The keyboard comes up with the screen. At the largest text size it can take a moment.
        if !app.keyboards.firstMatch.waitForExistence(timeout: 3) { spend.tap() }
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        spend.typeText("2000")
        snap("02d onboarding spend")
        tap(app, "Continue")

        see(app, "Here’s your plan")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "a year")).firstMatch.exists, "The spend shows as a yearly figure")
        snap("03 onboarding plan")
        tap(app, "Let’s go!")
        // The paywall comes last. Skipping it is one tap.
        XCTAssertTrue(app.staticTexts["Unlock NicFree"].waitForExistence(timeout: 5), "The paywall closes onboarding")
        snap("03b onboarding paywall")
        tap(app, "Not now")

        // Home.
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "craving")).firstMatch.waitForExistence(timeout: 5))
        snap("04 home")

        // Today's step of the guided plan, free on day 1, opens and can be finished.
        let planCard = app.descendants(matching: .any)["planCard"]
        XCTAssertTrue(planCard.waitForExistence(timeout: 5), "Home offers today's plan step")
        // At large text sizes the card sits under the pinned craving button until scrolled.
        tapRow(app, planCard)
        // The card opens straight into today's mission, which is done by doing it.
        let hold = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", "Hold to commit")).firstMatch
        XCTAssertTrue(hold.waitForExistence(timeout: 5))
        snap("04a plan day 1")
        hold.press(forDuration: 2.2)
        tap(app, "I did it")
        // Finishing goes back to Home, with today's mission ticked.
        XCTAssertTrue(planCard.waitForExistence(timeout: 5))
        XCTAssertTrue(planCard.label.localizedCaseInsensitiveContains("Done"))
        snap("04b plan done")

        // A craving that passes.
        tap(app, "craving")
        sleep(2)
        snap("05 craving")
        tap(app, "It passed")
        snap("06 craving passed")
        // A reason the list misses, in their own words.
        tap(app, "Something else")
        let own = app.textFields["What was it?"]
        XCTAssertTrue(own.waitForExistence(timeout: 3))
        own.typeText("Work emails\n")
        XCTAssertTrue(app.buttons["Work emails"].waitForExistence(timeout: 3), "A typed reason becomes a chip")
        XCTAssertTrue(app.buttons["Work emails"].isSelected)
        snap("06a own reason")
        tapExact(app, "Done")
        if app.buttons["Not now"].waitForExistence(timeout: 5) {
            snap("06b notification primer")
            app.buttons["Not now"].tap()
        }

        // A slip, once Home is back in front.
        sleep(1)
        tapRow(app, app.buttons["Log a slip"])
        tap(app, "Just a little")
        snap("07 slip sheet")
        let save = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Save")).firstMatch
        XCTAssertTrue(save.isHittable, "Save must be reachable without scrolling")
        save.tap()
        XCTAssertTrue(app.staticTexts["Every free day you’ve already had is still there."].waitForExistence(timeout: 3))
        snap("07b slip saved")
        // The confirmation stays until they tap Done; it never vanishes on its own.
        sleep(2)
        XCTAssertTrue(app.staticTexts["Every free day you’ve already had is still there."].exists)
        let done = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Done")).firstMatch
        done.tap()
        let sheetGone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: done)
        wait(for: [sheetGone], timeout: 5)

        // Logged by mistake: it can be removed, and the day is free again.
        let total = app.descendants(matching: .any)["Free days, all time"]
        let before = Int(total.value as? String ?? "") ?? -1
        snap("07d today after a slip")
        tapRow(app, app.buttons["Edit today's slip"])
        tap(app, "Remove this slip")
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 3))
        snap("07c remove slip")
        app.alerts.buttons["Remove it"].tap()
        XCTAssertTrue(app.staticTexts["That day counts as a free day again."].waitForExistence(timeout: 3))
        tapExact(app, "Done")
        XCTAssertTrue(app.buttons["Log a slip"].waitForExistence(timeout: 5))
        XCTAssertEqual(Int(total.value as? String ?? ""), before + 1)

        // Tabs, each checked by what is on screen rather than trusted.
        openTab(app, "Plan")
        XCTAssertTrue(app.buttons["planPath"].waitForExistence(timeout: 5))
        snap("08 plan")
        openTab(app, "Progress")
        app.buttons["allMilestones"].tap()
        XCTAssertTrue(app.navigationBars["Milestones"].waitForExistence(timeout: 5))
        snap("08b milestones")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        snap("09 progress")

        let unlock = app.buttons["See what unlocks"]
        for _ in 0..<14 where !unlock.exists || !unlock.isHittable { app.swipeUp() }
        unlock.tap()
        XCTAssertTrue(app.staticTexts["Unlock NicFree"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Restore purchase"].exists, "Restore must be visible on the paywall")
        sleep(2)
        snap("09b paywall")
        tap(app, "Close")
        openTab(app, "Today")
        sleep(1)
        snap("10 home after a craving and a slip")
    }

    /// The craving screen can be left without choosing anything, and saves nothing.
    @MainActor
    func testCravingScreenCanBeClosedWithTheCross() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests", "-seedScreenshotData"]
        app.launch()

        let cravings = app.descendants(matching: .any)["Cravings beaten"]
        XCTAssertTrue(cravings.waitForExistence(timeout: 8))
        let before = cravings.value as? String

        tap(app, "craving")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "It passed")).firstMatch.waitForExistence(timeout: 5))
        tap(app, "Close")

        XCTAssertTrue(app.buttons["Log a slip"].waitForExistence(timeout: 5))
        XCTAssertEqual(cravings.value as? String, before, "Closing must not record a craving")
    }

    /// Last night's slip can be logged this morning, and lands on yesterday.
    @MainActor
    func testSlipCanBeLoggedForYesterday() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests", "-seedScreenshotData"]
        app.launch()

        tapRow(app, app.buttons["Log a slip"])
        tap(app, "Yesterday")
        tap(app, "Just a little")
        tap(app, "Save")
        XCTAssertTrue(app.staticTexts["Every free day you’ve already had is still there."].waitForExistence(timeout: 3))
        tapExact(app, "Done")

        // Today is untouched, so the link still offers a new slip rather than an edit.
        XCTAssertTrue(app.buttons["Log a slip"].waitForExistence(timeout: 5))
        // And the sprout is thirsty, because yesterday now has a slip.
        XCTAssertTrue(app.staticTexts["Your sprout’s a bit thirsty. A free day will perk it up."].waitForExistence(timeout: 5))
    }

    /// "I used" is logged the moment it's tapped, so closing the details sheet keeps it.
    @MainActor
    func testUsedAfterACravingIsLoggedEvenIfTheSheetIsClosed() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests", "-seedScreenshotData"]
        app.launch()

        tap(app, "craving")
        tap(app, "I used")
        XCTAssertTrue(app.buttons["Remove this slip"].waitForExistence(timeout: 5), "The details sheet opens on the slip that was just logged")
        app.swipeDown(velocity: .fast)

        XCTAssertTrue(app.buttons["Edit today's slip"].waitForExistence(timeout: 5), "Closing the sheet must not lose the slip")
    }

    /// Scrolling through the chart must never pick a day; only a tap on a dot does.
    @MainActor
    func testScrollingOverTheChartSelectsNothing() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshStoreForUITests", "-seedScreenshotData", "-unlockForScreenshots"]
        app.launch()
        openLog(app)

        let hint = app.staticTexts["So far. Tap a dot to look back."]
        XCTAssertTrue(hint.waitForExistence(timeout: 5))
        // Drag across the whole screen, through the chart, a few times.
        for _ in 0..<3 {
            app.swipeUp(velocity: .slow)
            app.swipeDown(velocity: .slow)
        }
        XCTAssertFalse(app.buttons["Back to today"].exists, "Scrolling must not select a day")
    }

    /// Every way to ride out a craving opens, and the puzzle's pipes turn.
    @MainActor
    func testCravingTools() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-unlockForScreenshots"]
        app.launch()

        openTab(app, "Plan")
        tap(app, "craving")
        XCTAssertTrue(app.buttons["Water it"].waitForExistence(timeout: 8))
        sleep(1)
        snap("Tools 01 breathe")
        app.buttons["Water it"].tap()
        let pipe = app.buttons["Pipe 1, 1"]
        XCTAssertTrue(pipe.waitForExistence(timeout: 3))
        pipe.tap()
        snap("Tools 02 water")
        app.buttons["Squeeze"].tap()
        snap("Tools 03 squeeze")
        app.buttons["My plan"].tap()
        snap("Tools 04 plan")
        tap(app, "Close")
    }

    /// Settings is a list that opens pages; the widgets page and every row are there.
    @MainActor
    func testSettings() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-unlockForScreenshots"]
        app.launch()

        XCTAssertTrue(app.buttons["settings"].firstMatch.waitForExistence(timeout: 8))
        app.buttons["settings"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        sleep(1)
        snap("Settings 01")
        for page in ["What I used", "My reasons", "Tough moments"] {
            tap(app, page)
            XCTAssertTrue(app.navigationBars[page].waitForExistence(timeout: 5))
            snap("Settings page \(page)")
            app.navigationBars.buttons.element(boundBy: 0).tap()
            XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        }
        app.swipeUp()
        snap("Settings 02")
        let widgets = app.buttons["Widgets and shortcuts"]
        tapRow(app, widgets)
        XCTAssertTrue(app.staticTexts["Control Center"].waitForExistence(timeout: 5))
        snap("Settings 03 widgets")
    }

    /// The evening note is offered, takes one tap, and shows what was said.
    @MainActor
    func testEveningNote() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-unlockForScreenshots", "-eveningForUITests"]
        app.launch()

        let row = app.buttons["evening"]
        tapRow(app, row)
        tap(app, "Up and down")
        tap(app, "A walk")
        snap("Evening 01")
        tapExact(app, "Done")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.label.contains("Up and down"))
        snap("Evening 02 today")
    }

    /// Past the first 14 days the plan goes on: the mission of the day opens and can be done.
    @MainActor
    func testLaterPlan() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-unlockForScreenshots"]
        app.launch()

        openTab(app, "Plan")
        snap("Later 01 plan")
        tapExact(app, "Start")
        XCTAssertTrue(app.staticTexts["A look back at your week"].waitForExistence(timeout: 5))
        snap("Later 02 look back")
        tap(app, "I did it")
        tapRow(app, app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Days 31 to 90")).firstMatch)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Done")).firstMatch.waitForExistence(timeout: 5))
        snap("Later 03 stretch")
    }

    /// The unlocked Progress tab, top to bottom, and the savings goal.
    @MainActor
    func testProgressAndGoal() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-unlockForScreenshots"]
        app.launch()

        openTab(app, "Progress")
        XCTAssertTrue(app.buttons["allMilestones"].waitForExistence(timeout: 8))
        snap("Progress 01")
        app.swipeUp()
        snap("Progress 02")
        tapRow(app, app.buttons["savingsGoal"])
        let name = app.textFields["What is it?"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Concert ticket")
        app.textFields["Amount"].tap()
        app.textFields["Amount"].typeText("500")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Concert ticket")).firstMatch.waitForExistence(timeout: 5))
        sleep(1)
        snap("Progress 03 goal")
    }

    /// The card after a milestone: share and fixing yesterday are two plain buttons.
    @MainActor
    func testFreeDayCard() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-seedScreenshotData", "-milestoneCardForUITests"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Two months free!"].waitForExistence(timeout: 10))
        snap("Card 01")
        tap(app, "Fix yesterday")
        XCTAssertTrue(app.buttons["Yesterday"].waitForExistence(timeout: 5))
        snap("Card 02 fix yesterday")
        XCTAssertTrue(app.buttons["Yesterday"].isSelected, app.buttons["Yesterday"].debugDescription)
    }
}
