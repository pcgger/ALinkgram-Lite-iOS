// [ALinkgram Lite] Settings › ALinkgram Lite (whole file is ALinkgram Lite code).
//
// One generic list (`Page`) drives the main screen and its four sub-pages: keywords, messages marked as ads,
// hidden senders and Saved Messages categories. Everything is stored by ALinkgramLiteCore (UserDefaults and,
// for categories, the per-account store that syncs through Saved Messages).
import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext
import ItemListUI
import PromptUI
import PresentationDataUtils
import ALinkgramLiteCore

private enum Page {
    case main
    case keywords
    case marked
    case hidden
    case categories
}

/// A row of a page. `key` names what the row does; the arguments map keys to actions.
private enum RowKind: Equatable {
    case header(String)
    case footer(String)
    case toggle(title: String, value: Bool, enabled: Bool)
    case disclosure(title: String, label: String)
    case action(title: String, destructive: Bool)
    case info(title: String, label: String)
    /// `generation` changes after a keyword is added, so the field is rebuilt empty.
    case input(placeholder: String, generation: Int)
}

private struct Row: ItemListNodeEntry {
    let section: ItemListSectionId
    let stableId: Int32
    let key: String
    let kind: RowKind

    static func <(lhs: Row, rhs: Row) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    static func ==(lhs: Row, rhs: Row) -> Bool {
        return lhs.section == rhs.section && lhs.stableId == rhs.stableId && lhs.key == rhs.key && lhs.kind == rhs.kind
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! Arguments
        switch self.kind {
        case let .header(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .footer(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .toggle(title, value, enabled):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: title, value: value, enabled: enabled, sectionId: self.section, style: .blocks, updated: { value in
                arguments.toggle(self.key, value)
            })
        case let .disclosure(title, label):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: label, sectionId: self.section, style: .blocks, action: {
                arguments.tap(self.key)
            })
        case let .action(title, destructive):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: title, kind: destructive ? .destructive : .generic, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.tap(self.key)
            })
        case let .info(title, label):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: label, sectionId: self.section, style: .blocks, disclosureStyle: .none, action: nil)
        case let .input(placeholder, _):
            return ItemListSingleLineInputItem(presentationData: presentationData, systemStyle: .glass, title: NSAttributedString(), text: arguments.inputText(), placeholder: placeholder, returnKeyType: .done, sectionId: self.section, textUpdated: { text in
                arguments.inputUpdated(text)
            }, action: {
                arguments.inputDone()
            })
        }
    }
}

private final class Arguments {
    let toggle: (String, Bool) -> Void
    let tap: (String) -> Void
    let inputText: () -> String
    let inputUpdated: (String) -> Void
    let inputDone: () -> Void

    init(toggle: @escaping (String, Bool) -> Void, tap: @escaping (String) -> Void, inputText: @escaping () -> String, inputUpdated: @escaping (String) -> Void, inputDone: @escaping () -> Void) {
        self.toggle = toggle
        self.tap = tap
        self.inputText = inputText
        self.inputUpdated = inputUpdated
        self.inputDone = inputDone
    }
}

/// Builds rows section by section with increasing ids.
private struct RowBuilder {
    var rows: [Row] = []
    private var section: Int32 = -1
    private var nextId: Int32 = 0

    mutating func section(_ header: String?) {
        self.section += 1
        if let header {
            self.add("header.\(self.section)", .header(header))
        }
    }

    mutating func add(_ key: String, _ kind: RowKind) {
        self.rows.append(Row(section: ItemListSectionId(self.section), stableId: self.nextId, key: key, kind: kind))
        self.nextId += 1
    }
}

/// Settings › ALinkgram Lite.
public func aLinkgramLiteSettingsController(context: AccountContext) -> ViewController {
    ALinkgramLitePro.shared.loadOffers()
    return makePage(.main, context: context)
}

private func appVersion() -> String {
    let info = Bundle.main.infoDictionary
    let version = info?["CFBundleShortVersionString"] as? String ?? "?"
    let build = info?["CFBundleVersion"] as? String ?? "?"
    return "\(version) (\(build))"
}

