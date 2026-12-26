import XCTest

final class HoardyUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func makeApp(reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        var args = ["-HoardyUITest", "-HoardyUITestStubMetadata", "-HoardyUITestAuthPass", "-HoardyUITestSeed"]
        if reset { args.append("-HoardyUITestReset") }
        app.launchArguments = args
        return app
    }

    private func scrollToAndTap(_ element: XCUIElement, in app: XCUIApplication, attempts: Int = 5) {
        var remaining = attempts
        while !element.isHittable && remaining > 0 {
            app.swipeUp()
            remaining -= 1
        }
        XCTAssertTrue(element.isHittable, "element not hittable: \(element)")
        element.tap()
    }

    /// 输入文本并确认字段值，模拟器首次聚焦偶发丢键盘事件时重试一次。
    private func type(_ text: String, into field: XCUIElement) {
        field.tap()
        field.typeText(text)
        if (field.value as? String) != text {
            let current = (field.value as? String) ?? ""
            if !current.isEmpty {
                let deletes = String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count)
                field.typeText(deletes)
            }
            field.typeText(text)
        }
        XCTAssertEqual(field.value as? String, text, "text field did not receive typed text")
    }

    func testLibraryAddAndDetailFlow() {
        let app = makeApp(reset: true)
        app.launch()

        // 首次启动：种子收藏可见
        let seeded = app.staticTexts["街头摄影的三种构图"]
        XCTAssertTrue(seeded.waitForExistence(timeout: 60))

        // 收藏一条新链接（元信息抓取走 stub，不访问网络）
        let addButton = app.buttons["addButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 15))
        addButton.tap()

        let urlField = app.textFields["urlField"]
        XCTAssertTrue(urlField.waitForExistence(timeout: 20))
        type("https://example.com/new-post", into: urlField)

        app.buttons["saveLinkButton"].tap()

        let newRow = app.staticTexts["Stub page for example.com/new-post"]
        XCTAssertTrue(newRow.waitForExistence(timeout: 40))

        // 打开详情：导航栏标题变成收藏标题
        seeded.tap()
        XCTAssertTrue(app.navigationBars["街头摄影的三种构图"].waitForExistence(timeout: 20))

        // 复制链接：应弹出提示
        let copyButton = app.buttons["copyActionButton"]
        XCTAssertTrue(copyButton.waitForExistence(timeout: 15))
        copyButton.tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 15))
        app.alerts.buttons.firstMatch.tap()

        // 返回列表
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(addButton.waitForExistence(timeout: 15))
    }

    func testPrivateSpaceUnlockAndSettingsPersist() {
        let app = makeApp(reset: true)
        app.launch()

        let seeded = app.staticTexts["街头摄影的三种构图"]
        XCTAssertTrue(seeded.waitForExistence(timeout: 60))

        // 设置：打开隐私空间（先归零再打开，避免受上一次运行残留影响）
        app.tabBars.buttons.element(boundBy: 3).tap()
        let privateToggle = app.switches["privateSpaceToggle"]
        XCTAssertTrue(privateToggle.waitForExistence(timeout: 20))
        if !privateToggle.isHittable { app.swipeUp() }
        if (privateToggle.value as? String) == "1" {
            privateToggle.tap()
            XCTAssertEqual(privateToggle.value as? String, "0")
        }
        privateToggle.tap()
        XCTAssertEqual(privateToggle.value as? String, "1", "private space toggle did not turn on")

        // 冷启动后设置仍在（UserDefaults 持久化）
        app.terminate()
        let relaunched = makeApp(reset: false)
        relaunched.launch()
        XCTAssertTrue(relaunched.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 60))
        relaunched.tabBars.buttons.element(boundBy: 3).tap()

        let toggleAfterRelaunch = relaunched.switches["privateSpaceToggle"]
        XCTAssertTrue(toggleAfterRelaunch.waitForExistence(timeout: 20))
        XCTAssertEqual(toggleAfterRelaunch.value as? String, "1", "private space setting did not persist")

        // 回到收藏页，锁定状态下点开隐私空间应出现解锁按钮
        relaunched.tabBars.buttons.element(boundBy: 0).tap()
        let privateButton = relaunched.buttons["privateToggle"]
        XCTAssertTrue(privateButton.waitForExistence(timeout: 20))
        privateButton.tap()
        let unlockButton = relaunched.buttons["unlockPrivateButton"]
        XCTAssertTrue(unlockButton.waitForExistence(timeout: 20))
        unlockButton.tap()
        // stub 认证通过后列表重新可见
        XCTAssertTrue(relaunched.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 30))
    }

    func testStudioProjectCreation() {
        let app = makeApp(reset: true)
        app.launch()

        XCTAssertTrue(app.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 60))

        app.tabBars.buttons.element(boundBy: 2).tap()
        let addProject = app.buttons["addProjectButton"]
        XCTAssertTrue(addProject.waitForExistence(timeout: 20))
        addProject.tap()

        let nameField = app.textFields["projectNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 20))
        type("UI test project", into: nameField)
        app.buttons["saveProjectButton"].tap()

        XCTAssertTrue(app.staticTexts["UI test project"].waitForExistence(timeout: 20))
    }
}
