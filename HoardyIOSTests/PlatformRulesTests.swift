import XCTest
@testable import HoardyIOS

@MainActor
final class PlatformRulesTests: XCTestCase {

    private func draft(text: String = "", hashtags: [String] = [], primary: String = "",
                       headline: String = "", description: String = "") -> StudioDraft {
        var draft = StudioDraft()
        draft.text = text
        draft.hashtags = hashtags
        draft.primaryText = primary
        draft.headline = headline
        draft.description = description
        return draft
    }

    func testXCharacterLimit() {
        let long = String(repeating: "a", count: 281)
        let issues = PlatformRules.validate(platform: .x, draft: draft(text: long), imageCount: 1)
        XCTAssertEqual(issues.count, 1)
        XCTAssertEqual(issues.first?.severity, .error)
        XCTAssertTrue(issues.first!.message.contains("281"))

        let premiumIssues = PlatformRules.validate(platform: .x, draft: draft(text: long), imageCount: 1, premium: true)
        XCTAssertTrue(premiumIssues.isEmpty)
    }

    func testXRequiresTextOrImage() {
        let issues = PlatformRules.validate(platform: .x, draft: draft(), imageCount: 0)
        XCTAssertEqual(issues.first?.severity, .error)
        XCTAssertTrue(PlatformRules.validate(platform: .x, draft: draft(), imageCount: 1).isEmpty)
    }

    func testXImageLimit() {
        let issues = PlatformRules.validate(platform: .x, draft: draft(text: "hi"), imageCount: 5)
        XCTAssertEqual(issues.count, 1)
        XCTAssertTrue(issues.first!.message.contains("5"))
    }

    func testInstagramRules() {
        let long = String(repeating: "b", count: 2201)
        var issues = PlatformRules.validate(platform: .instagram, draft: draft(text: long), imageCount: 1)
        XCTAssertEqual(issues.filter { $0.severity == .error }.count, 1)

        issues = PlatformRules.validate(platform: .instagram,
                                        draft: draft(text: "ok", hashtags: Array(repeating: "tag", count: 31)),
                                        imageCount: 1)
        XCTAssertEqual(issues.count, 1)
        XCTAssertEqual(issues.first?.severity, .warning)

        issues = PlatformRules.validate(platform: .instagram, draft: draft(text: "ok"), imageCount: 0)
        XCTAssertEqual(issues.first?.severity, .error)

        issues = PlatformRules.validate(platform: .instagram, draft: draft(text: "ok"), imageCount: 11)
        XCTAssertEqual(issues.first?.severity, .error)
    }

    func testFacebookRules() {
        var issues = PlatformRules.validate(platform: .facebook, draft: draft(), imageCount: 1)
        XCTAssertEqual(issues.first?.severity, .error)

        issues = PlatformRules.validate(platform: .facebook,
                                        draft: draft(headline: String(repeating: "h", count: 256)),
                                        imageCount: 1)
        XCTAssertTrue(issues.contains { $0.severity == .error })

        issues = PlatformRules.validate(platform: .facebook,
                                        draft: draft(primary: String(repeating: "p", count: 126)),
                                        imageCount: 1)
        XCTAssertEqual(issues.filter { $0.severity == .warning }.count, 1)

        issues = PlatformRules.validate(platform: .facebook,
                                        draft: draft(primary: String(repeating: "p", count: 501)),
                                        imageCount: 1)
        XCTAssertTrue(issues.contains { $0.severity == .error })

        issues = PlatformRules.validate(platform: .facebook, draft: draft(primary: "ok"), imageCount: 0)
        XCTAssertTrue(issues.contains { $0.severity == .error })
    }

    func testWhatsAppRules() {
        var issues = PlatformRules.validate(platform: .whatsapp, draft: draft(), imageCount: 1)
        XCTAssertEqual(issues.first?.severity, .error)

        issues = PlatformRules.validate(platform: .whatsapp,
                                        draft: draft(description: String(repeating: "w", count: 91)),
                                        imageCount: 1)
        XCTAssertEqual(issues.first?.severity, .error)

        issues = PlatformRules.validate(platform: .whatsapp, draft: draft(description: "短描述"), imageCount: 2)
        XCTAssertTrue(issues.isEmpty)
    }

    func testComposeIncludesHashtagsAndLink() {
        var x = StudioDraft()
        x.text = "正文"
        x.hashtags = ["摄影", "#灵感"]
        let composed = PlatformRules.compose(platform: .x, draft: x)
        XCTAssertEqual(composed, "正文\n\n#摄影 #灵感")

        var wa = StudioDraft()
        wa.description = "描述"
        wa.linkURL = "https://example.com"
        XCTAssertEqual(PlatformRules.compose(platform: .whatsapp, draft: wa), "描述\n\nhttps://example.com")
    }

    func testBlockingIssuesFilter() {
        let issues = [
            ValidationIssue(message: "a", severity: .warning),
            ValidationIssue(message: "b", severity: .error)
        ]
        XCTAssertEqual(PlatformRules.blockingIssues(issues).count, 1)
    }
}
