import Foundation

enum IssueSeverity: String {
    case error
    case warning
}

struct ValidationIssue: Identifiable, Equatable {
    let id: UUID
    let message: String
    let severity: IssueSeverity

    init(message: String, severity: IssueSeverity) {
        self.id = UUID()
        self.message = message
        self.severity = severity
    }

    static func == (lhs: ValidationIssue, rhs: ValidationIssue) -> Bool {
        lhs.message == rhs.message && lhs.severity == rhs.severity
    }
}

/// 平台字符与配图规则。数值与文案取自原版 `Localizable.strings`：
/// X 文案上限（普通 / Premium 4000）、≤4 图；IG ≤2200、≤30 hashtag、1–10 图；
/// FB 主文案 125 折叠提示、标题/描述 ≤255、≥1 图、轮播 ≤10；
/// WhatsApp 描述严格 ≤90、≥1 图、轮播 ≤10。
enum PlatformRules {

    static let xStandardLimit = 280
    static let xPremiumLimit = 4000
    static let instagramLimit = 2200
    static let instagramHashtagLimit = 30
    static let facebookPrimaryLimit = 500
    static let facebookPrimaryRecommended = 125
    static let facebookHeadlineLimit = 255
    static let facebookDescriptionLimit = 255
    static let whatsappDescriptionLimit = 90
    static let xImageLimit = 4
    static let carouselImageLimit = 10

    static func characterLimit(for platform: SocialPlatform, premium: Bool) -> Int {
        switch platform {
        case .x: return premium ? xPremiumLimit : xStandardLimit
        case .instagram: return instagramLimit
        case .facebook: return facebookPrimaryLimit
        case .whatsapp: return whatsappDescriptionLimit
        }
    }

    static func primaryText(for platform: SocialPlatform, draft: StudioDraft) -> String {
        switch platform {
        case .x, .instagram:
            return draft.text
        case .facebook:
            return draft.primaryText
        case .whatsapp:
            return draft.description
        }
    }

    static func compose(platform: SocialPlatform, draft: StudioDraft) -> String {
        switch platform {
        case .x, .instagram:
            var parts: [String] = []
            if !draft.text.isEmpty { parts.append(draft.text) }
            if !draft.hashtags.isEmpty {
                parts.append(draft.hashtags.map { $0.hasPrefix("#") ? $0 : "#" + $0 }.joined(separator: " "))
            }
            return parts.joined(separator: "\n\n")
        case .facebook:
            var parts: [String] = []
            if !draft.primaryText.isEmpty { parts.append(draft.primaryText) }
            if !draft.headline.isEmpty { parts.append(draft.headline) }
            if !draft.description.isEmpty { parts.append(draft.description) }
            if !draft.linkURL.isEmpty { parts.append(draft.linkURL) }
            return parts.joined(separator: "\n\n")
        case .whatsapp:
            var parts: [String] = []
            if !draft.description.isEmpty { parts.append(draft.description) }
            if !draft.headline.isEmpty { parts.append(draft.headline) }
            if !draft.linkURL.isEmpty { parts.append(draft.linkURL) }
            return parts.joined(separator: "\n\n")
        }
    }

    static func validate(platform: SocialPlatform,
                         draft: StudioDraft,
                         imageCount: Int,
                         premium: Bool = false) -> [ValidationIssue] {
        var issues: [ValidationIssue] = []

        switch platform {
        case .x:
            let count = draft.text.count
            let limit = characterLimit(for: .x, premium: premium)
            if count > limit {
                issues.append(ValidationIssue(message: L("rules.x.over", count, limit), severity: .error))
            }
            if draft.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && imageCount == 0 {
                issues.append(ValidationIssue(message: L("rules.x.empty"), severity: .error))
            }
            if imageCount > xImageLimit {
                issues.append(ValidationIssue(message: L("rules.x.images", imageCount), severity: .error))
            }
        case .instagram:
            let count = draft.text.count
            if count > instagramLimit {
                issues.append(ValidationIssue(message: L("rules.ig.over", count), severity: .error))
            }
            if draft.hashtags.count > instagramHashtagLimit {
                issues.append(ValidationIssue(message: L("rules.ig.hashtags", draft.hashtags.count), severity: .warning))
            }
            if imageCount == 0 {
                issues.append(ValidationIssue(message: L("rules.ig.images.need"), severity: .error))
            } else if imageCount > carouselImageLimit {
                issues.append(ValidationIssue(message: L("rules.ig.images.max", imageCount), severity: .error))
            }
        case .facebook:
            if draft.primaryText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && draft.headline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(ValidationIssue(message: L("rules.fb.empty"), severity: .error))
            }
            if draft.primaryText.count > facebookPrimaryLimit {
                issues.append(ValidationIssue(
                    message: L("rules.fb.primary.over", facebookPrimaryLimit, draft.primaryText.count),
                    severity: .error))
            } else if draft.primaryText.count > facebookPrimaryRecommended {
                issues.append(ValidationIssue(
                    message: L("rules.fb.primary.hint", draft.primaryText.count),
                    severity: .warning))
            }
            if draft.headline.count > facebookHeadlineLimit {
                issues.append(ValidationIssue(message: L("rules.fb.headline", draft.headline.count), severity: .error))
            }
            if draft.description.count > facebookDescriptionLimit {
                issues.append(ValidationIssue(message: L("rules.fb.description", draft.description.count), severity: .error))
            }
            if imageCount == 0 {
                issues.append(ValidationIssue(message: L("rules.fb.images.need"), severity: .error))
            } else if imageCount > carouselImageLimit {
                issues.append(ValidationIssue(message: L("rules.fb.images.max", imageCount), severity: .error))
            }
        case .whatsapp:
            let count = draft.description.count
            if count == 0 {
                issues.append(ValidationIssue(message: L("rules.wa.empty"), severity: .error))
            } else if count > whatsappDescriptionLimit {
                issues.append(ValidationIssue(message: L("rules.wa.over", count), severity: .error))
            }
            if imageCount == 0 {
                issues.append(ValidationIssue(message: L("rules.wa.images.need"), severity: .error))
            } else if imageCount > carouselImageLimit {
                issues.append(ValidationIssue(message: L("rules.wa.images.max", imageCount), severity: .error))
            }
        }

        return issues
    }

    static func blockingIssues(_ issues: [ValidationIssue]) -> [ValidationIssue] {
        issues.filter { $0.severity == .error }
    }
}
