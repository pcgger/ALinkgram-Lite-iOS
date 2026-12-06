import Foundation

/// Strings of ALinkgram Lite Pro (English, Simplified and Traditional Chinese), worded as ALinkgram's Pro page.
public extension ALinkgramLiteStrings {
    enum Pro {
        public static func title(_ l: String) -> String {
            return "ALinkgram Lite Pro"
        }
        public static func active(_ l: String) -> String {
            return pick(l, "Active", "已开通", "已開通")
        }
        public static func claimFree(_ l: String) -> String {
            return pick(l, "Claim for Free", "免费领取", "免費領取")
        }
        public static func upgrade(_ l: String) -> String {
            return pick(l, "Upgrade", "升级", "升級")
        }
        public static func statusLifetime(_ l: String) -> String {
            return pick(l, "Pro Lifetime", "Pro 永久版", "Pro 永久版")
        }
        public static func statusSubscription(_ date: String?, _ l: String) -> String {
            if let date {
                return pick(l, "Pro until \(date)", "Pro 有效期至 \(date)", "Pro 有效期至 \(date)")
            }
            return pick(l, "Pro Subscription", "Pro 订阅", "Pro 訂閱")
        }
        public static func plansHeader(_ l: String) -> String {
            return pick(l, "CHOOSE A PLAN", "选择方案", "選擇方案")
        }
        public static func lifetime(_ l: String) -> String {
            return pick(l, "Pro Lifetime", "Pro 永久", "Pro 永久")
        }
        public static func yearly(_ l: String) -> String {
            return pick(l, "Pro Yearly", "Pro 年度", "Pro 年度")
        }
        public static func monthly(_ l: String) -> String {
            return pick(l, "Pro Monthly", "Pro 月度", "Pro 月度")
        }
        public static func perYear(_ price: String, _ l: String) -> String {
            return pick(l, "\(price) / year", "\(price) / 年", "\(price) / 年")
        }
        public static func perMonth(_ price: String, _ l: String) -> String {
            return pick(l, "\(price) / month", "\(price) / 月", "\(price) / 月")
        }
        public static func freeTrial(_ l: String) -> String {
            return pick(l, "Yearly starts with a 7-day free trial.", "年度方案首次 7 天免费。", "年度方案首次 7 天免費。")
        }
        public static func launchOffer(_ l: String) -> String {
            return pick(l,
                "Launch offer: Pro Lifetime is free for a limited time. Claim it once and keep Pro forever; it stays with your Apple ID (use Restore Purchases on a new phone).",
                "限时免费：Pro 永久版现在免费领取，领取一次永久有效，记录在你的 Apple ID 上（换手机后点“恢复购买”即可）。",
                "限時免費：Pro 永久版現在免費領取，領取一次永久有效，記錄在你的 Apple ID 上（換手機後點「恢復購買」即可）。")
        }
        public static func loading(_ l: String) -> String {
            return pick(l, "Loading…", "正在加载…", "正在載入…")
        }
        public static func unavailable(_ l: String) -> String {
            return pick(l, "The App Store is not available right now. Try again later.", "暂时连不上 App Store，请稍后再试。", "暫時連不上 App Store，請稍後再試。")
        }
        public static func restore(_ l: String) -> String {
            return pick(l, "Restore Purchases", "恢复购买", "恢復購買")
        }
        public static func restored(_ l: String) -> String {
            return pick(l, "Pro restored.", "已恢复 Pro。", "已恢復 Pro。")
        }
        public static func nothingToRestore(_ l: String) -> String {
            return pick(l, "No Pro purchase was found for this Apple ID.", "这个 Apple ID 没有找到 Pro 购买记录。", "這個 Apple ID 沒有找到 Pro 購買記錄。")
        }
        public static func purchased(_ l: String) -> String {
            return pick(l, "Pro is active. Thank you!", "Pro 已开通，谢谢支持！", "Pro 已開通，謝謝支持！")
        }
        public static func pending(_ l: String) -> String {
            return pick(l, "The purchase is waiting for approval.", "购买正在等待批准。", "購買正在等待批准。")
        }
        public static func failed(_ l: String) -> String {
            return pick(l, "The purchase did not go through.", "购买没有完成。", "購買沒有完成。")
        }
        public static func includesHeader(_ l: String) -> String {
            return pick(l, "PRO INCLUDES", "PRO 包含", "PRO 包含")
        }
        public static func includes(_ l: String) -> String {
            return pick(l,
                "· Unlimited Saved Messages categories (3 without Pro)\n· Unlimited ad filter keywords (5 without Pro)\n· Automatic filtering of group invite links\nMarking ads and hiding senders, translation, accounts and video controls stay free.",
                "· 收藏分类不限个数（免费版 3 个）\n· 广告过滤关键词不限个数（免费版 5 个）\n· 自动过滤入群邀请链接\n手动标记广告、隐藏发言人、翻译、多账号和视频功能始终免费。",
                "· 收藏分類不限個數（免費版 3 個）\n· 廣告過濾關鍵詞不限個數（免費版 5 個）\n· 自動過濾入群邀請連結\n手動標記廣告、隱藏發言人、翻譯、多帳號和影片功能始終免費。")
        }
        public static func subscriptionTerms(_ l: String) -> String {
            return pick(l,
                "Pro Monthly and Yearly are auto-renewable subscriptions: payment is charged to your Apple ID and renews unless cancelled at least 24 hours before the period ends. Manage or cancel in Settings › Apple ID › Subscriptions. Pro does not include Telegram Premium.",
                "Pro 月度和年度为自动续订订阅：费用从你的 Apple ID 扣除，除非在当前周期结束前至少 24 小时取消，否则会自动续订。可在“设置 › Apple ID › 订阅”中管理或取消。Pro 不包含 Telegram Premium。",
                "Pro 月度和年度為自動續訂訂閱：費用從你的 Apple ID 扣除，除非在當前週期結束前至少 24 小時取消，否則會自動續訂。可在「設定 › Apple ID › 訂閱」中管理或取消。Pro 不包含 Telegram Premium。")
        }
        public static func terms(_ l: String) -> String {
            return pick(l, "Terms of Use (EULA)", "使用条款（EULA）", "使用條款（EULA）")
        }
        public static func privacy(_ l: String) -> String {
            return pick(l, "Privacy Policy", "隐私政策", "隱私政策")
        }

