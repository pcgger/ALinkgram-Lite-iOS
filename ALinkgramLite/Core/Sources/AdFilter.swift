import Foundation
import SwiftSignalKit

/// ALinkgram Lite ad filter: settings, rules and the per-launch "expanded" state.
///
/// Where it applies (decided by the caller): groups and non-contact private chats get every rule;
/// channels only get the user's own marks. Never filtered: own messages, contacts, group admins,
/// service messages, Saved Messages, Telegram's service notifications and Telegram's sponsored
/// messages (the Telegram API terms require clients to show those).
public final class ALinkgramLiteAdFilter {
    public static let shared = ALinkgramLiteAdFilter()

    public enum Reason: Equatable {
        case marked
        case blockedSender
        case keyword(String)
        case inviteLink
    }

    public struct Settings: Codable, Equatable {
        public var isEnabled: Bool
        public var keywords: [String]
        public var filterInviteLinks: Bool
        /// Normalised texts the user marked as ads ("This is an ad").
        public var markedTexts: [String]
        /// Senders whose messages the user chose to hide (only hidden in this app).
        public var blockedSenders: [Int64]

        public static let defaultKeywords = ["代开", "出U", "收U", "招代理", "日结", "兼职刷单", "博彩", "菠菜"]

        public static let `default` = Settings(isEnabled: true, keywords: Settings.defaultKeywords, filterInviteLinks: true, markedTexts: [], blockedSenders: [])
    }

    private static let defaultsKey = "ALinkgramLite.AdFilter.Settings.v1"

    private let queue = Queue.mainQueue()
    private var _settings: Settings
    private let versionValue = ValuePromise<Int>(0, ignoreRepeated: true)
    private var version = 0
    private var expandedRuns = Set<UInt32>()

    private init() {
        if let data = UserDefaults.standard.data(forKey: ALinkgramLiteAdFilter.defaultsKey), let settings = try? JSONDecoder().decode(Settings.self, from: data) {
            self._settings = settings
        } else {
            self._settings = .default
        }
    }

    /// Changes whenever the settings or the expanded state change, so chat histories can rebuild.
    public var versionSignal: Signal<Int, NoError> {
        // Pro changes which rules apply, so it rebuilds the histories too.
        return combineLatest(self.versionValue.get(), ALinkgramLitePro.shared.versionSignal)
        |> map { own, pro -> Int in
            return own &* 100_000 &+ pro
        }
    }

    public var settings: Settings {
        return self._settings
    }

    public func updateSettings(_ f: (Settings) -> Settings) {
        let updated = f(self._settings)
        if updated == self._settings {
            return
        }
        self._settings = updated
        if let data = try? JSONEncoder().encode(updated) {
            UserDefaults.standard.set(data, forKey: ALinkgramLiteAdFilter.defaultsKey)
        }
        self.bump()
    }

    // MARK: Expanded runs (this launch only)

    public func isExpanded(run: UInt32) -> Bool {
        return self.expandedRuns.contains(run)
    }

    public func toggleExpanded(run: UInt32) {
        if self.expandedRuns.contains(run) {
            self.expandedRuns.remove(run)
        } else {
            self.expandedRuns.insert(run)
        }
        self.bump()
    }

    private func bump() {
        self.version += 1
        self.versionValue.set(self.version)
    }

    // MARK: Marks

    public static func normalize(_ text: String) -> String {
        return text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    public func isMarked(text: String) -> Bool {
        let normalized = ALinkgramLiteAdFilter.normalize(text)
        return !normalized.isEmpty && self._settings.markedTexts.contains(normalized)
    }

    public func setMarked(text: String, marked: Bool) {
        let normalized = ALinkgramLiteAdFilter.normalize(text)
        guard !normalized.isEmpty else {
            return
        }
        self.updateSettings { settings in
            var settings = settings
            settings.markedTexts.removeAll(where: { $0 == normalized })
            if marked {
                settings.markedTexts.append(normalized)
            }
            return settings
        }
    }

    public func setBlocked(sender: Int64, blocked: Bool) {
        self.updateSettings { settings in
            var settings = settings
            settings.blockedSenders.removeAll(where: { $0 == sender })
            if blocked {
                settings.blockedSenders.append(sender)
            }
            return settings
        }
    }

    // MARK: Rules

    private static let inviteLinkPattern = try? NSRegularExpression(pattern: "(t\\.me|telegram\\.me|telegram\\.dog)/(\\+|joinchat/)", options: [.caseInsensitive])

    /// - Parameters:
    ///   - text: message text or caption.
    ///   - urls: every link in the message (entities, link preview, buttons).
    ///   - senderId: the author, for "hidden senders".
    ///   - manualOnly: channels: only the user's own marks and hidden senders count.
    public func reason(text: String, urls: [String], senderId: Int64?, manualOnly: Bool) -> Reason? {
        let settings = self._settings
        guard settings.isEnabled else {
            return nil
        }
        if let senderId, settings.blockedSenders.contains(senderId) {
            return .blockedSender
        }
        if self.isMarked(text: text) {
            return .marked
        }
        if manualOnly {
            return nil
        }
        let lowered = text.lowercased()
        // Without Pro the first five keywords count (as ALinkgram); the rest are kept for later.
        for keyword in ALinkgramLitePro.shared.activeKeywords(settings.keywords) {
            let keyword = keyword.trimmingCharacters(in: .whitespaces)
            if !keyword.isEmpty && lowered.contains(keyword.lowercased()) {
                return .keyword(keyword)
            }
        }
        // Invite links are an automatic rule: Pro only (as ALinkgram).
        if settings.filterInviteLinks, ALinkgramLitePro.shared.isPro, let pattern = ALinkgramLiteAdFilter.inviteLinkPattern {
            for candidate in [text] + urls {
                if pattern.firstMatch(in: candidate, options: [], range: NSRange(candidate.startIndex..., in: candidate)) != nil {
                    return .inviteLink
                }
            }
        }
        return nil
    }
}
