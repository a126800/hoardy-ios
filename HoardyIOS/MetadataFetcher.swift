import Foundation
import CoreFoundation

// MARK: - 网页元信息

struct LinkMetadata: Equatable {
    var title: String
    var summary: String
    var author: String
    var siteName: String
    var imageURL: String?
    var canonicalURL: String
}

enum FetchFailure: LocalizedError {
    case invalidURL
    case badStatus(Int)
    case emptyDocument
    case transport(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .badStatus(let code): return "HTTP \(code)"
        case .emptyDocument: return "Empty document"
        case .transport(let message): return message
        }
    }
}

// MARK: - HTML 元信息解析

enum HTMLMetadataParser {

    static func parse(html: String, baseURL: URL) -> LinkMetadata {
        let meta = metaTags(in: html)
        let pageTitle = firstMatch(pattern: "<title[^>]*>([\\s\\S]*?)</title>", in: html)
        let canonical = canonicalLink(in: html)

        let title = firstNonEmpty([
            meta["og:title"],
            meta["twitter:title"],
            pageTitle
        ]) ?? URLTools.displayHost(baseURL.absoluteString)

        let summary = firstNonEmpty([
            meta["og:description"],
            meta["twitter:description"],
            meta["description"]
        ]) ?? ""

        let author = firstNonEmpty([
            meta["author"],
            meta["article:author"],
            meta["og:article:author"],
            meta["twitter:creator"],
            meta["twitter:creator:id"]
        ]) ?? ""

        let siteName = firstNonEmpty([
            meta["og:site_name"],
            meta["application-name"]
        ]) ?? URLTools.displayHost(baseURL.absoluteString)

        let imageRaw = firstNonEmpty([
            meta["og:image:secure_url"],
            meta["og:image"],
            meta["twitter:image"],
            meta["twitter:image:src"]
        ])
        let image = imageRaw.flatMap { resolve($0, base: baseURL) }
        let canonicalURL = canonical.flatMap { resolve($0, base: baseURL) } ?? baseURL.absoluteString

        return LinkMetadata(
            title: clean(title),
            summary: clean(summary),
            author: clean(author).trimmingCharacters(in: CharacterSet(charactersIn: "@")),
            siteName: clean(siteName),
            imageURL: image,
            canonicalURL: canonicalURL
        )
    }

    static func metaTags(in html: String) -> [String: String] {
        var result: [String: String] = [:]
        let tags = allMatches(pattern: "<meta\\b[^>]*>", in: html)
        for tag in tags {
            let attrs = attributes(in: tag)
            guard let content = attrs["content"] else { continue }
            let key = (attrs["property"] ?? attrs["name"] ?? attrs["itemprop"] ?? "").lowercased()
            guard !key.isEmpty else { continue }
            if result[key] == nil {
                result[key] = decodeEntities(content)
            }
        }
        return result
    }

    static func canonicalLink(in html: String) -> String? {
        let links = allMatches(pattern: "<link\\b[^>]*>", in: html)
        for link in links {
            let attrs = attributes(in: link)
            guard let rel = attrs["rel"]?.lowercased(), rel.contains("canonical") else { continue }
            if let href = attrs["href"] { return decodeEntities(href) }
        }
        return nil
    }

    static func attributes(in tag: String) -> [String: String] {
        var result: [String: String] = [:]
        let pattern = "([A-Za-z_:][-A-Za-z0-9_:.]*)\\s*=\\s*(\"[^\"]*\"|'[^']*'|[^\\s>]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return result }
        let ns = tag as NSString
        let matches = regex.matches(in: tag, options: [], range: NSRange(location: 0, length: ns.length))
        for match in matches {
            guard match.numberOfRanges >= 3 else { continue }
            let name = ns.substring(with: match.range(at: 1)).lowercased()
            var value = ns.substring(with: match.range(at: 2))
            if value.count >= 2 {
                let first = value.first
                let last = value.last
                if (first == "\"" && last == "\"") || (first == "'" && last == "'") {
                    value = String(value.dropFirst().dropLast())
                }
            }
            if result[name] == nil { result[name] = value }
        }
        return result
    }

