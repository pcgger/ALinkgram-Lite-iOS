import Foundation
import StoreKit
import SwiftSignalKit

/// ALinkgram Lite Pro, the same model as ALinkgram's (`core/pro.dart`): one auto-renewable subscription group
/// (monthly, yearly with a 1-week free trial) plus a lifetime purchase, all verified on the device by StoreKit 2
/// (there is no server).
///
/// Launch offer: the lifetime purchase is priced at 0 in App Store Connect for a limited time, so people claim
/// "Pro forever" with a normal free purchase that Apple keeps on their Apple ID (it comes back with Restore
/// Purchases). Ending the offer is raising that price; claims made before stay. The app only reads the price.
public final class ALinkgramLitePro {
    public static let shared = ALinkgramLitePro()

    public enum ProductId {
        public static let monthly = "com.pcgger.alinkgram.lite.pro.monthly"
        public static let yearly = "com.pcgger.alinkgram.lite.pro.yearly"
        public static let lifetime = "com.pcgger.alinkgram.lite.pro.lifetime"
        public static let all = [monthly, yearly, lifetime]
        public static let subscriptions: Set<String> = [monthly, yearly]
    }

    /// Why the user has Pro. Order = priority.
    public enum Reason: String, Codable {
        case lifetime
        case subscription
    }

    /// Free-tier limits (as ALinkgram's `ProLimits`).
    public enum Limits {
        public static let favoriteFolders = 3
        public static let filterKeywords = 5
    }

    /// A product as the Pro page shows it.
    public struct Offer: Equatable {
        public var id: String
        public var displayName: String
        public var displayPrice: String
        public var isFree: Bool
        /// month / year; nil for the lifetime purchase
        public var period: String?
        public var hasFreeTrial: Bool
    }

    public enum PurchaseResult {
        case success
        case pending
        case cancelled
        case failed(String)
    }

    private static let defaultsKey = "ALinkgramLite.Pro.State.v1"

    private struct Stored: Codable {
        var reason: Reason?
        var expires: Double?
    }

    private var stored: Stored
    public private(set) var offers: [Offer] = []
    private let versionValue = ValuePromise<Int>(0, ignoreRepeated: true)
    private var version = 0
    private var started = false

    private init() {
        if let data = UserDefaults.standard.data(forKey: ALinkgramLitePro.defaultsKey), let stored = try? JSONDecoder().decode(Stored.self, from: data) {
            self.stored = stored
        } else {
            self.stored = Stored(reason: nil, expires: nil)
        }
    }

    /// Changes whenever Pro or the product list changes.
    public var versionSignal: Signal<Int, NoError> {
        return self.versionValue.get()
    }

    private func bump() {
        self.version += 1
        self.versionValue.set(self.version)
    }

    /// The last verified state (a subscription counts until it expires, even before StoreKit answers again).
    public var reason: Reason? {
        switch self.stored.reason {
        case .lifetime:
            return .lifetime
        case .subscription:
            if let expires = self.stored.expires, Date(timeIntervalSince1970: expires) < Date() {
                return nil
            }
            return .subscription
        case nil:
            return nil
        }
    }

    public var isPro: Bool {
        return self.reason != nil
    }

    /// When the subscription renews or ends.
    public var expirationDate: Date? {
        if self.reason == .subscription, let expires = self.stored.expires {
            return Date(timeIntervalSince1970: expires)
        }
        return nil
    }

    public func canAddFavoriteFolder(existing: Int) -> Bool {
        return self.isPro || existing < Limits.favoriteFolders
    }

    public func canAddFilterKeyword(existing: Int) -> Bool {
        return self.isPro || existing < Limits.filterKeywords
    }

    /// The keywords the filter uses: all with Pro, the first five without (the rest are kept).
    public func activeKeywords(_ all: [String]) -> [String] {
        return self.isPro || all.count <= Limits.filterKeywords ? all : Array(all.prefix(Limits.filterKeywords))
    }

