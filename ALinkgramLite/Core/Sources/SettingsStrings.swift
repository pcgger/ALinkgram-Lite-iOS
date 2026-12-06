import Foundation

/// Strings of the ALinkgram Lite settings screen (English, Simplified and Traditional Chinese).
public extension ALinkgramLiteStrings {
    enum Settings {
        public static func title(_ l: String) -> String {
            return "ALinkgram Lite"
        }

        // Ad filter
        public static func adFilterHeader(_ l: String) -> String {
            return pick(l, "AD FILTER", "广告过滤", "廣告過濾")
        }
        public static func adFilterEnabled(_ l: String) -> String {
            return pick(l, "Filter Ads", "过滤广告", "過濾廣告")
        }
        public static func filterInviteLinks(_ l: String) -> String {
            return pick(l, "Filter Group Invite Links", "过滤入群邀请链接", "過濾入群邀請連結")
        }
        public static func keywords(_ l: String) -> String {
            return pick(l, "Keywords", "关键词", "關鍵詞")
        }
        public static func markedAds(_ l: String) -> String {
            return pick(l, "Messages Marked as Ads", "标记为广告的消息", "標記為廣告的訊息")
        }
        public static func hiddenSenders(_ l: String) -> String {
            return pick(l, "Hidden Senders", "已隐藏的人", "已隱藏的人")
        }
        public static func adFilterFooter(_ l: String) -> String {
            return pick(l,
                "Applies to groups and to private chats with non-contacts. In channels only your own marks count. Your contacts, admins and Telegram's sponsored messages are never filtered.",
                "作用于群组和非联系人私聊；频道里只认你手动标记的。你的联系人、群管理员和 Telegram 官方赞助消息不会被过滤。",
                "作用於群組和非聯絡人私聊；頻道裡只認你手動標記的。你的聯絡人、群管理員和 Telegram 官方贊助訊息不會被過濾。")
        }
        public static func addKeyword(_ l: String) -> String {
            return pick(l, "Add a keyword", "添加关键词", "新增關鍵詞")
        }
        public static func keywordsFooter(_ l: String) -> String {
            return pick(l,
                "A message containing any of these words is collapsed. Tap a keyword to delete it.",
                "消息里包含任意一个关键词就会被折叠。点按关键词可以删除。",
                "訊息裡包含任意一個關鍵詞就會被摺疊。點按關鍵詞可以刪除。")
        }
        public static func restoreDefaultKeywords(_ l: String) -> String {
            return pick(l, "Restore Default Keywords", "恢复默认关键词", "恢復預設關鍵詞")
        }
        public static func markedFooter(_ l: String) -> String {
            return pick(l,
                "Messages you marked with \u{201C}This Is an Ad\u{201D}. Tap one to unmark it.",
                "你用“这是广告”标记过的消息。点按可取消标记。",
                "你用「這是廣告」標記過的訊息。點按可取消標記。")
        }
        public static func hiddenFooter(_ l: String) -> String {
            return pick(l,
                "Their messages are collapsed in this app only; they are not blocked. Tap one to show their messages again.",
                "只在本 App 里折叠他们的消息，并没有拉黑。点按可恢复显示。",
                "只在本 App 裡摺疊他們的訊息，並沒有封鎖。點按可恢復顯示。")
        }
        public static func empty(_ l: String) -> String {
            return pick(l, "None", "无", "無")
        }
        public static func clearAll(_ l: String) -> String {
            return pick(l, "Clear All", "全部清除", "全部清除")
        }
        public static func remove(_ l: String) -> String {
            return pick(l, "Remove", "移除", "移除")
        }

        // Saved Messages categories
        public static func categoriesHeader(_ l: String) -> String {
            return pick(l, "SAVED MESSAGES", "收藏", "收藏")
        }
        public static func categories(_ l: String) -> String {
            return pick(l, "Categories", "收藏分类", "收藏分類")
        }
        public static func categoriesFooter(_ l: String) -> String {
            return pick(l,
                "Make and edit categories here; long-press a message in Saved Messages to add it to one. Categories sync through Saved Messages to your other devices and to ALinkgram.",
                "在这里新建和管理分类；在收藏里长按消息可加入分类。分类通过收藏同步到你的其他设备，也和 ALinkgram 共用。",
                "在這裡新建和管理分類；在收藏裡長按訊息可加入分類。分類透過收藏同步到你的其他裝置，也和 ALinkgram 共用。")
        }
        public static func noCategories(_ l: String) -> String {
            return pick(l, "No categories yet", "还没有分类", "還沒有分類")
        }
        public static func rename(_ l: String) -> String {
            return pick(l, "Rename", "重命名", "重新命名")
        }
        public static func delete(_ l: String) -> String {
            return pick(l, "Delete", "删除", "刪除")
        }
        public static func categoryActionsFooter(_ l: String) -> String {
            return pick(l,
                "Tap a category to add a subcategory, rename it or delete it (deleting also removes its subcategories; the messages stay in Saved Messages).",
                "点按分类可新建子分类、重命名或删除（删除时子分类一起删除，消息仍在收藏里）。",
                "點按分類可新建子分類、重新命名或刪除（刪除時子分類一起刪除，訊息仍在收藏裡）。")
        }

