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

    // MARK: Saved Messages categories

    static func pick(_ languageCode: String, _ en: String, _ hans: String, _ hant: String) -> String {
        switch family(languageCode) {
        case "zh-Hans":
            return hans
        case "zh-Hant":
            return hant
        default:
            return en
        }
    }

    public static func categoriesRow(current: String?, count: Int?, languageCode: String) -> String {
        if let current, let count {
            return pick(languageCode, "Category: \(current) · \(count) · Tap to change", "分类：\(current) · \(count) 条 · 点按切换", "分類：\(current) · \(count) 則 · 點按切換")
        }
        return pick(languageCode, "Category: All · Tap to choose", "分类：全部 · 点按选择", "分類：全部 · 點按選擇")
    }

    public static func allMessages(languageCode: String) -> String {
        return pick(languageCode, "All Messages", "全部消息", "全部訊息")
    }

    public static func addToCategory(languageCode: String) -> String {
        return pick(languageCode, "Add to Category…", "加入分类…", "加入分類…")
    }

    public static func newCategory(languageCode: String) -> String {
        return pick(languageCode, "New Category…", "新建分类…", "新建分類…")
    }

    public static func newSubcategory(_ parent: String, languageCode: String) -> String {
        return pick(languageCode, "New Subcategory in \(parent)…", "在「\(parent)」下新建子分类…", "在「\(parent)」下新建子分類…")
    }

    public static func categoryName(languageCode: String) -> String {
        return pick(languageCode, "Category Name", "分类名称", "分類名稱")
    }

    public static func renameCategories(languageCode: String) -> String {
        return pick(languageCode, "Rename a Category…", "重命名分类…", "重新命名分類…")
    }

    public static func deleteCategories(languageCode: String) -> String {
        return pick(languageCode, "Delete a Category…", "删除分类…", "刪除分類…")
    }

    public static func deleteCategory(_ name: String, languageCode: String) -> String {
        return pick(languageCode, "Delete \(name)", "删除「\(name)」", "刪除「\(name)」")
    }

    public static func categoriesSynced(languageCode: String) -> String {
        return pick(languageCode, "Favorites categories synced", "收藏分类已同步", "收藏分類已同步")
    }

    public static func syncCaption(languageCode: String) -> String {
        // ALinkgram's own caption text, so the document reads the same whichever app wrote it
        return pick(languageCode, "ALinkgram favorites sync data. Do not delete (hidden inside the app).", "ALinkgram 收藏分类同步数据，请勿删除（App 内不显示）", "ALinkgram 收藏分類同步資料，請勿刪除（App 內不顯示）")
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
