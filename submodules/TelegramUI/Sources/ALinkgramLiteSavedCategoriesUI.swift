// [ALinkgram Lite] Saved Messages categories: history rows, pickers and sync (whole file is ALinkgram Lite code).
// - In Saved Messages, a row at the bottom ("Category: All · Tap to choose") opens the category list;
//   choosing one shows only its messages (with its subcategories).
// - Long-press a message in Saved Messages > "Add to Category…" assigns it (tap again to remove).
// - The state syncs as a JSON document in Saved Messages with the caption tag `#alinkgramlite_categories`;
//   that message is hidden in the chat, shared media and search, and the chat list shows "Categories synced".
import Foundation
import UIKit
import SwiftSignalKit
import Postbox
import TelegramCore
import Display
import AccountContext
import TelegramPresentationData
import PromptUI
import ALinkgramLiteCore

enum ALinkgramLiteSavedCategoriesUI {
    static let menuUrl = "alinkgramlite://categories"

    static func store(_ context: AccountContext) -> ALinkgramLiteSavedCategories {
        return ALinkgramLiteSavedCategories.forAccount(context.account.peerId.toInt64())
    }

    /// The hidden sync document.
    static func isSyncMessage(_ message: Message, accountPeerId: PeerId) -> Bool {
        guard message.id.peerId == accountPeerId, message.text.contains(ALinkgramLiteSavedCategories.syncTag) else {
            return false
        }
        return message.media.contains(where: { $0 is TelegramMediaFile })
    }

    static func isSyncMessage(_ message: EngineMessage, accountPeerId: EnginePeer.Id) -> Bool {
        return isSyncMessage(message._asMessage(), accountPeerId: accountPeerId)
    }

    // MARK: History

    /// The row at the bottom of Saved Messages; nil while there are no categories.
    static func bottomRow(after lastMessage: Message, context: AccountContext, languageCode: String) -> Message? {
        let store = self.store(context)
        guard !store.state.folders.isEmpty else {
            return nil
        }
        var name: String?
        var count: Int?
        if let id = store.activeFolderId, let folder = store.folder(id: id) {
            name = folder.name
            count = store.count(deep: id)
        }
        let text = ALinkgramLiteStrings.categoriesRow(current: name, count: count, languageCode: languageCode)
        let length = (text as NSString).length
        return Message(
            stableId: UInt32.max &- 19_000,
            stableVersion: UInt32(truncatingIfNeeded: text.hashValue),
            id: MessageId(peerId: lastMessage.id.peerId, namespace: Namespaces.Message.Local, id: Int32.max - 1),
            globallyUniqueId: nil,
            groupingKey: nil,
            groupInfo: nil,
            threadId: lastMessage.threadId,
            timestamp: lastMessage.timestamp,
            flags: [.Incoming],
            tags: [],
            globalTags: [],
            localTags: [],
            customTags: [],
            forwardInfo: nil,
            author: nil,
            text: "",
            attributes: [],
            media: [TelegramMediaAction(action: .customText(text: text, entities: [MessageTextEntity(range: 0 ..< length, type: .TextUrl(url: menuUrl))], additionalAttributes: nil))],
            peers: SimpleDictionary<PeerId, Peer>(),
            associatedMessages: SimpleDictionary<MessageId, Message>(),
            associatedMessageIds: [],
            associatedMedia: [:],
            associatedThreadInfo: nil,
            associatedStories: [:]
        )
    }

    // MARK: Pickers

    /// Handles a tap on the bottom row; returns false for any other URL.
    static func handleUrl(_ url: String, context: AccountContext, present: @escaping (ViewController) -> Void) -> Bool {
        guard url == menuUrl else {
            return false
        }
        self.presentFilterMenu(context: context, present: present)
        return true
    }