private func makePage(_ page: Page, context: AccountContext) -> ViewController {
    let filter = ALinkgramLiteAdFilter.shared
    let categories = ALinkgramLiteSavedCategories.forAccount(context.account.peerId.toInt64(), userId: context.account.peerId.id._internalGetInt64Value())
    // Local changes that the stores do not signal (video switch, the keyword being typed).
    let localVersion = ValuePromise<Int>(0, ignoreRepeated: true)
    var localCounter = 0
    let bumpLocal = {
        localCounter += 1
        localVersion.set(localCounter)
    }
    var keywordInput = ""
    var keywordGeneration = 0
    var pushImpl: ((ViewController) -> Void)?
    var presentImpl: ((ViewController) -> Void)?

    let strings = { () -> String in
        return context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode
    }

    let presentActions = { (title: String?, actions: [(String, Bool, () -> Void)]) in
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let actionSheet = ActionSheetController(presentationData: presentationData)
        var items: [ActionSheetItem] = []
        if let title {
            items.append(ActionSheetTextItem(title: title))
        }
        for (actionTitle, destructive, action) in actions {
            items.append(ActionSheetButtonItem(title: actionTitle, color: destructive ? .destructive : .accent, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
                action()
            }))
        }
        actionSheet.setItemGroups([ActionSheetItemGroup(items: items), ActionSheetItemGroup(items: [
            ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
            })
        ])])
        presentImpl?(actionSheet)
    }

    let addKeyword = {
        let keyword = keywordInput.trimmingCharacters(in: .whitespacesAndNewlines)
        keywordInput = ""
        keywordGeneration += 1
        guard !keyword.isEmpty else {
            bumpLocal()
            return
        }
        // Without Pro: five keywords (as ALinkgram)
        if !ALinkgramLitePro.shared.canAddFilterKeyword(existing: filter.settings.keywords.count) {
            bumpLocal()
            pushImpl?(aLinkgramLiteProController(context: context, feature: .filterKeywords))
            return
        }
        filter.updateSettings { settings in
            var settings = settings
            if !settings.keywords.contains(where: { $0.lowercased() == keyword.lowercased() }) {
                settings.keywords.append(keyword)
            }
            return settings
        }
        bumpLocal()
    }

    // New category (parentId nil) or subcategory; without Pro at most three (as ALinkgram).
    let createCategory = { (parentId: String?) in
        let l = strings()
        if !ALinkgramLitePro.shared.canAddFavoriteFolder(existing: categories.state.folders.count) {
            pushImpl?(aLinkgramLiteProController(context: context, feature: .favoriteFolders))
            return
        }
        let prompt = promptController(context: context, text: ALinkgramLiteStrings.categoryName(languageCode: l), value: "", placeholder: ALinkgramLiteStrings.categoryName(languageCode: l), characterLimit: 40, apply: { value in
            if let value {
                categories.createFolder(name: value, parentId: parentId)
            }
        })
        presentImpl?(prompt)
    }

    let arguments = Arguments(toggle: { key, value in
        switch key {
        case "adFilter":
            filter.updateSettings { settings in
                var settings = settings
                settings.isEnabled = value
                return settings
            }
        case "inviteLinks":
            // An automatic rule: turning it on needs Pro; turning it off is always allowed.
            if value && !ALinkgramLitePro.shared.isPro {
                bumpLocal()
                pushImpl?(aLinkgramLiteProController(context: context, feature: .filterAuto))
                return
            }
            filter.updateSettings { settings in
                var settings = settings
                settings.filterInviteLinks = value
                return settings
            }
        case "videoScrub":
            ALinkgramLiteFeatures.videoScrubEnabled = value
            bumpLocal()
        default:
            break
        }
    }, tap: { key in
        let l = strings()
        switch key {
        case "pro":
            pushImpl?(aLinkgramLiteProController(context: context))
        case "keywords":
            pushImpl?(makePage(.keywords, context: context))
        case "marked":
            pushImpl?(makePage(.marked, context: context))
        case "hidden":
            pushImpl?(makePage(.hidden, context: context))
        case "categories":
            pushImpl?(makePage(.categories, context: context))
        case "newCategory":
            createCategory(nil)
        case "translation":
            // Downloads happen inside the app (Apple's Translation download sheet), not in the Settings app.
            if #available(iOS 18.0, *) {
                pushImpl?(aLinkgramLiteTranslationLanguagesController(context: context))
            }
        case "source":
            context.sharedContext.applicationBindings.openUrl(ALinkgramLiteLinks.sourceCode)
        case "feedback":
            context.sharedContext.applicationBindings.openUrl(ALinkgramLiteLinks.feedback)
        case "restoreKeywords":
            filter.updateSettings { settings in
                var settings = settings
                settings.keywords = ALinkgramLiteAdFilter.Settings.defaultKeywords
                return settings
            }
        case "clearMarked":
            presentActions(nil, [(ALinkgramLiteStrings.Settings.clearAll(l), true, {
                filter.updateSettings { settings in
                    var settings = settings
                    settings.markedTexts = []
                    return settings
                }
            })])
        case "clearHidden":
            presentActions(nil, [(ALinkgramLiteStrings.Settings.clearAll(l), true, {
                filter.updateSettings { settings in
                    var settings = settings
                    settings.blockedSenders = []
                    return settings
                }
            })])
        default:
            if key.hasPrefix("keyword.") {
                let keyword = String(key.dropFirst("keyword.".count))
                presentActions(keyword, [(ALinkgramLiteStrings.Settings.delete(l), true, {
                    filter.updateSettings { settings in
                        var settings = settings
                        settings.keywords.removeAll(where: { $0 == keyword })
                        return settings
                    }
                })])
            } else if key.hasPrefix("marked.") {
                let text = String(key.dropFirst("marked.".count))
                presentActions(String(text.prefix(120)), [(ALinkgramLiteStrings.Settings.remove(l), true, {
                    filter.setMarked(text: text, marked: false)
                })])
            } else if key.hasPrefix("hidden.") {
                if let id = Int64(key.dropFirst("hidden.".count)) {
                    presentActions(nil, [(ALinkgramLiteStrings.Settings.remove(l), true, {
                        filter.setBlocked(sender: id, blocked: false)
                    })])
                }
            } else if key.hasPrefix("category.") {
                let id = String(key.dropFirst("category.".count))
                guard let folder = categories.folder(id: id) else {
                    return
                }
                var actions: [(String, Bool, () -> Void)] = []
                if folder.parentId == nil {
                    actions.append((ALinkgramLiteStrings.newSubcategory(folder.name, languageCode: l), false, {
                        createCategory(folder.id)
                    }))
                }
                presentActions(folder.name, actions + [
                    (ALinkgramLiteStrings.Settings.rename(l), false, {
                        let prompt = promptController(context: context, text: ALinkgramLiteStrings.categoryName(languageCode: l), value: folder.name, placeholder: ALinkgramLiteStrings.categoryName(languageCode: l), characterLimit: 40, apply: { value in
                            if let value {
                                categories.renameFolder(id: id, name: value)
                            }
                        })
                        presentImpl?(prompt)
                    }),
                    (ALinkgramLiteStrings.Settings.delete(l), true, {
                        categories.deleteFolder(id: id)
                    })
                ])
            }
        }
    }, inputText: {
        return keywordInput
    }, inputUpdated: { text in
        keywordInput = text
    }, inputDone: {
        addKeyword()
    })

    // Hidden senders are shown by name.
    let hiddenPeers: Signal<[Int64: String], NoError>
    if case .hidden = page {
        hiddenPeers = filter.versionSignal
        |> mapToSignal { _ -> Signal<[Int64: String], NoError> in
            let ids = filter.settings.blockedSenders
            return context.engine.data.get(EngineDataMap(ids.map { TelegramEngine.EngineData.Item.Peer.Peer(id: EnginePeer.Id($0)) }))
            |> map { peers -> [Int64: String] in
                var result: [Int64: String] = [:]
                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                for (id, peer) in peers {
                    if let peer {
                        result[id.toInt64()] = peer.displayTitle(strings: presentationData.strings, displayOrder: presentationData.nameDisplayOrder)
                    }
                }
                return result
            }
        }
    } else {
        hiddenPeers = .single([:])
    }

    let signal = combineLatest(queue: .mainQueue(),
        context.sharedContext.presentationData,
        filter.versionSignal,
        categories.versionSignal,
        localVersion.get(),
        hiddenPeers
    )
    |> map { presentationData, _, _, _, hiddenNames -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let l = presentationData.strings.baseLanguageCode
        let S = ALinkgramLiteStrings.Settings.self
        let settings = filter.settings
        var b = RowBuilder()
        let title: String
        switch page {
        case .main:
            title = S.title(l)
            let pro = ALinkgramLitePro.shared
            b.section(nil)
            let lifetimeFree = pro.offers.first(where: { $0.id == ALinkgramLitePro.ProductId.lifetime })?.isFree ?? false
            b.add("pro", .disclosure(title: ALinkgramLiteStrings.Pro.title(l), label: pro.isPro ? ALinkgramLiteStrings.Pro.active(l) : (lifetimeFree ? ALinkgramLiteStrings.Pro.claimFree(l) : ALinkgramLiteStrings.Pro.upgrade(l))))

            b.section(S.adFilterHeader(l))
            b.add("adFilter", .toggle(title: S.adFilterEnabled(l), value: settings.isEnabled, enabled: true))
            b.add("inviteLinks", .toggle(title: S.filterInviteLinks(l), value: settings.filterInviteLinks && pro.isPro, enabled: settings.isEnabled))
            b.add("keywords", .disclosure(title: S.keywords(l), label: "\(settings.keywords.count)"))
            b.add("marked", .disclosure(title: S.markedAds(l), label: "\(settings.markedTexts.count)"))
            b.add("hidden", .disclosure(title: S.hiddenSenders(l), label: "\(settings.blockedSenders.count)"))
            b.add("adFilter.footer", .footer(S.adFilterFooter(l)))

            b.section(S.categoriesHeader(l))
            b.add("categories", .disclosure(title: S.categories(l), label: "\(categories.state.folders.count)"))
            b.add("categories.footer", .footer(S.categoriesFooter(l)))

            b.section(S.videoHeader(l))
            b.add("videoScrub", .toggle(title: S.videoScrub(l), value: ALinkgramLiteFeatures.videoScrubEnabled, enabled: true))
            b.add("video.footer", .footer(S.videoFooter(l)))

            b.section(S.translationHeader(l))
            if #available(iOS 18.0, *) {
                b.add("translation", .disclosure(title: S.translationLanguages(l), label: ""))
            } else {
                b.add("translation.info", .info(title: S.translationLanguages(l), label: S.translationUnavailable(l)))
            }
            b.add("translation.footer", .footer(S.translationFooter(l)))

            b.section(S.aboutHeader(l))
            b.add("version", .info(title: S.version(l), label: appVersion()))
            b.add("source", .disclosure(title: S.sourceCode(l), label: "GitHub"))
            b.add("feedback", .disclosure(title: S.feedback(l), label: ""))
            b.add("about.footer", .footer(S.aboutFooter(l)))
        case .keywords:
            title = S.keywords(l)
            b.section(nil)
            b.add("input.\(keywordGeneration)", .input(placeholder: S.addKeyword(l), generation: keywordGeneration))
            b.section(nil)
            if settings.keywords.isEmpty {
                b.add("keywords.empty", .info(title: S.empty(l), label: ""))
            }
            for keyword in settings.keywords {
                b.add("keyword.\(keyword)", .action(title: keyword, destructive: false))
            }
            b.add("keywords.footer", .footer(S.keywordsFooter(l)))
            b.section(nil)
            b.add("restoreKeywords", .action(title: S.restoreDefaultKeywords(l), destructive: false))
        case .marked:
            title = S.markedAds(l)
            b.section(nil)
            if settings.markedTexts.isEmpty {
                b.add("marked.empty", .info(title: S.empty(l), label: ""))
            }
            for text in settings.markedTexts {
                let preview = text.replacingOccurrences(of: "\n", with: " ")
                b.add("marked.\(text)", .action(title: String(preview.prefix(60)), destructive: false))
            }
            b.add("marked.footer", .footer(S.markedFooter(l)))
            if !settings.markedTexts.isEmpty {
                b.section(nil)
                b.add("clearMarked", .action(title: S.clearAll(l), destructive: true))
            }
        case .hidden:
            title = S.hiddenSenders(l)
            b.section(nil)
            if settings.blockedSenders.isEmpty {
                b.add("hidden.empty", .info(title: S.empty(l), label: ""))
            }
            for id in settings.blockedSenders {
                b.add("hidden.\(id)", .action(title: hiddenNames[id] ?? "ID \(id)", destructive: false))
            }
            b.add("hidden.footer", .footer(S.hiddenFooter(l)))
            if !settings.blockedSenders.isEmpty {
                b.section(nil)
                b.add("clearHidden", .action(title: S.clearAll(l), destructive: true))
            }
        case .categories:
            title = S.categories(l)
            b.section(nil)
            b.add("newCategory", .action(title: ALinkgramLiteStrings.newCategory(languageCode: l), destructive: false))
            b.section(nil)
            if categories.rootFolders.isEmpty {
                b.add("categories.empty", .info(title: S.noCategories(l), label: ""))
            }
            for root in categories.rootFolders {
                b.add("category.\(root.id)", .disclosure(title: root.name, label: "\(categories.count(deep: root.id))"))
                for child in categories.children(of: root.id) {
                    b.add("category.\(child.id)", .disclosure(title: "    › \(child.name)", label: "\(categories.count(deep: child.id))"))
                }
            }
            b.add("categories.footer", .footer(S.categoryActionsFooter(l)))
        }

        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(title), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: b.rows, style: .blocks, animateChanges: true)
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    pushImpl = { [weak controller] c in
        controller?.push(c)
    }
    presentImpl = { [weak controller] c in
        controller?.present(c, in: .window(.root))
    }
    return controller
}

