// [ALinkgram Lite] ALinkgram Lite Pro page (whole file is ALinkgram Lite code): status, the three plans (the lifetime
// one reads "Claim for Free" while it is priced at 0), Restore Purchases, what Pro includes, the subscription terms
// and the EULA / privacy links (App Review guideline 3.1.2).
import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramPresentationData
import AccountContext
import ItemListUI
import PresentationDataUtils
import ALinkgramLiteCore

/// What led to the Pro page; its explanation is shown on top.
public enum ALinkgramLiteProFeature {
    case general
    case favoriteFolders
    case filterKeywords
    case filterAuto
}

private enum ProEntry: ItemListNodeEntry {
    case reason(String)
    case status(title: String, label: String)
    case plansHeader(String)
    case plan(Int32, id: String, title: String, label: String)
    case plansFooter(String)
    case restore(String)
    case includesHeader(String)
    case includes(String)
    case terms(String)
    case privacy(String)
    case termsFooter(String)

    var section: ItemListSectionId {
        switch self {
        case .reason, .status:
            return 0
        case .plansHeader, .plan, .plansFooter:
            return 1
        case .restore:
            return 2
        case .includesHeader, .includes:
            return 3
        case .terms, .privacy, .termsFooter:
            return 4
        }
    }

    var stableId: Int32 {
        switch self {
        case .reason:
            return 0
        case .status:
            return 1
        case .plansHeader:
            return 10
        case let .plan(index, _, _, _):
            return 11 + index
        case .plansFooter:
            return 19
        case .restore:
            return 20
        case .includesHeader:
            return 30
        case .includes:
            return 31
        case .terms:
            return 40
        case .privacy:
            return 41
        case .termsFooter:
            return 42
        }
    }

    static func <(lhs: ProEntry, rhs: ProEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let tap = arguments as! (String) -> Void
        switch self {
        case let .reason(text), let .plansFooter(text), let .includes(text), let .termsFooter(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .status(title, label):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: label, sectionId: self.section, style: .blocks, disclosureStyle: .none, action: nil)
        case let .plansHeader(text), let .includesHeader(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .plan(_, id, title, label):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: label, sectionId: self.section, style: .blocks, action: {
                tap("plan." + id)
            })
        case let .restore(title):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: title, kind: .generic, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                tap("restore")
            })
        case let .terms(title):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: "", sectionId: self.section, style: .blocks, action: {
                tap("terms")
            })
        case let .privacy(title):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: "", sectionId: self.section, style: .blocks, action: {
                tap("privacy")
            })
        }
    }
}

/// The Pro page.
public func aLinkgramLiteProController(context: AccountContext, feature: ALinkgramLiteProFeature = .general) -> ViewController {
    let pro = ALinkgramLitePro.shared
    pro.loadOffers()
    var presentImpl: ((ViewController) -> Void)?
    let busy = ValuePromise<Bool>(false, ignoreRepeated: true)

    let showAlert = { (text: String) in
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        presentImpl?(textAlertController(context: context, title: nil, text: text, actions: [TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {})]))
    }

    let tap: (String) -> Void = { key in
        let l = context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode
        let P = ALinkgramLiteStrings.Pro.self
        if key.hasPrefix("plan.") {
            let id = String(key.dropFirst("plan.".count))
            if id.isEmpty {
                return
            }
            busy.set(true)
            pro.purchase(id, completion: { result in
                busy.set(false)
                switch result {
                case .success:
                    showAlert(P.purchased(l))
                case .pending:
                    showAlert(P.pending(l))
                case .cancelled:
                    break
                case .failed:
                    showAlert(P.failed(l))
                }
            })
        } else if key == "restore" {
            busy.set(true)
            pro.restore(completion: { isPro in
                busy.set(false)
                showAlert(isPro ? P.restored(l) : P.nothingToRestore(l))
            })
        } else if key == "terms" {
            context.sharedContext.applicationBindings.openUrl(ALinkgramLiteLinks.eula)
        } else if key == "privacy" {
            context.sharedContext.applicationBindings.openUrl(ALinkgramLiteLinks.privacy(l))
        }
    }

    let signal = combineLatest(queue: .mainQueue(), context.sharedContext.presentationData, pro.versionSignal, busy.get())
    |> map { presentationData, _, _ -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let l = presentationData.strings.baseLanguageCode
        let P = ALinkgramLiteStrings.Pro.self
        var entries: [ProEntry] = []

        if pro.isPro {
            let label: String
            switch pro.reason {
            case .lifetime:
                label = P.statusLifetime(l)
            default:
                var date: String?
                if let expires = pro.expirationDate {
                    let formatter = DateFormatter()
                    formatter.locale = Locale(identifier: l)
                    formatter.dateStyle = .medium
                    date = formatter.string(from: expires)
                }
                label = P.statusSubscription(date, l)
            }
            entries.append(.status(title: P.title(l), label: label))
        } else {
            switch feature {
            case .favoriteFolders:
                entries.append(.reason(P.reasonFolders(l)))
            case .filterKeywords:
                entries.append(.reason(P.reasonKeywords(l)))
            case .filterAuto:
                entries.append(.reason(P.reasonAuto(l)))
            case .general:
                break
            }
        }

        if pro.reason != .lifetime {
            entries.append(.plansHeader(P.plansHeader(l)))
            var index: Int32 = 0
            var lifetimeFree = false
            var hasTrial = false
            if pro.offers.isEmpty {
                entries.append(.plan(0, id: "", title: P.loading(l), label: ""))
            }
            for offer in pro.offers {
                let title: String
                let label: String
                switch offer.id {
                case ALinkgramLitePro.ProductId.lifetime:
                    title = P.lifetime(l)
                    label = offer.isFree ? P.claimFree(l) : offer.displayPrice
                    lifetimeFree = offer.isFree
                case ALinkgramLitePro.ProductId.yearly:
                    title = P.yearly(l)
                    label = P.perYear(offer.displayPrice, l)
                    hasTrial = offer.hasFreeTrial
                default:
                    title = P.monthly(l)
                    label = P.perMonth(offer.displayPrice, l)
                }
                entries.append(.plan(index, id: offer.id, title: title, label: label))
                index += 1
            }
            var footer: [String] = []
            if lifetimeFree {
                footer.append(P.launchOffer(l))
            }
            if hasTrial {
                footer.append(P.freeTrial(l))
            }
            if !footer.isEmpty {
                entries.append(.plansFooter(footer.joined(separator: "\n")))
            }
        }
        entries.append(.restore(P.restore(l)))
        entries.append(.includesHeader(P.includesHeader(l)))
        entries.append(.includes(P.includes(l)))
        entries.append(.terms(P.terms(l)))
        entries.append(.privacy(P.privacy(l)))
        entries.append(.termsFooter(P.subscriptionTerms(l)))

        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(P.title(l)), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, animateChanges: true)
        return (controllerState, (listState, tap))
    }

    let controller = ItemListController(context: context, state: signal)
    presentImpl = { [weak controller] c in
        controller?.present(c, in: .window(.root))
    }
    return controller
}

/// Opens the Pro page for a feature that needs Pro; returns false (so the caller stops) when Pro is missing.
public func aLinkgramLiteRequirePro(context: AccountContext, feature: ALinkgramLiteProFeature, allowed: Bool, push: (ViewController) -> Void) -> Bool {
    if allowed || ALinkgramLitePro.shared.isPro {
        return true
    }
    push(aLinkgramLiteProController(context: context, feature: feature))
    return false
}