    private static func presentFilterMenu(context: AccountContext, present: @escaping (ViewController) -> Void) {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let languageCode = presentationData.strings.baseLanguageCode
        let store = self.store(context)
        let actionSheet = ActionSheetController(presentationData: presentationData)
        var items: [ActionSheetItem] = []
        let mark: (String?) -> String = { id in
            return store.activeFolderId == id ? "✓ " : ""
        }
        items.append(ActionSheetButtonItem(title: mark(nil) + ALinkgramLiteStrings.allMessages(languageCode: languageCode), color: .accent, action: { [weak actionSheet] in
            actionSheet?.dismissAnimated()
            store.setActiveFolder(nil)
        }))
        for root in store.rootFolders {
            items.append(ActionSheetButtonItem(title: "\(mark(root.id))\(root.name) (\(store.count(deep: root.id)))", color: .accent, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
                store.setActiveFolder(root.id)
            }))
            for child in store.children(of: root.id) {
                items.append(ActionSheetButtonItem(title: "\(mark(child.id))\(root.name) › \(child.name) (\(store.count(deep: child.id)))", color: .accent, action: { [weak actionSheet] in
                    actionSheet?.dismissAnimated()
                    store.setActiveFolder(child.id)
                }))
            }
        }
        items.append(ActionSheetButtonItem(title: ALinkgramLiteStrings.deleteCategories(languageCode: languageCode), color: .destructive, action: { [weak actionSheet] in
            actionSheet?.dismissAnimated()
            self.presentDeleteMenu(context: context, present: present)
        }))
        actionSheet.setItemGroups([ActionSheetItemGroup(items: items), ActionSheetItemGroup(items: [
            ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
            })
        ])])
        present(actionSheet)
    }

    private static func presentDeleteMenu(context: AccountContext, present: @escaping (ViewController) -> Void) {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let languageCode = presentationData.strings.baseLanguageCode
        let store = self.store(context)
        let actionSheet = ActionSheetController(presentationData: presentationData)
        var items: [ActionSheetItem] = []
        for root in store.rootFolders {
            for folder in [root] + store.children(of: root.id) {
                let title = folder.parentId == nil ? folder.name : "\(root.name) › \(folder.name)"
                items.append(ActionSheetButtonItem(title: ALinkgramLiteStrings.deleteCategory(title, languageCode: languageCode), color: .destructive, action: { [weak actionSheet] in
                    actionSheet?.dismissAnimated()
                    store.deleteFolder(id: folder.id)
                }))
            }
        }
        actionSheet.setItemGroups([ActionSheetItemGroup(items: items), ActionSheetItemGroup(items: [
            ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
            })
        ])])
        present(actionSheet)
    }

    /// "Add to Category…" for one Saved Messages message.
    static func presentAssignMenu(context: AccountContext, messageId: MessageId, present: @escaping (ViewController) -> Void) {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let languageCode = presentationData.strings.baseLanguageCode
        let store = self.store(context)
        let actionSheet = ActionSheetController(presentationData: presentationData)
        var items: [ActionSheetItem] = []
        let id = messageId.id
        for root in store.rootFolders {
            for folder in [root] + store.children(of: root.id) {
                let title = folder.parentId == nil ? folder.name : "\(root.name) › \(folder.name)"
                let checked = store.isAssigned(messageId: id, folderId: folder.id)
                items.append(ActionSheetButtonItem(title: (checked ? "✓ " : "") + title, color: .accent, action: { [weak actionSheet] in
                    actionSheet?.dismissAnimated()
                    store.toggle(messageId: id, folderId: folder.id)
                }))
            }
        }
        items.append(ActionSheetButtonItem(title: ALinkgramLiteStrings.newCategory(languageCode: languageCode), color: .accent, action: { [weak actionSheet] in
            actionSheet?.dismissAnimated()
            self.presentNamePrompt(context: context, parentId: nil, assign: id, present: present)
        }))
        for root in store.rootFolders {
            items.append(ActionSheetButtonItem(title: ALinkgramLiteStrings.newSubcategory(root.name, languageCode: languageCode), color: .accent, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
                self.presentNamePrompt(context: context, parentId: root.id, assign: id, present: present)
            }))
        }
        actionSheet.setItemGroups([ActionSheetItemGroup(items: items), ActionSheetItemGroup(items: [
            ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
            })
        ])])
        present(actionSheet)
    }

    private static func presentNamePrompt(context: AccountContext, parentId: String?, assign messageId: Int32, present: @escaping (ViewController) -> Void) {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let languageCode = presentationData.strings.baseLanguageCode
        let controller = promptController(context: context, text: ALinkgramLiteStrings.categoryName(languageCode: languageCode), value: "", placeholder: ALinkgramLiteStrings.categoryName(languageCode: languageCode), characterLimit: 40, apply: { value in
            guard let value else {
                return
            }
            let store = self.store(context)
            if let folder = store.createFolder(name: value, parentId: parentId) {
                store.toggle(messageId: messageId, folderId: folder.id)
            }
        })
        present(controller)
    }
}

/// Uploads and downloads the categories document in Saved Messages (one instance per account).
final class ALinkgramLiteSavedCategoriesSync {
    private static var instances: [Int64: ALinkgramLiteSavedCategoriesSync] = [:]

    static func start(context: AccountContext) {
        let key = context.account.peerId.toInt64()
        if instances[key] != nil {
            return
        }
        let sync = ALinkgramLiteSavedCategoriesSync(context: context)
        instances[key] = sync
        sync.pull()
    }

    private let context: AccountContext
    private let store: ALinkgramLiteSavedCategories
    private let disposables = DisposableSet()
    private var pushTimer: SwiftSignalKit.Timer?

