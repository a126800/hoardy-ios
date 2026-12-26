import XCTest
@testable import HoardyIOS

final class MetadataParserTests: XCTestCase {

    private let html = """
    <html><head>
    <title>Fallback title</title>
    <link rel="canonical" href="https://example.com/canonical-post">
    <meta property="og:title" content="街头摄影 &amp; 光影">
    <meta property="og:description" content="关于留白与人物关系的笔记">
    <meta property="og:image" content="/images/cover.png">
    <meta property="og:site_name" content="Example Studio">
    <meta property="article:author" content="@hoardy">
    <meta name="twitter:title" content="Twitter title">
    </head><body><p>hello</p></body></html>
    """

    func testParsesOpenGraphTags() {
        let base = URL(string: "https://example.com/post/1")!
        let metadata = HTMLMetadataParser.parse(html: html, baseURL: base)
        XCTAssertEqual(metadata.title, "街头摄影 & 光影")
        XCTAssertEqual(metadata.summary, "关于留白与人物关系的笔记")
        XCTAssertEqual(metadata.author, "hoardy")
        XCTAssertEqual(metadata.siteName, "Example Studio")
        XCTAssertEqual(metadata.imageURL, "https://example.com/images/cover.png")
        XCTAssertEqual(metadata.canonicalURL, "https://example.com/canonical-post")
    }

    func testFallsBackToTitleTagAndHost() {
        let base = URL(string: "https://example.org/x")!
        let metadata = HTMLMetadataParser.parse(html: "<html><head><title>Only  Title</title></head></html>", baseURL: base)
        XCTAssertEqual(metadata.title, "Only Title")
        XCTAssertEqual(metadata.siteName, "example.org")
        XCTAssertEqual(metadata.canonicalURL, "https://example.org/x")
    }

    func testEmptyDocumentFallsBackToHost() {
        let base = URL(string: "https://www.example.net/path")!
        let metadata = HTMLMetadataParser.parse(html: "<html></html>", baseURL: base)
        XCTAssertEqual(metadata.title, "example.net")
        XCTAssertEqual(metadata.summary, "")
    }

    func testDecodesNumericEntities() {
        let decoded = HTMLMetadataParser.decodeEntities("&#20320;&#22909; &#x4E16;&#x754C; &amp;")
        XCTAssertEqual(decoded, "你好 世界 &")
    }

    func testAttributeParsingHandlesQuotes() {
        let attrs = HTMLMetadataParser.attributes(in: "<meta property='og:title' content=\"A \\\"quoted\\\" title\">")
        XCTAssertEqual(attrs["property"], "og:title")
        XCTAssertNotNil(attrs["content"])
    }

    func testCanonicalizeStripsTrackingAndWww() {
        XCTAssertEqual(URLTools.canonicalize("https://www.Example.com/Post/?utm_source=x&id=7#frag"),
                       "https://example.com/Post?id=7")
        XCTAssertEqual(URLTools.canonicalize("http://example.com/"), "https://example.com")
        XCTAssertEqual(URLTools.displayHost("https://www.example.com/a"), "example.com")
    }

    func testNormalizeAddsScheme() {
        XCTAssertEqual(URLTools.normalize("example.com/a")?.absoluteString, "https://example.com/a")
        XCTAssertNil(URLTools.normalize("   "))
    }

    func testStubFetcherIsDeterministic() async throws {
        let fetcher = StubMetadataFetcher()
        let url = URL(string: "https://example.com/stub")!
        let first = try await fetcher.fetch(url: url)
        let second = try await fetcher.fetch(url: url)
        XCTAssertEqual(first, second)
        XCTAssertTrue(first.title.contains("example.com"))
        XCTAssertEqual(first.canonicalURL, url.absoluteString)
    }
}
