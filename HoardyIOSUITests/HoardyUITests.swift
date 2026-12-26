import XCTest

final class HoardyUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: 工具

    private func makeApp(reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        var args = ["-HoardyUITest", "-HoardyUITestStubMetadata", "-HoardyUITestAuthPass", "-HoardyUITestSeed"]
        if reset { args.append("-HoardyUITestReset") }
        app.launchArguments = args
        return app
    }

    private func waitUntil(_ timeout: TimeInterval = 25, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            usleep(250_000)
        }
        return condition()
    }

    /// 输入文本 → 校验字段值 → 回车收起键盘（键盘会挡住表单里的按钮）。
    private func type(_ text: String, into field: XCUIElement) {
        field.tap()
        let current = (field.value as? String) ?? ""
        if !current.isEmpty {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        }
        field.typeText(text)
        XCTAssertEqual(field.value as? String, text, "text field did not receive typed text")
        field.typeText("\n")
    }

    private func toggleSwitch(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 15))
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
    }

    /// 列表行数按标题元素统计，避免依赖 cell 的内部结构。
    private func rowCount(_ app: XCUIApplication) -> Int {
        app.staticTexts.matching(identifier: "postTitle").count
    }

    // MARK: 主流程

    func testLibraryAddAndDetailFlow() {
        let app = makeApp(reset: true)
        app.launch()

        let seeded = app.staticTexts["街头摄影的三种构图"]
        XCTAssertTrue(seeded.waitForExistence(timeout: 60), "seeded save is not visible on first launch")

        let rowsBefore = rowCount(app)
        XCTAssertGreaterThan(rowsBefore, 0, "list has no rows")

        // 收藏一条新链接（元信息走 stub，不访问网络）
        app.buttons["addButton"].tap()
        let urlField = app.textFields["urlField"]
        XCTAssertTrue(urlField.waitForExistence(timeout: 20), "add-link sheet did not open")
        type("https://example.com/new-post", into: urlField)
        app.buttons["saveLinkButton"].tap()

        XCTAssertTrue(waitUntil(25) { !urlField.exists }, "add-link sheet did not dismiss after save")
        XCTAssertTrue(waitUntil(25) { rowCount(app) == rowsBefore + 1 }, "new save did not appear in the list")

        // 详情页：复制动作在详情页才存在
        seeded.tap()
        let copyButton = app.buttons["copyActionButton"]
        XCTAssertTrue(copyButton.waitForExistence(timeout: 20), "post detail did not open")
        copyButton.tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 15), "copy action did not show a confirmation")
        app.alerts.buttons.firstMatch.tap()

        // 返回列表
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["addButton"].waitForExistence(timeout: 15), "did not return to the library")
    }

    func testPrivateSpaceUnlockAndSettingsPersist() {
        let app = makeApp(reset: true)
        app.launch()

        XCTAssertTrue(app.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 60))

        // 设置页：把隐私空间开关打开（先确认为关闭状态）
        app.tabBars.buttons.element(boundBy: 3).tap()
        let toggle = app.switches["privateSpaceToggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 20))
        if (toggle.value as? String) == "1" {
            toggleSwitch(toggle)
            XCTAssertTrue(waitUntil(10) { (toggle.value as? String) == "0" })
        }
        toggleSwitch(toggle)
        XCTAssertTrue(waitUntil(10) { (toggle.value as? String) == "1" }, "private space toggle did not turn on")

        // 冷启动后设置仍在
        app.terminate()
        let relaunched = makeApp(reset: false)
        relaunched.launch()
        XCTAssertTrue(relaunched.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 60))
        relaunched.tabBars.buttons.element(boundBy: 3).tap()

        let toggleAfterRelaunch = relaunched.switches["privateSpaceToggle"]
        XCTAssertTrue(toggleAfterRelaunch.waitForExistence(timeout: 20))
        XCTAssertEqual(toggleAfterRelaunch.value as? String, "1", "setting did not persist across relaunch")

        // 回到收藏页：锁定状态 → 解锁 → 列表恢复
        relaunched.tabBars.buttons.element(boundBy: 0).tap()
        let privateButton = relaunched.buttons["privateToggle"]
        XCTAssertTrue(privateButton.waitForExistence(timeout: 20))
        privateButton.tap()
        let unlockButton = relaunched.buttons["unlockPrivateButton"]
        XCTAssertTrue(unlockButton.waitForExistence(timeout: 20), "locked private space did not offer unlock")
        unlockButton.tap()
        XCTAssertTrue(relaunched.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 30), "library did not reappear after unlock")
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
        XCTAssertTrue(nameField.waitForExistence(timeout: 20), "studio editor did not open")
        type("UI test project", into: nameField)
        app.buttons["saveProjectButton"].tap()

        XCTAssertTrue(waitUntil(25) { !nameField.exists }, "studio editor did not dismiss")
        XCTAssertTrue(app.staticTexts["UI test project"].waitForExistence(timeout: 20), "created project is not listed")
    }
}