    private init(context: AccountContext) {
        self.context = context
        self.store = ALinkgramLiteSavedCategories.forAccount(context.account.peerId.toInt64())
        self.store.didChangeLocally = { [weak self] in
            self?.schedulePush()
        }
    }

    private func syncMessages() -> Signal<[Message], NoError> {
        let accountPeerId = self.context.account.peerId
        return self.context.engine.messages.searchMessages(location: .peer(peerId: accountPeerId, fromId: nil, tags: .file, reactions: nil, threadId: nil, minDate: nil, maxDate: nil), query: ALinkgramLiteSavedCategories.syncTag, state: nil, limit: 20)
        |> map { result, _ -> [Message] in
            return result.messages.filter { ALinkgramLiteSavedCategoriesUI.isSyncMessage($0, accountPeerId: accountPeerId) }.sorted(by: { $0.timestamp > $1.timestamp })
        }
        |> take(1)
    }

    /// Takes the newer of the local and the uploaded state; uploads ours when it is newer.
    private func pull() {
        let context = self.context
        self.disposables.add((self.syncMessages()
        |> mapToSignal { messages -> Signal<Data?, NoError> in
            guard let message = messages.first, let file = message.media.first(where: { $0 is TelegramMediaFile }) as? TelegramMediaFile else {
                return .single(nil)
            }
            let fetch = context.engine.resources.fetch(reference: .media(media: .message(message: MessageReference(message), media: file), resource: file.resource), userLocation: .peer(message.id.peerId), userContentType: .file)
            let data = context.engine.resources.data(resource: EngineMediaResource(file.resource))
            |> filter { $0.isComplete }
            |> take(1)
            |> map { data -> Data? in
                return try? Data(contentsOf: URL(fileURLWithPath: data.path))
            }
            return Signal<Data?, NoError> { subscriber in
                let fetchDisposable = fetch.startStandalone()
                let dataDisposable = data.startStandalone(next: { value in
                    subscriber.putNext(value)
                    subscriber.putCompletion()
                })
                return ActionDisposable {
                    fetchDisposable.dispose()
                    dataDisposable.dispose()
                }
            }
            |> timeout(30.0, queue: .mainQueue(), alternate: .single(nil))
        }
        |> deliverOnMainQueue).startStrict(next: { [weak self] data in
            guard let self else {
                return
            }
            if self.store.merge(remote: data) {
                self.schedulePush()
            }
        }))
    }

    private func schedulePush() {
        self.pushTimer?.invalidate()
        let timer = SwiftSignalKit.Timer(timeout: 4.0, repeat: false, completion: { [weak self] in
            self?.push()
        }, queue: .mainQueue())
        self.pushTimer = timer
        timer.start()
    }

    /// Sends the current state as a new muted document, then deletes the older copies.
    private func push() {
        guard let data = self.store.encodedForSync() else {
            return
        }
        let context = self.context
        let accountPeerId = context.account.peerId
        let languageCode = context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode
        self.disposables.add((self.syncMessages()
        |> deliverOnMainQueue).startStrict(next: { oldMessages in
            let resource = LocalFileMediaResource(fileId: Int64.random(in: Int64.min ... Int64.max), size: Int64(data.count))
            context.engine.resources.storeResourceData(id: EngineMediaResource.Id(resource.id), data: data)
            let file = TelegramMediaFile(fileId: MediaId(namespace: Namespaces.Media.LocalFile, id: Int64.random(in: Int64.min ... Int64.max)), partialReference: nil, resource: resource, previewRepresentations: [], videoThumbnails: [], immediateThumbnailData: nil, mimeType: "application/json", size: Int64(data.count), attributes: [.FileName(fileName: ALinkgramLiteSavedCategories.syncFileName)], alternativeRepresentations: [])
            let caption = "\(ALinkgramLiteSavedCategories.syncTag) \(ALinkgramLiteStrings.syncCaption(languageCode: languageCode))"
            let message = EnqueueMessage.message(text: caption, attributes: [NotificationInfoMessageAttribute(flags: .muted)], inlineStickers: [:], mediaReference: .standalone(media: file), threadId: nil, replyToMessageId: nil, replyToStoryId: nil, localGroupingKey: nil, correlationId: nil, bubbleUpEmojiOrStickersets: [])
            let _ = (enqueueMessages(account: context.account, peerId: accountPeerId, messages: [message])
            |> deliverOnMainQueue).startStandalone(next: { _ in
                let oldIds = oldMessages.map(\.id).filter { $0.namespace == Namespaces.Message.Cloud }
                if !oldIds.isEmpty {
                    let _ = context.engine.messages.deleteMessagesInteractively(messageIds: oldIds, type: .forEveryone).startStandalone()
                }
            })
        }))
    }
}