    static func allMatches(pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return []
        }
        let ns = text as NSString
        let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: ns.length))
        return matches.map { ns.substring(with: $0.range) }
    }

    static func firstMatch(pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return nil
        }
        let ns = text as NSString
        guard let match = regex.firstMatch(in: text, options: [], range: NSRange(location: 0, length: ns.length)),
              match.numberOfRanges >= 2 else { return nil }
        return decodeEntities(ns.substring(with: match.range(at: 1)))
    }

    static func firstNonEmpty(_ values: [String?]) -> String? {
        for value in values {
            if let value = value {
                let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { return trimmed }
            }
        }
        return nil
    }

    static func resolve(_ raw: String, base: URL) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), url.scheme != nil { return url.absoluteString }
        if let url = URL(string: trimmed, relativeTo: base) { return url.absoluteString }
        return nil
    }

    static func clean(_ raw: String) -> String {
        let withoutTags = raw.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        let collapsed = withoutTags.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return decodeEntities(collapsed).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func decodeEntities(_ raw: String) -> String {
        var text = raw
        let named: [String: String] = [
            "&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"",
            "&apos;": "'", "&#39;": "'", "&nbsp;": " ", "&hellip;": "…",
            "&mdash;": "—", "&ndash;": "–", "&middot;": "·", "&rsquo;": "’", "&lsquo;": "‘",
            "&ldquo;": "“", "&rdquo;": "”"
        ]
        for (entity, replacement) in named {
            text = text.replacingOccurrences(of: entity, with: replacement)
        }
        text = decodeNumericEntities(text)
        return text
    }

    static func decodeNumericEntities(_ raw: String) -> String {
        guard raw.contains("&#") else { return raw }
        var result = ""
        var index = raw.startIndex
        while index < raw.endIndex {
            if raw[index] == "&",
               let semi = raw[index...].firstIndex(of: ";"),
               raw.distance(from: index, to: semi) <= 10 {
                let body = raw[raw.index(after: index)..<semi]
                if body.hasPrefix("#") {
                    let numberPart = body.dropFirst()
                    var scalarValue: UInt32?
                    if numberPart.hasPrefix("x") || numberPart.hasPrefix("X") {
                        scalarValue = UInt32(numberPart.dropFirst(), radix: 16)
                    } else {
                        scalarValue = UInt32(numberPart, radix: 10)
                    }
                    if let value = scalarValue, let scalar = Unicode.Scalar(value) {
                        result.append(Character(scalar))
                        index = raw.index(after: semi)
                        continue
                    }
                }
            }
            result.append(raw[index])
            index = raw.index(after: index)
        }
        return result
    }
}

// MARK: - 抓取

protocol MetadataFetching {
    func fetch(url: URL) async throws -> LinkMetadata
}

final class MetadataFetcher: MetadataFetching {

    private let session: URLSession
    private let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 15_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Hoardy/1.0"

    init(session: URLSession = MetadataFetcher.makeSession()) {
        self.session = session
    }

    static func makeSession() -> URLSession {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 30
        config.httpAdditionalHeaders = ["Accept-Language": "zh-CN,zh;q=0.9,en;q=0.8"]
        return URLSession(configuration: config)
    }

    func fetch(url: URL) async throws -> LinkMetadata {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("text/html,application/xhtml+xml", forHTTPHeaderField: "Accept")
        request.httpMethod = "GET"

        let result: (Data, URLResponse)
        do {
            result = try await session.data(for: request)
        } catch {
            throw FetchFailure.transport(error.localizedDescription)
        }
        let data = result.0
        let response = result.1
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw FetchFailure.badStatus(http.statusCode)
        }
        guard let html = decodeBody(data: data, response: response), !html.isEmpty else {
            throw FetchFailure.emptyDocument
        }
        let finalURL = response.url ?? url
        return HTMLMetadataParser.parse(html: html, baseURL: finalURL)
    }

    private func decodeBody(data: Data, response: URLResponse) -> String? {
        if let http = response as? HTTPURLResponse,
           let charset = http.value(forHTTPHeaderField: "Content-Type"),
           let range = charset.range(of: "charset=") {
            let name = charset[range.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let encoding = CFStringConvertIANACharSetNameToEncoding(name as CFString)
            if encoding != kCFStringEncodingInvalidId {
                let nsEncoding = CFStringConvertEncodingToNSStringEncoding(encoding)
                if let text = String(data: data, encoding: String.Encoding(rawValue: nsEncoding)) {
                    return text
                }
            }
        }
        if let text = String(data: data, encoding: .utf8) { return text }
        if let text = String(data: data, encoding: .isoLatin1) { return text }
        return nil
    }

    func downloadImage(_ urlString: String) async throws -> Data {
        guard let url = URL(string: urlString) else { throw FetchFailure.invalidURL }
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw FetchFailure.badStatus(http.statusCode)
        }
        return data
    }
}

/// 测试与 UI 测试用的确定性实现：不访问网络，按主机名生成稳定元信息。
final class StubMetadataFetcher: MetadataFetching {
    func fetch(url: URL) async throws -> LinkMetadata {
        let host = url.host ?? "example.com"
        let title = "Stub page for \(host)" + (url.path.isEmpty || url.path == "/" ? "" : url.path)
        return LinkMetadata(
            title: title,
            summary: "Deterministic summary for \(host)",
            author: "stub-author",
            siteName: host,
            imageURL: nil,
            canonicalURL: url.absoluteString
        )
    }
}
