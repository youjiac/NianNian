import XCTest

final class NianNianUITests: XCTestCase {
    private func pause(_ seconds: Double = 1.0) {
        Thread.sleep(forTimeInterval: seconds)
    }

    @MainActor private func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor private func waitUntil(_ element: XCUIElement, _ predicate: String, timeout: Double) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: predicate), object: element)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    @MainActor private func tab(_ app: XCUIApplication, _ index: Int) {
        let button = app.tabBars.buttons.element(boundBy: index)
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        pause(0.6)
    }

    @MainActor func testDemoFlow() {
        continueAfterFailure = false
        let app = XCUIApplication()
        // 資料建好但不登入，所以第一張是真正的登入畫面
        app.launchArguments = ["-resetData", "-seedDemo", "-demoLoggedOut", "-hideDemoTips"]
        app.launch()

        // 登入
        let user = app.textFields["帳號"]
        XCTAssertTrue(user.waitForExistence(timeout: 10))
        pause(0.8)
        snap("login")
        user.tap()
        user.typeText("demo")
        let secure = app.secureTextFields["密碼"]
        secure.tap()
        secure.typeText("demo1234\n")
        pause(0.6)
        app.buttons["登入"].tap()

        // 今天
        let first = app.staticTexts["阿哲"].firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        pause(1.2)
        snap("today")

        // 名單
        tab(app, 1)
        XCTAssertTrue(app.staticTexts["阿哲"].firstMatch.waitForExistence(timeout: 5))
        pause(0.6)

        // 詳情（LogTip 在這裡展示 TipKit）
        app.staticTexts["阿哲"].firstMatch.tap()
        let kindButton = app.buttons["見面"]
        XCTAssertTrue(kindButton.waitForExistence(timeout: 5))
        pause(1.0)
        snap("detail_tip")

        // 新增互動 → 已逾期的人記完會放彩帶
        kindButton.tap()
        let note = app.textFields["聊了什麼"]
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        note.tap()
        note.typeText("午餐聊了面試")
        pause(0.4)
        app.buttons["記下"].tap()
        pause(0.4)
        snap("confetti")
        pause(1.2)

        // AI：模擬器上多半沒有 Apple Intelligence，就拍 App 實際顯示的狀態
        let opener = app.buttons["開場白"]
        if opener.waitForExistence(timeout: 2) {
            opener.tap()
            pause(1.0)
            snap("cut_begin")   // 等模型回應的空檔由 record.sh 從 gif 剪掉
            let spinner = app.activityIndicators.firstMatch
            if spinner.exists { _ = waitUntil(spinner, "exists == false", timeout: 60) }
            snap("cut_end")
            pause(1.2)
        }
        snap("ai_state")

        // 回顧
        app.navigationBars.buttons.firstMatch.tap()
        tab(app, 2)
        pause(1.0)
        snap("review")
        app.swipeUp()
        pause(0.8)
        app.swipeDown()
        pause(0.5)

        // 設定
        tab(app, 3)
        pause(0.8)
        snap("settings")
    }

    // 檔名以 en_ 開頭的截圖由 record.sh 另外存放，不算進 demo.gif
    @MainActor func testEnglishScreenshots() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-seedDemo", "-hideDemoTips",
                               "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Jason"].firstMatch.waitForExistence(timeout: 10))
        pause(1.5)
        snap("en_today")
        tab(app, 2)
        pause(1.5)
        snap("en_review")
    }
}
