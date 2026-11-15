import XCTest

final class ClassicalGuideUITests: XCTestCase {
    @MainActor func testReadingLayout() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-testing", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(app.buttons["nextWork"].waitForExistence(timeout: 10))
        saveScreenshot("Reading-Home")
        reveal(app.buttons["nextWork"], in: app)
        app.buttons["nextWork"].tap()
        XCTAssertTrue(app.buttons["toggleListened"].waitForExistence(timeout: 5))
        saveScreenshot("Reading-Detail")
        reveal(app.buttons["toggleListened"], in: app)
        XCTAssertTrue(app.buttons["toggleListened"].isHittable)
        saveScreenshot("Reading-Actions")
        reveal(app.buttons["editNote"], in: app)
        XCTAssertTrue(app.buttons["editNote"].isHittable)
        saveScreenshot("Reading-Notes")
        app.buttons["editNote"].tap()
        XCTAssertTrue(app.textViews["noteText"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["saveNote"].isHittable)
        saveScreenshot("Reading-Editor")
    }
    @MainActor func testLearningFlowPersistsAcrossLaunches() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-testing", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(app.buttons["nextWork"].waitForExistence(timeout: 10))
        saveScreenshot("01-Journey")
        tab("曲库", in: app).tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap(); search.typeText("Moonlight")
        let work = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "月光奏鸣曲")).firstMatch
        XCTAssertTrue(work.waitForExistence(timeout: 5))
        work.tap()
        XCTAssertTrue(app.buttons["toggleFavorite"].waitForExistence(timeout: 5))
        app.buttons["toggleFavorite"].tap()
        app.buttons["toggleListened"].tap()
        XCTAssertEqual(app.buttons["toggleListened"].label, "已听过 · 点击撤销")
        saveScreenshot("02-Work")
        app.swipeUp(); app.swipeUp()
        let edit = app.buttons["editNote"]
        if !edit.isHittable { app.swipeUp() }
        edit.tap()
        let editor = app.textViews["noteText"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap(); editor.typeText("Listen to the quiet opening again.")
        app.buttons["saveNote"].tap()
        app.terminate()
        app.launchArguments.removeAll { $0 == "-reset-ui-testing" }
        app.launch()
        tab("我的", in: app).tap()
        XCTAssertTrue(app.staticTexts["月光奏鸣曲"].firstMatch.waitForExistence(timeout: 5))
        app.segmentedControls.buttons["笔记"].tap()
        XCTAssertTrue(app.staticTexts["Listen to the quiet opening again."].waitForExistence(timeout: 5))
        saveScreenshot("03-Collection")
    }
    @MainActor func testEmptySearchAndRecovery() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-testing", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        tab("曲库", in: app).tap()
        let search = app.searchFields.firstMatch
        search.tap(); search.typeText("zzzzzz")
        XCTAssertTrue(app.staticTexts["没有找到作品"].waitForExistence(timeout: 5))
        app.buttons["清除筛选"].tap()
        XCTAssertTrue(app.staticTexts["四季 · 春"].firstMatch.waitForExistence(timeout: 5))
    }
    @MainActor func testLanguageSettingAppliesInstantlyAndPersists() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-testing", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        // Default follows the system language (Chinese here); there is no language switch on home.
        XCTAssertTrue(app.staticTexts["聆听路线"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["languageToggle"].exists)
        app.buttons["openSettings"].tap()
        XCTAssertTrue(app.navigationBars["设置"].waitForExistence(timeout: 5))
        app.buttons["English"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        saveScreenshot("Settings-English")
        app.terminate()
        app.launchArguments.removeAll { $0 == "-reset-ui-testing" }
        app.launch()
        XCTAssertTrue(app.staticTexts["Listening path"].waitForExistence(timeout: 10))
        saveScreenshot("Home-English")
        app.buttons["openSettings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        app.buttons["Follow system"].tap()
        XCTAssertTrue(app.navigationBars["设置"].waitForExistence(timeout: 5))
    }
    @MainActor func testWideLayoutSplitsAtTheFold() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-testing", "-seed-listened", "7", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        let next = app.buttons["nextWork"]
        XCTAssertTrue(next.waitForExistence(timeout: 10))
        let window = app.windows.firstMatch.frame
        try XCTSkipUnless(window.width > window.height, "This simulator did not rotate; the two-pane layout needs a landscape window")
        XCTAssertTrue(app.buttons["openCollection"].waitForExistence(timeout: 5), "Wide layout should be active in landscape")
        let fold = window.midX
        XCTAssertLessThanOrEqual(next.frame.maxX, fold)
        XCTAssertLessThanOrEqual(app.buttons["heroListened"].frame.maxX, fold)
        XCTAssertGreaterThanOrEqual(app.buttons["stage-1"].frame.minX, fold)
        XCTAssertGreaterThanOrEqual(app.buttons["openSettings"].frame.minX, fold)
        saveScreenshot("Home-TwoPane-zh")
    }
    /// App Store screenshots. Language comes from TEST_RUNNER_STORE_LANG (zh/en); TEST_RUNNER_STORE_LANDSCAPE=1 rotates first (iPad).
    @MainActor func testStoreScreenshots() throws {
        let env = ProcessInfo.processInfo.environment
        let en = env["STORE_LANG"] == "en"
        if env["STORE_LANDSCAPE"] == "1" { XCUIDevice.shared.orientation = .landscapeLeft }
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-testing", "-seed-listened", "7",
                               "-AppleLanguages", en ? "(en)" : "(zh-Hans)", "-AppleLocale", en ? "en_US" : "zh_CN"]
        app.launch()
        XCTAssertTrue(app.buttons["nextWork"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1.5)
        saveScreenshot("Store-1-Home")
        app.buttons["nextWork"].tap()
        XCTAssertTrue(app.buttons["toggleListened"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.0)
        saveScreenshot("Store-2-Work")
        app.terminate()
        app.launchArguments.removeAll { $0 == "-reset-ui-testing" }
        app.launch()
        XCTAssertTrue(app.buttons["nextWork"].waitForExistence(timeout: 10))
        let open = app.buttons["openCollection"]
        if open.exists && open.isHittable { open.tap() } else { tab(en ? "My Listening" : "我的", in: app).tap() }
        let listened = app.segmentedControls.buttons[en ? "Listened" : "已听"]
        XCTAssertTrue(listened.waitForExistence(timeout: 5))
        listened.tap()
        Thread.sleep(forTimeInterval: 1.0)
        saveScreenshot("Store-3-Collection")
    }
    /// iOS 26+ may float the tab bar (no TabBar element); fall back to the tab button itself.
    @MainActor private func tab(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let classic = app.tabBars.buttons[name]
        if classic.waitForExistence(timeout: 2) { return classic }
        return app.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch
    }
    @MainActor private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 {
            if element.isHittable { return }
            app.swipeUp()
        }
        XCTFail("无法滚动到操作控件：\(element.identifier)")
    }
    @MainActor private func saveScreenshot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.6) // Let native control transitions settle before capture.
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