        // Video
        public static func videoHeader(_ l: String) -> String {
            return pick(l, "VIDEO", "视频", "影片")
        }
        public static func videoScrub(_ l: String) -> String {
            return pick(l, "Drag to Seek", "左右拖动调进度", "左右拖動調進度")
        }
        public static func videoFooter(_ l: String) -> String {
            return pick(l,
                "Drag left or right on a playing video to move through it. The buttons at the screen edges open the previous or next item.",
                "在播放的视频上左右拖动即可快进快退；屏幕两侧的按钮切换上一个 / 下一个。",
                "在播放的影片上左右拖動即可快轉倒轉；螢幕兩側的按鈕切換上一個 / 下一個。")
        }

        // Translation
        public static func translationHeader(_ l: String) -> String {
            return pick(l, "TRANSLATION", "翻译", "翻譯")
        }
        public static func translationLanguages(_ l: String) -> String {
            return pick(l, "Offline Languages", "离线翻译语言", "離線翻譯語言")
        }
        public static func translationFooter(_ l: String) -> String {
            return pick(l,
                "Translation runs on your iPhone with Apple Translation (iOS 18 or later), free for everyone. Download a language here to translate it offline.",
                "翻译用的是苹果系统自带的本机翻译（iOS 18 及以上），所有人免费。在这里下载语言后可离线翻译。",
                "翻譯用的是蘋果系統內建的本機翻譯（iOS 18 及以上），所有人免費。在這裡下載語言後可離線翻譯。")
        }
        public static func offlineLanguagesHeader(_ target: String, _ l: String) -> String {
            return pick(l, "TRANSLATE INTO \(target.uppercased())", "翻译成\(target)", "翻譯成\(target)")
        }
        public static func languageInstalled(_ l: String) -> String {
            return pick(l, "Downloaded", "已下载", "已下載")
        }
        public static func languageDownload(_ l: String) -> String {
            return pick(l, "Tap to Download", "点按下载", "點按下載")
        }
        public static func languageUnsupported(_ l: String) -> String {
            return pick(l, "Not Supported", "不支持", "不支援")
        }
        public static func offlineLanguagesFooter(_ l: String) -> String {
            return pick(l,
                "Tap a language to download it with Apple Translation; iOS asks to confirm. Downloaded languages translate without a network connection.",
                "点按语言即可用苹果翻译下载，系统会请你确认。下载后的语言无需联网也能翻译。",
                "點按語言即可用蘋果翻譯下載，系統會請你確認。下載後的語言無需連網也能翻譯。")
        }
        public static func translationUnavailable(_ l: String) -> String {
            return pick(l, "Needs iOS 18 or later", "需要 iOS 18 或更高版本", "需要 iOS 18 或更高版本")
        }

        // About
        public static func aboutHeader(_ l: String) -> String {
            return pick(l, "ABOUT", "关于", "關於")
        }
        public static func version(_ l: String) -> String {
            return pick(l, "Version", "版本", "版本")
        }
        public static func sourceCode(_ l: String) -> String {
            return pick(l, "Source Code", "源代码", "原始碼")
        }
        public static func feedback(_ l: String) -> String {
            return pick(l, "Send Feedback", "反馈问题", "回報問題")
        }
        public static func aboutFooter(_ l: String) -> String {
            return pick(l,
                "ALinkgram Lite is an unofficial app built on Telegram's open-source code and uses the Telegram API. It is not affiliated with Telegram.",
                "ALinkgram Lite 是基于 Telegram 开源代码的非官方 App，使用 Telegram API，与 Telegram 官方无关。",
                "ALinkgram Lite 是基於 Telegram 開源程式碼的非官方 App，使用 Telegram API，與 Telegram 官方無關。")
        }
    }
}

/// Links used by the settings screen.
public enum ALinkgramLiteLinks {
    public static let sourceCode = "https://github.com/pcgger/ALinkgram-Lite-iOS"
    public static let feedback = "https://github.com/pcgger/ALinkgram-Lite-iOS/issues"
}