    private func setStored(_ value: Stored) {
        let changed = value.reason != self.stored.reason || value.expires != self.stored.expires
        self.stored = value
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: ALinkgramLitePro.defaultsKey)
        }
        if changed {
            self.bump()
        }
    }

    // MARK: StoreKit

    /// Called once at launch: checks the entitlements and keeps listening for new transactions (renewals,
    /// purchases on other devices, refunds).
    public func start() {
        if self.started {
            return
        }
        self.started = true
        Task {
            await self.refresh()
            for await update in Transaction.updates {
                if case let .verified(transaction) = update {
                    await transaction.finish()
                }
                await self.refresh()
            }
        }
    }

    /// Recomputes Pro from StoreKit's current entitlements.
    public func refresh() async {
        var reason: Reason?
        var expires: Date?
        for await result in Transaction.currentEntitlements {
            guard case let .verified(transaction) = result, transaction.revocationDate == nil else {
                continue
            }
            if transaction.productID == ProductId.lifetime {
                reason = .lifetime
            } else if ProductId.subscriptions.contains(transaction.productID), reason != .lifetime {
                if let date = transaction.expirationDate, date < Date() {
                    continue
                }
                reason = .subscription
                if let date = transaction.expirationDate {
                    expires = max(expires ?? date, date)
                }
            }
        }
        let value = Stored(reason: reason, expires: reason == .subscription ? expires?.timeIntervalSince1970 : nil)
        await MainActor.run {
            self.setStored(value)
        }
    }

    private var storeProducts: [String: Product] = [:]

    /// Loads the three products (prices in the user's storefront).
    public func loadOffers() {
        Task {
            guard let products = try? await Product.products(for: ProductId.all) else {
                return
            }
            var offers: [Offer] = []
            var byId: [String: Product] = [:]
            for id in ProductId.all {
                guard let product = products.first(where: { $0.id == id }) else {
                    continue
                }
                byId[id] = product
                var period: String?
                var hasFreeTrial = false
                if let subscription = product.subscription {
                    switch subscription.subscriptionPeriod.unit {
                    case .year:
                        period = "year"
                    case .month:
                        period = "month"
                    case .week:
                        period = "week"
                    case .day:
                        period = "day"
                    @unknown default:
                        period = nil
                    }
                    if let offer = subscription.introductoryOffer, offer.paymentMode == .freeTrial {
                        hasFreeTrial = await subscription.isEligibleForIntroOffer
                    }
                }
                offers.append(Offer(id: id, displayName: product.displayName, displayPrice: product.displayPrice, isFree: product.price == 0, period: period, hasFreeTrial: hasFreeTrial))
            }
            let result = offers
            let loadedProducts = byId
            await MainActor.run {
                self.storeProducts = loadedProducts
                if result != self.offers {
                    self.offers = result
                    self.bump()
                }
            }
        }
    }

    public func purchase(_ id: String, completion: @escaping (PurchaseResult) -> Void) {
        guard let product = self.storeProducts[id] else {
            completion(.failed("product not loaded"))
            return
        }
        Task {
            let result: PurchaseResult
            do {
                switch try await product.purchase() {
                case let .success(verification):
                    if case let .verified(transaction) = verification {
                        await transaction.finish()
                        await self.refresh()
                        result = .success
                    } else {
                        result = .failed("unverified")
                    }
                case .pending:
                    result = .pending
                case .userCancelled:
                    result = .cancelled
                @unknown default:
                    result = .cancelled
                }
            } catch {
                result = .failed(error.localizedDescription)
            }
            await MainActor.run {
                completion(result)
            }
        }
    }

    /// Restore Purchases: asks the App Store to sync (may ask for the Apple ID), then recomputes.
    public func restore(completion: @escaping (Bool) -> Void) {
        Task {
            try? await AppStore.sync()
            await self.refresh()
            let isPro = self.isPro
            await MainActor.run {
                completion(isPro)
            }
        }
    }
}
