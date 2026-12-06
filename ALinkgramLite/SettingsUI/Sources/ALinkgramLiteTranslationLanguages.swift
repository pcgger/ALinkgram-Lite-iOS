// [ALinkgram Lite] Settings › ALinkgram Lite › Offline Languages (whole file is ALinkgram Lite code).
//
// Lists common languages with whether Apple's on-device translation into the app language is downloaded.
// Tapping one asks the Translation framework to prepare that pair: iOS shows its own download sheet inside the app
// (no trip to the Settings app). iOS 18 or later.
import Foundation
import UIKit
import SwiftUI
import Translation
import Display
import SwiftSignalKit
import TelegramPresentationData
import AccountContext
import ItemListUI
import ALinkgramLiteCore

/// Language identifiers offered, in the order shown.
private let offeredLanguages: [String] = ["en", "zh-Hans", "zh-Hant", "ja", "ko", "ru", "es", "fr", "de", "it", "pt-BR", "ar", "tr", "uk", "id", "vi", "th", "pl", "nl", "hi"]

private enum LanguageStatus: Equatable {
    case unknown
    case installed
    case supported
    case unsupported
}

private enum LanguagesEntry: ItemListNodeEntry {
    case header(String)
    case language(Int32, id: String, name: String, label: String)
    case footer(String)

    var section: ItemListSectionId {
        return 0
    }

    var stableId: Int32 {
        switch self {
        case .header:
            return 0
        case let .language(index, _, _, _):
            return 1 + index
        case .footer:
            return 10_000
        }
    }

    static func <(lhs: LanguagesEntry, rhs: LanguagesEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let tap = arguments as! (String) -> Void
        switch self {
        case let .header(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .language(_, id, name, label):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: name, label: label, sectionId: self.section, style: .blocks, disclosureStyle: .none, action: {
                tap(id)
            })
        case let .footer(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

/// The app language as a Translation target ("zh-hans" style codes become "zh-Hans").
private func targetLanguageIdentifier(_ baseLanguageCode: String) -> String {
    let code = baseLanguageCode.lowercased()
    if code.hasPrefix("zh-hant") || code == "zh-tw" || code == "zh-hk" {
        return "zh-Hant"
    }
    if code.hasPrefix("zh") {
        return "zh-Hans"
    }
    if code.hasPrefix("pt") {
        return "pt-BR"
    }
    return String(code.split(separator: "-").first ?? "en")
}

@available(iOS 18.0, *)
private struct PrepareTranslationView: View {
    let configuration: TranslationSession.Configuration
    let completion: () -> Void

    var body: some View {
        Color.clear
            .frame(width: 1.0, height: 1.0)
            .translationTask(self.configuration) { session in
                try? await session.prepareTranslation()
                let completion = self.completion
                DispatchQueue.main.async {
                    completion()
                }
            }
    }
}

/// The statuses shown, updated from the availability checks.
private final class StatusStore {
    let promise = ValuePromise<[String: LanguageStatus]>([:], ignoreRepeated: true)
    var current: [String: LanguageStatus] = [:]

    func set(_ value: [String: LanguageStatus]) {
        self.current = value
        self.promise.set(value)
    }
}

@available(iOS 18.0, *)
private func languageStatuses(target: String) async -> [String: LanguageStatus] {
    let availability = LanguageAvailability()
    var result: [String: LanguageStatus] = [:]
    for id in offeredLanguages where id != target {
        let status = await availability.status(from: Locale.Language(identifier: id), to: Locale.Language(identifier: target))
        switch status {
        case .installed:
            result[id] = .installed
        case .supported:
            result[id] = .supported
        case .unsupported:
            result[id] = .unsupported
        @unknown default:
            result[id] = .unknown
        }
    }
    return result
}

@available(iOS 18.0, *)
func aLinkgramLiteTranslationLanguagesController(context: AccountContext) -> ViewController {
    let store = StatusStore()
    var controllerView: (() -> UIView?)?
    var hostingController: UIViewController?

    let target = { () -> String in
        return targetLanguageIdentifier(context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode)
    }

    let refresh = { [weak store] in
        let targetId = target()
        Task {
            let result = await languageStatuses(target: targetId)
            DispatchQueue.main.async {
                store?.set(result)
            }
        }
    }

    let tap: (String) -> Void = { id in
        guard store.current[id] != .unsupported, let view = controllerView?() else {
            return
        }
        hostingController?.view.removeFromSuperview()
        let configuration = TranslationSession.Configuration(source: Locale.Language(identifier: id), target: Locale.Language(identifier: target()))
        let host = UIHostingController(rootView: PrepareTranslationView(configuration: configuration, completion: {
            hostingController?.view.removeFromSuperview()
            hostingController = nil
            refresh()
        }))
        host.view.backgroundColor = .clear
        host.view.frame = CGRect(x: 0.0, y: 0.0, width: 1.0, height: 1.0)
        view.addSubview(host.view)
        hostingController = host
    }

    let signal = combineLatest(queue: .mainQueue(), context.sharedContext.presentationData, store.promise.get())
    |> map { presentationData, statuses -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let l = presentationData.strings.baseLanguageCode
        let S = ALinkgramLiteStrings.Settings.self
        let targetId = target()
        let displayLocale = Locale(identifier: l)
        var entries: [LanguagesEntry] = []
        let targetName = displayLocale.localizedString(forIdentifier: targetId) ?? targetId
        entries.append(.header(S.offlineLanguagesHeader(targetName, l)))
        var index: Int32 = 0
        for id in offeredLanguages where id != targetId {
            let name = displayLocale.localizedString(forIdentifier: id) ?? id
            let label: String
            switch statuses[id] ?? .unknown {
            case .installed:
                label = S.languageInstalled(l)
            case .supported:
                label = S.languageDownload(l)
            case .unsupported:
                label = S.languageUnsupported(l)
            case .unknown:
                label = ""
            }
            entries.append(.language(index, id: id, name: name, label: label))
            index += 1
        }
        entries.append(.footer(S.offlineLanguagesFooter(l)))
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(S.translationLanguages(l)), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, animateChanges: false)
        return (controllerState, (listState, tap))
    }

    let controller = ItemListController(context: context, state: signal)
    controllerView = { [weak controller] in
        return controller?.view
    }
    refresh()
    return controller
}
