import Foundation
import SwiftSignalKit

/// Saved Messages categories (two levels) for one account. Messages are Saved Messages message ids.
/// The whole state syncs across devices as a JSON document in Saved Messages (see `syncTag`), which the
/// app hides everywhere.
public final class ALinkgramLiteSavedCategories {
    public struct Folder: Codable, Equatable {
        public var id: String
        public var name: String
        public var parentId: String?
    }

    public struct State: Codable, Equatable {
        public var version: Int = 1
        public var updatedAt: Double = 0
        public var folders: [Folder] = []
        /// folder id -> Saved Messages message ids
        public var items: [String: [Int32]] = [:]
    }

    public static let syncTag = "#alinkgramlite_categories"
    public static let syncFileName = "alinkgramlite-categories.json"

    private static var instances: [Int64: ALinkgramLiteSavedCategories] = [:]

    public static func forAccount(_ accountPeerId: Int64) -> ALinkgramLiteSavedCategories {
        if let current = instances[accountPeerId] {
            return current
        }
        let instance = ALinkgramLiteSavedCategories(accountPeerId: accountPeerId)
        instances[accountPeerId] = instance
        return instance
    }

    private let defaultsKey: String
    public private(set) var state: State
    /// The category whose messages Saved Messages shows; nil shows everything. This launch only.
    public private(set) var activeFolderId: String?
    private let versionValue = ValuePromise<Int>(0, ignoreRepeated: true)
    private var versionCounter = 0
    /// Called after a local change, so the sync can upload it.
    public var didChangeLocally: (() -> Void)?

    private init(accountPeerId: Int64) {
        self.defaultsKey = "ALinkgramLite.SavedCategories.\(accountPeerId)"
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

    private func mutate(_ f: (inout State) -> Void) {
        var state = self.state
        f(&state)
        guard state != self.state else {
            return
        }
        state.updatedAt = Date().timeIntervalSince1970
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
        let folder = Folder(id: String(Int64(Date().timeIntervalSince1970 * 1_000_000), radix: 36), name: name, parentId: parentId)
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

    /// Deleting a category also deletes its subcategories and their assignments.
    public func deleteFolder(id: String) {
        let removed = Set([id] + self.children(of: id).map(\.id))
        self.mutate { state in
            state.folders.removeAll(where: { removed.contains($0.id) })
            for folderId in removed {
                state.items.removeValue(forKey: folderId)
            }
        }
        if let active = self.activeFolderId, removed.contains(active) {
            self.activeFolderId = nil
            self.bump()
        }
    }

    // MARK: Assignments

    public func isAssigned(messageId: Int32, folderId: String) -> Bool {
        return self.state.items[folderId]?.contains(messageId) ?? false
    }

    public func toggle(messageId: Int32, folderId: String) {
        self.mutate { state in
            var ids = state.items[folderId] ?? []
            if let index = ids.firstIndex(of: messageId) {
                ids.remove(at: index)
            } else {
                ids.append(messageId)
            }
            state.items[folderId] = ids.isEmpty ? nil : ids
        }
    }

    /// Messages of a category including its subcategories.
    public func messageIds(deep folderId: String) -> Set<Int32> {
        var result = Set(self.state.items[folderId] ?? [])
        for child in self.children(of: folderId) {
            result.formUnion(self.state.items[child.id] ?? [])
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

    /// Applies a state downloaded from Saved Messages when it is newer than ours.
    /// Returns true when ours is newer (so it should be uploaded instead).
    @discardableResult
    public func merge(remote data: Data?) -> Bool {
        guard let data, let remote = try? JSONDecoder().decode(State.self, from: data) else {
            return !self.state.folders.isEmpty
        }
        if remote.updatedAt > self.state.updatedAt {
            self.state = remote
            self.save()
            self.bump()
            return false
        }
        return remote.updatedAt < self.state.updatedAt
    }
}
