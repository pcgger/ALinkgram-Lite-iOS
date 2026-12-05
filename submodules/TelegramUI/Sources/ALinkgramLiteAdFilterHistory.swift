// [ALinkgram Lite] Ad filter in chat history (whole file is ALinkgram Lite code).
// Runs of consecutive messages that ALinkgramLiteAdFilter considers ads are replaced by one service row
// "N messages filtered · Tap to show"; tapping it (an alinkgramlite://ads/<run> link) shows the run with a
// "Hide filtered messages" row above it. Lives in TelegramUI because it needs the history types.
import Foundation
import Postbox
import TelegramCore
import AccountContext
import TemporaryCachedPeerDataManager
import ALinkgramLiteCore

struct ALinkgramLiteAdFilterPass {
    static let urlPrefix = "alinkgramlite://ads/"

    /// Hidden message -> the run it belongs to (the first hidden message's stableId).
    private(set) var runForMessage: [MessageId: UInt32] = [:]
    private(set) var runCounts: [UInt32: Int] = [:]
    private var firstMessageOfRun: [UInt32: MessageId] = [:]

    init(view: MessageHistoryView, location: ChatLocation, chatPeer: Peer?, accountPeerId: PeerId, adminRanks: [PeerId: CachedChannelAdminRank]) {
        let filter = ALinkgramLiteAdFilter.shared
        guard filter.settings.isEnabled, case let .peer(peerId) = location, peerId != accountPeerId, let chatPeer else {
            return
        }
        // Telegram's own service notifications (777000) are never filtered.
        if peerId.namespace == Namespaces.Peer.CloudUser && peerId.id._internalGetInt64Value() == 777000 {
            return
        }
        let manualOnly: Bool
        if let channel = chatPeer as? TelegramChannel {
            if case .broadcast = channel.info {
                manualOnly = true
            } else {
                manualOnly = false
            }
        } else if chatPeer is TelegramGroup {
            manualOnly = false
        } else if let user = chatPeer as? TelegramUser {
            if user.botInfo != nil {
                return
            }
            manualOnly = false
        } else {
            return
        }

        var currentRun: UInt32?
        for entry in view.entries {
            let message = entry.message
            if Self.isFiltered(message: message, peerId: peerId, isContact: entry.attributes.authorIsContact, adminRanks: adminRanks, manualOnly: manualOnly) {
                let run = currentRun ?? message.stableId
                currentRun = run
                self.runForMessage[message.id] = run
                self.runCounts[run, default: 0] += 1
                if self.firstMessageOfRun[run] == nil {
                    self.firstMessageOfRun[run] = message.id
                }
            } else {
                currentRun = nil
            }
        }
    }

    var isEmpty: Bool {
        return self.runForMessage.isEmpty
    }

    func run(of messageId: MessageId) -> UInt32? {
        return self.runForMessage[messageId]
    }

    func isFirstOfRun(_ messageId: MessageId) -> Bool {
        guard let run = self.runForMessage[messageId] else {
            return false
        }
        return self.firstMessageOfRun[run] == messageId
    }

    /// The service row shown in place of (or, when expanded, above) a run.
    func placeholder(for message: Message, languageCode: String) -> Message? {
        guard let run = self.runForMessage[message.id], let count = self.runCounts[run] else {
            return nil
        }
        let expanded = ALinkgramLiteAdFilter.shared.isExpanded(run: run)
        let text = expanded ? ALinkgramLiteStrings.hideFiltered(languageCode: languageCode) : ALinkgramLiteStrings.filteredMessages(count, languageCode: languageCode)
        let length = (text as NSString).length
        return Message(
            stableId: UInt32.max &- 20_000 &- (run % 10_000_000),
            stableVersion: expanded ? 1 : 0,
            id: MessageId(peerId: message.id.peerId, namespace: Namespaces.Message.Local, id: Int32.max - Int32(run % 1_000_000)),
            globallyUniqueId: nil,
            groupingKey: nil,
            groupInfo: nil,
            threadId: message.threadId,
            timestamp: message.timestamp,
            flags: [.Incoming],
            tags: [],
            globalTags: [],
            localTags: [],
            customTags: [],
            forwardInfo: nil,
            author: nil,
            text: "",
            attributes: [],
            media: [TelegramMediaAction(action: .customText(text: text, entities: [MessageTextEntity(range: 0 ..< length, type: .TextUrl(url: "\(Self.urlPrefix)\(run)"))], additionalAttributes: nil))],
            peers: SimpleDictionary<PeerId, Peer>(),
            associatedMessages: SimpleDictionary<MessageId, Message>(),
            associatedMessageIds: [],
            associatedMedia: [:],
            associatedThreadInfo: nil,
            associatedStories: [:]
        )
    }

    /// Handles a tap on a placeholder link; returns false for any other URL.
    static func handleUrl(_ url: String) -> Bool {
        guard url.hasPrefix(Self.urlPrefix), let run = UInt32(url.dropFirst(Self.urlPrefix.count)) else {
            return false
        }
        ALinkgramLiteAdFilter.shared.toggleExpanded(run: run)
        return true
    }

    private static func isFiltered(message: Message, peerId: PeerId, isContact: Bool, adminRanks: [PeerId: CachedChannelAdminRank], manualOnly: Bool) -> Bool {
        if !message.flags.contains(.Incoming) || isContact {
            return false
        }
        if message.adAttribute != nil {
            return false
        }
        for media in message.media where media is TelegramMediaAction {
            return false
        }
        if let author = message.author {
            if author.id == peerId && !manualOnly {
                // A group posting as itself.
                return false
            }
            if let rank = adminRanks[author.id] {
                switch rank {
                case .admin, .creator:
                    return false
                default:
                    break
                }
            }
        }
        var urls: [String] = []
        if let entities = message.textEntitiesAttribute?.entities {
            let text = message.text as NSString
            for entity in entities {
                switch entity.type {
                case let .TextUrl(url):
                    urls.append(url)
                case .Url:
                    if entity.range.upperBound <= text.length {
                        urls.append(text.substring(with: NSRange(location: entity.range.lowerBound, length: entity.range.count)))
                    }
                default:
                    break
                }
            }
        }
        for media in message.media {
            if let webpage = media as? TelegramMediaWebpage, case let .Loaded(content) = webpage.content {
                urls.append(content.url)
            }
        }
        for attribute in message.attributes {
            if let markup = attribute as? ReplyMarkupMessageAttribute {
                for row in markup.rows {
                    for button in row.buttons {
                        if case let .url(url) = button.action {
                            urls.append(url)
                        }
                    }
                }
            }
        }
        return ALinkgramLiteAdFilter.shared.reason(text: message.text, urls: urls, senderId: message.author?.id.toInt64(), manualOnly: manualOnly) != nil
    }
}
