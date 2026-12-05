import Foundation

/// ALinkgram Lite's own interface strings. English is the base; every other language falls back to it.
/// `languageCode` is the app's interface language (PresentationStrings.baseLanguageCode).
public enum ALinkgramLiteStrings {
    public static func filteredMessages(_ count: Int, languageCode: String) -> String {
        switch family(languageCode) {
        case "zh-Hans":
            return "已过滤 \(count) 条消息 · 点按查看"
        case "zh-Hant":
            return "已過濾 \(count) 則訊息 · 點按查看"
        default:
            return count == 1 ? "1 message filtered · Tap to show" : "\(count) messages filtered · Tap to show"
        }
    }

    public static func hideFiltered(languageCode: String) -> String {
        switch family(languageCode) {
        case "zh-Hans":
            return "收起已过滤的消息"
        case "zh-Hant":
            return "收起已過濾的訊息"
        default:
            return "Hide filtered messages"
        }
    }

    public static func markAsAd(languageCode: String) -> String {
        switch family(languageCode) {
        case "zh-Hans":
            return "这是广告"
        case "zh-Hant":
            return "這是廣告"
        default:
            return "This Is an Ad"
        }
    }

    public static func unmarkAd(languageCode: String) -> String {
        switch family(languageCode) {
        case "zh-Hans":
            return "不是广告"
        case "zh-Hant":
            return "不是廣告"
        default:
            return "Not an Ad"
        }
    }

    public static func hideSender(languageCode: String) -> String {
        switch family(languageCode) {
        case "zh-Hans":
            return "隐藏此人的消息"
        case "zh-Hant":
            return "隱藏此人的訊息"
        default:
            return "Hide This Sender"
        }
    }

    static func family(_ code: String) -> String {
        let code = code.lowercased()
        if code == "zh-hant" || code == "zh-tw" || code == "zh-hk" || code.hasPrefix("zh-hant") || code == "zh-hans-tw" {
            return "zh-Hant"
        }
        if code.hasPrefix("zh") || code == "classic-zh-cn" {
            return "zh-Hans"
        }
        return "en"
    }
}