        // Why the Pro page opened
        public static func reasonFolders(_ l: String) -> String {
            return pick(l, "Without Pro you can have 3 Saved Messages categories. Pro has no limit.", "免费版可以建 3 个收藏分类，升级 Pro 不限个数。", "免費版可以建 3 個收藏分類，升級 Pro 不限個數。")
        }
        public static func reasonKeywords(_ l: String) -> String {
            return pick(l, "Without Pro the ad filter uses 5 keywords. Pro has no limit.", "免费版可以使用 5 个过滤关键词，升级 Pro 不限个数。", "免費版可以使用 5 個過濾關鍵詞，升級 Pro 不限個數。")
        }
        public static func reasonAuto(_ l: String) -> String {
            return pick(l, "Filtering group invite links automatically is a Pro feature. Marking ads and hiding senders are always free.", "自动过滤入群邀请链接是 Pro 功能。手动标记和隐藏发言人始终免费。", "自動過濾入群邀請連結是 Pro 功能。手動標記和隱藏發言人始終免費。")
        }
    }
}

public extension ALinkgramLiteLinks {
    static let eula = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
    /// ALinkgram's privacy policy until ALinkgram Lite has its own page.
    static func privacy(_ l: String) -> String {
        switch ALinkgramLiteStrings.family(l) {
        case "zh-Hans", "zh-Hant":
            return "https://alinkgram.com/zh/privacy/"
        default:
            return "https://alinkgram.com/privacy/"
        }
    }
}
