import Foundation
import SwiftSignalKit

/// Saved Messages categories (two levels) for one account, in ALinkgram's format so both apps share them.
///
/// ALinkgram (`core/local_store.dart` `Favorites`, `core/fav_sync.dart`) keeps the state as a JSON document in
/// Saved Messages whose caption contains `#alinkgram_favorites`; the newer copy (by `updatedAt`, milliseconds) wins
/// and older copies are deleted. Items name messages by TDLib ids: `chatId` is the Saved Messages chat (the
/// account's user id) and `messageId` is the server id × 2^20. Items that ALinkgram files from chats that forbid
/// saving (the original message in another chat) are kept untouched; this app only shows Saved Messages ones.
public final class ALinkgramLiteSavedCategories {
    public struct Folder: Codable, Equatable {
        public var id: String
        public var name: String
        public var parentId: String?
        public var color: Int

        init(id: String, name: String, parentId: String?, color: Int) {
            self.id = id
            self.name = name
            self.parentId = parentId
            self.color = color
        }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            self.id = try c.decode(String.self, forKey: .id)
            self.name = try c.decode(String.self, forKey: .name)
            self.parentId = try c.decodeIfPresent(String.self, forKey: .parentId)
            self.color = try c.decodeIfPresent(Int.self, forKey: .color) ?? 0
        }
    }

    public struct Item: Codable, Equatable {
        public var folderId: String
        public var chatId: Int64
        public var messageId: Int64
        public var chatTitle: String
        public var preview: String
        /// text / photo / video / file / other
        public var kind: String
        public var date: Int64
        public var addedAt: Int64
        public var srcChatId: Int64?
        public var srcMessageId: Int64?

        private enum CodingKeys: String, CodingKey {
            case folderId, chatId, messageId, chatTitle, preview, kind, date, addedAt, srcChatId, srcMessageId
        }

        init(folderId: String, chatId: Int64, messageId: Int64, chatTitle: String, preview: String, kind: String, date: Int64, addedAt: Int64) {
            self.folderId = folderId
            self.chatId = chatId
            self.messageId = messageId
            self.chatTitle = chatTitle
            self.preview = preview
            self.kind = kind
            self.date = date
            self.addedAt = addedAt
        }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            self.folderId = try c.decode(String.self, forKey: .folderId)
            self.chatId = try c.decode(Int64.self, forKey: .chatId)
            self.messageId = try c.decode(Int64.self, forKey: .messageId)
            self.chatTitle = try c.decodeIfPresent(String.self, forKey: .chatTitle) ?? ""
            self.preview = try c.decodeIfPresent(String.self, forKey: .preview) ?? ""
            self.kind = try c.decodeIfPresent(String.self, forKey: .kind) ?? "text"
            self.date = try c.decodeIfPresent(Int64.self, forKey: .date) ?? 0
            self.addedAt = try c.decodeIfPresent(Int64.self, forKey: .addedAt) ?? 0
            self.srcChatId = try c.decodeIfPresent(Int64.self, forKey: .srcChatId)
            self.srcMessageId = try c.decodeIfPresent(Int64.self, forKey: .srcMessageId)
        }

        public func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(self.folderId, forKey: .folderId)
            try c.encode(self.chatId, forKey: .chatId)
            try c.encode(self.messageId, forKey: .messageId)
            try c.encode(self.chatTitle, forKey: .chatTitle)
            try c.encode(self.preview, forKey: .preview)
            try c.encode(self.kind, forKey: .kind)
            try c.encode(self.date, forKey: .date)
            try c.encode(self.addedAt, forKey: .addedAt)
            try c.encodeIfPresent(self.srcChatId, forKey: .srcChatId)
            try c.encodeIfPresent(self.srcMessageId, forKey: .srcMessageId)
        }
    }

    public struct State: Codable, Equatable {
        public var version: Int = 1
        /// Last change, milliseconds since 1970 (ALinkgram's `updatedAt`).
        public var updatedAt: Int64 = 0
        public var folders: [Folder] = []
        public var items: [Item] = []

        init() {
        }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            self.version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
            self.updatedAt = try c.decodeIfPresent(Int64.self, forKey: .updatedAt) ?? 0
            self.folders = try c.decodeIfPresent([Folder].self, forKey: .folders) ?? []
            self.items = try c.decodeIfPresent([Item].self, forKey: .items) ?? []
        }
    }

    /// What this app files with a message (ALinkgram shows it in its favourites pages).
    public struct MessageInfo {
        public var chatTitle: String
        public var preview: String
        public var kind: String
        public var date: Int32

        public init(chatTitle: String, preview: String, kind: String, date: Int32) {
            self.chatTitle = chatTitle
            self.preview = preview
            self.kind = kind
            self.date = date
        }
    }

    /// ALinkgram's sync tag and file name; both apps read and write the same document.
    public static let syncTag = "#alinkgram_favorites"
    public static let syncFileName = "alinkgram-favorites.json"
    /// The first ALinkgram Lite test builds used their own document; it is hidden and deleted when found.
    public static let legacySyncTag = "#alinkgramlite_categories"

    public static func isSyncCaption(_ text: String) -> Bool {
        return text.contains(syncTag) || text.contains(legacySyncTag)
    }

    private static var instances: [Int64: ALinkgramLiteSavedCategories] = [:]

    /// - Parameters:
    ///   - accountPeerId: the account's peer id (`PeerId.toInt64()`), the storage key.
    ///   - userId: the account's user id, which is the Saved Messages chat id in ALinkgram's data.
    public static func forAccount(_ accountPeerId: Int64, userId: Int64) -> ALinkgramLiteSavedCategories {
        if let current = instances[accountPeerId] {
            return current
        }
        let instance = ALinkgramLiteSavedCategories(accountPeerId: accountPeerId, userId: userId)
        instances[accountPeerId] = instance
        return instance
    }

    /// TDLib message id of a Saved Messages message (server id × 2^20), as ALinkgram stores it.
    public static func tdlibMessageId(_ id: Int32) -> Int64 {
        return Int64(id) << 20
    }

    private let defaultsKey: String
    public let userId: Int64
    public private(set) var state: State
    /// The category whose messages Saved Messages shows; nil shows everything. This launch only.
    public private(set) var activeFolderId: String?
    private let versionValue = ValuePromise<Int>(0, ignoreRepeated: true)
    private var versionCounter = 0
    /// Called after a local change, so the sync can upload it.
    public var didChangeLocally: (() -> Void)?

    private init(accountPeerId: Int64, userId: Int64) {
        self.defaultsKey = "ALinkgramLite.Favorites.\(accountPeerId)"
        self.userId = userId
        if let data = UserDefaults.standard.data(forKey: self.defaultsKey), let state = try? JSONDecoder().decode(State.self, from: data) {
            self.state = state
        } else {
            self.state = State()
        }
    }

    public var versionSignal: Signal<Int, NoError> {
        return self.versionValue.get()
    }

    private func bump() {
        self.versionCounter += 1
        self.versionValue.set(self.versionCounter)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(self.state) {
            UserDefaults.standard.set(data, forKey: self.defaultsKey)
        }
    }

    private static func nowMs() -> Int64 {
        return Int64(Date().timeIntervalSince1970 * 1000.0)
    }

    private func mutate(_ f: (inout State) -> Void) {
        var state = self.state
        f(&state)
        guard state != self.state else {
            return
        }
        let now = ALinkgramLiteSavedCategories.nowMs()
        state.updatedAt = now > state.updatedAt ? now : state.updatedAt + 1
        self.state = state
        self.save()
        self.bump()
        self.didChangeLocally?()
    }

    // MARK: Folders

    public var rootFolders: [Folder] {
        return self.state.folders.filter { $0.parentId == nil }
    }

    public func children(of id: String) -> [Folder] {
        return self.state.folders.filter { $0.parentId == id }
    }

    public func folder(id: String) -> Folder? {
        return self.state.folders.first(where: { $0.id == id })
    }

    /// "Parent › Child" for a subcategory.
    public func path(_ folder: Folder) -> String {
        if let parentId = folder.parentId, let parent = self.folder(id: parentId) {
            return "\(parent.name) › \(folder.name)"
        }
        return folder.name
    }

    /// Only two levels: a parent must be a top-level category.
    @discardableResult
    public func createFolder(name: String, parentId: String?) -> Folder? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            return nil
        }
        var parentId = parentId
        if let id = parentId, self.folder(id: id)?.parentId != nil {
            parentId = self.folder(id: id)?.parentId
        }
        var number = Int64(Date().timeIntervalSince1970 * 1_000_000)
        while self.folder(id: String(number, radix: 36)) != nil {
            number += 1
        }
        let folder = Folder(id: String(number, radix: 36), name: name, parentId: parentId, color: self.state.folders.count % 6)
        self.mutate { state in
            state.folders.append(folder)
        }
        return folder
    }

    public func renameFolder(id: String, name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            return
        }
        self.mutate { state in
            if let index = state.folders.firstIndex(where: { $0.id == id }) {
                state.folders[index].name = name
            }
        }
    }

    /// Deleting a category also deletes its subcategories and their items (the messages stay in Saved Messages).
    public func deleteFolder(id: String) {
        let removed = Set([id] + self.children(of: id).map(\.id))
        self.mutate { state in
            state.folders.removeAll(where: { removed.contains($0.id) })
            state.items.removeAll(where: { removed.contains($0.folderId) })
        }
        if let active = self.activeFolderId, removed.contains(active) {
            self.activeFolderId = nil
            self.bump()
        }
    }

    // MARK: Items (Saved Messages messages, by their Postbox id)

    private static func isSavedItem(_ item: Item, userId: Int64, messageId: Int32) -> Bool {
        let tdlibId = ALinkgramLiteSavedCategories.tdlibMessageId(messageId)
        return (item.chatId == userId && item.messageId == tdlibId) || (item.srcChatId == userId && item.srcMessageId == tdlibId)
    }

    public func isAssigned(messageId: Int32, folderId: String) -> Bool {
        let userId = self.userId
        return self.state.items.contains(where: { $0.folderId == folderId && ALinkgramLiteSavedCategories.isSavedItem($0, userId: userId, messageId: messageId) })
    }

    public func toggle(messageId: Int32, folderId: String, info: MessageInfo) {
        guard self.folder(id: folderId) != nil else {
            return
        }
        let userId = self.userId
        self.mutate { state in
            if let index = state.items.firstIndex(where: { $0.folderId == folderId && ALinkgramLiteSavedCategories.isSavedItem($0, userId: userId, messageId: messageId) }) {
                state.items.remove(at: index)
            } else {
                state.items.append(Item(folderId: folderId, chatId: userId, messageId: ALinkgramLiteSavedCategories.tdlibMessageId(messageId), chatTitle: info.chatTitle, preview: String(info.preview.prefix(200)), kind: info.kind, date: Int64(info.date), addedAt: ALinkgramLiteSavedCategories.nowMs()))
            }
        }
    }

    /// Saved Messages message ids (Postbox) of a category including its subcategories.
    public func messageIds(deep folderId: String) -> Set<Int32> {
        let folderIds = Set([folderId] + self.children(of: folderId).map(\.id))
        var result = Set<Int32>()
        for item in self.state.items where folderIds.contains(item.folderId) {
            if item.chatId == self.userId {
                result.insert(Int32(truncatingIfNeeded: item.messageId >> 20))
            } else if item.srcChatId == self.userId, let srcMessageId = item.srcMessageId {
                result.insert(Int32(truncatingIfNeeded: srcMessageId >> 20))
            }
        }
        return result
    }

    public func count(deep folderId: String) -> Int {
        return self.messageIds(deep: folderId).count
    }

    // MARK: Filter

    public func setActiveFolder(_ id: String?) {
        guard self.activeFolderId != id else {
            return
        }
        self.activeFolderId = id
        self.bump()
    }

    /// The ids Saved Messages should show, or nil for all.
    public var visibleMessageIds: Set<Int32>? {
        guard let id = self.activeFolderId else {
            return nil
        }
        return self.messageIds(deep: id)
    }

    // MARK: Sync

    public func encodedForSync() -> Data? {
        return try? JSONEncoder().encode(self.state)
    }

    /// Applies a document downloaded from Saved Messages when it is newer than ours.
    /// Returns true when ours is newer or there is no document (so ours should be uploaded).
    @discardableResult
    public func merge(remote data: Data?) -> Bool {
        guard let data, let remote = try? JSONDecoder().decode(State.self, from: data) else {
            return !self.state.folders.isEmpty
        }
        if remote.updatedAt > self.state.updatedAt {
            self.state = remote
            if let active = self.activeFolderId, self.folder(id: active) == nil {
                self.activeFolderId = nil
            }
            self.save()
            self.bump()
            return false
        }
        return remote.updatedAt < self.state.updatedAt
    }
}
