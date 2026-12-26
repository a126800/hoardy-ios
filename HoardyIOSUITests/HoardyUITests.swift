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

    func testLibraryAddAndDetailFlow() {
        let app = makeApp(reset: true)
        app.launch()

        // 首次启动：种子收藏可见
        XCTAssertTrue(app.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 40))

        // 收藏一条新链接（元信息抓取走 stub，不访问网络）
        let addButton = app.buttons["addButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 10))
        addButton.tap()

        let urlField = app.textFields["urlField"]
        XCTAssertTrue(urlField.waitForExistence(timeout: 10))
        urlField.tap()
        urlField.typeText("https://example.com/new-post")

        app.buttons["saveLinkButton"].tap()

        let newRow = app.staticTexts["Stub page for example.com/new-post"]
        XCTAssertTrue(newRow.waitForExistence(timeout: 30))

        // 打开详情、检查笔记与操作按钮
        app.staticTexts["街头摄影的三种构图"].tap()
        XCTAssertTrue(app.textViews["notesEditor"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["deletePostButton"].waitForExistence(timeout: 10))

        // 返回列表
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(addButton.waitForExistence(timeout: 10))
    }

    func testPrivateSpaceRequiresUnlockAndSettingsPersist() {
        let app = makeApp(reset: true)
        app.launch()

        XCTAssertTrue(app.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 40))

        // 设置：打开隐私空间
        app.tabBars.buttons.element(boundBy: 3).tap()
        let privateToggle = app.switches["privateSpaceToggle"]
        XCTAssertTrue(privateToggle.waitForExistence(timeout: 15))
        privateToggle.tap()

        // 冷启动后设置仍在（UserDefaults 持久化）
        app.terminate()
        let relaunched = makeApp(reset: false)
        relaunched.launch()
        XCTAssertTrue(relaunched.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 40))
        relaunched.tabBars.buttons.element(boundBy: 3).tap()

        let toggleAfterRelaunch = relaunched.switches["privateSpaceToggle"]
        XCTAssertTrue(toggleAfterRelaunch.waitForExistence(timeout: 15))
        XCTAssertEqual(toggleAfterRelaunch.value as? String, "1")

        // 回到收藏页，锁定状态下点开隐私空间应出现解锁按钮
        relaunched.tabBars.buttons.element(boundBy: 0).tap()
        let privateButton = relaunched.buttons["privateToggle"]
        XCTAssertTrue(privateButton.waitForExistence(timeout: 15))
        privateButton.tap()
        XCTAssertTrue(relaunched.buttons["unlockPrivateButton"].waitForExistence(timeout: 15))
        relaunched.buttons["unlockPrivateButton"].tap()
        // 验证通过后锁图标区域消失（列表重新可见）
        XCTAssertTrue(relaunched.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 20))
    }

    func testStudioProjectCreation() {
        let app = makeApp(reset: true)
        app.launch()
        XCTAssertTrue(app.staticTexts["街头摄影的三种构图"].waitForExistence(timeout: 40))

        app.tabBars.buttons.element(boundBy: 2).tap()
        let addProject = app.buttons["addProjectButton"]
        XCTAssertTrue(addProject.waitForExistence(timeout: 15))
        addProject.tap()

        let nameField = app.textFields["projectNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 10))
        nameField.tap()
        nameField.typeText("UI test project")
        app.buttons["saveProjectButton"].tap()

        XCTAssertTrue(app.staticTexts["UI test project"].waitForExistence(timeout: 20))
    }
}