/// The Settings row icon: the app icon's Phone-green gradient with a white "A", drawn like Telegram's 30×30
/// settings icons (`renderSettingsIcon`: rounded with a corner radius of 8).
public let aLinkgramLiteSettingsIcon: UIImage = {
    let size = CGSize(width: 30.0, height: 30.0)
    let renderer = UIGraphicsImageRenderer(size: size)
    return renderer.image { rendererContext in
        let context = rendererContext.cgContext
        context.addPath(UIBezierPath(roundedRect: CGRect(origin: CGPoint(), size: size), cornerRadius: 8.0).cgPath)
        context.clip()
        let colors = [UIColor(red: 0.37, green: 0.89, blue: 0.43, alpha: 1.0).cgColor, UIColor(red: 0.13, green: 0.73, blue: 0.27, alpha: 1.0).cgColor]
        var locations: [CGFloat] = [0.0, 1.0]
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: &locations) {
            context.drawLinearGradient(gradient, start: CGPoint(), end: CGPoint(x: 0.0, y: size.height), options: [])
        }
        let font: UIFont
        if let descriptor = UIFont.systemFont(ofSize: 19.0, weight: .heavy).fontDescriptor.withDesign(.rounded) {
            font = UIFont(descriptor: descriptor, size: 19.0)
        } else {
            font = UIFont.systemFont(ofSize: 19.0, weight: .heavy)
        }
        let text = NSAttributedString(string: "A", attributes: [.font: font, .foregroundColor: UIColor.white])
        let textSize = text.size()
        text.draw(at: CGPoint(x: (size.width - textSize.width) / 2.0, y: (size.height - textSize.height) / 2.0))
    }
}()
