import Foundation
import Combine
import StoreKit

enum StoreProductID {
    static let fullUnlock = "com.otterlyclean.full.unlock"
    static let skinBundle = "com.otterlyclean.skins.bundle"
    static let tipSmall = "com.otterlyclean.tip.small"
    static let tipMedium = "com.otterlyclean.tip.medium"
    static let tipLarge = "com.otterlyclean.tip.large"

    static let all: [String] = [fullUnlock, skinBundle, tipSmall, tipMedium, tipLarge]
}

enum PurchaseOutcome: Equatable {
    case success
    case cancelled
    case pending
    case failed(String)
}

/// Pure entitlement rules shared by StoreManager and unit tests.
enum StoreRules {
    /// Only non-consumable products grant lasting ownership; tips never unlock content.
    static let entitlementIDs: Set<String> = [StoreProductID.fullUnlock, StoreProductID.skinBundle]

    static func isEntitlement(_ productID: String) -> Bool {
        entitlementIDs.contains(productID)
    }

    static func fullUnlocked(purchasedIDs: Set<String>) -> Bool {
        purchasedIDs.contains(StoreProductID.fullUnlock)
    }

    static func skinsUnlocked(purchasedIDs: Set<String>) -> Bool {
        purchasedIDs.contains(StoreProductID.skinBundle) || fullUnlocked(purchasedIDs: purchasedIDs)
    }

    // Mainland China storefront hides IAP (game license requirement).
    static func iapAvailable(storefrontCountry: String) -> Bool {
        storefrontCountry != "CHN"
    }
}

final class StoreManager: ObservableObject {
    @Published private(set) var products: [Product] = []
    @Published private(set) var purchasedIDs: Set<String> = []
    @Published private(set) var storefrontCountry: String = ""
    @Published var banner: String?
    @Published private(set) var isLoading = false

    #if DEBUG
    /// Sideload/QA builds only: unlock the Full Version locally without StoreKit.
    @Published var debugUnlockAll: Bool = UserDefaults.standard.bool(forKey: "otterlyDebugUnlockAll") {
        didSet { UserDefaults.standard.set(debugUnlockAll, forKey: "otterlyDebugUnlockAll") }
    }

    /// Sideload/QA builds only: locally simulated StoreKit purchases, persisted across launches.
    @Published private(set) var debugPurchasedIDs: Set<String> = Set(
        UserDefaults.standard.stringArray(forKey: "otterlyDebugPurchasedIDs") ?? []
    )
    #endif

    private var updatesTask: Task<Void, Never>?

    var fullUnlocked: Bool {
        #if DEBUG
        if debugUnlockAll || StoreRules.fullUnlocked(purchasedIDs: debugPurchasedIDs) { return true }
        #endif
        return StoreRules.fullUnlocked(purchasedIDs: purchasedIDs)
    }

    var skinsUnlocked: Bool {
        #if DEBUG
        if debugUnlockAll || StoreRules.skinsUnlocked(purchasedIDs: debugPurchasedIDs) { return true }
        #endif
        return StoreRules.skinsUnlocked(purchasedIDs: purchasedIDs)
    }

    // Reads the real storefront, never hardcoded prices.
    var iapAvailable: Bool {
        StoreRules.iapAvailable(storefrontCountry: storefrontCountry)
    }

    func product(id: String) -> Product? {
        products.first { $0.id == id }
    }

    deinit {
        updatesTask?.cancel()
    }

    @MainActor
    func load() async {
        if let storefront = await Storefront.current {
            storefrontCountry = storefront.countryCode
        }
        startUpdatesListener()
        await refreshEntitlements()
        isLoading = true
        do {
            let loaded = try await Product.products(for: StoreProductID.all)
            products = loaded.sorted { $0.price < $1.price }
        } catch {
            products = []
        }
        isLoading = false
    }

    @MainActor
    private func startUpdatesListener() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                guard let self else { break }
                if case .verified(let transaction) = update {
                    await transaction.finish()
                }
                await self.refreshEntitlements()
            }
        }
    }

    @MainActor
    func refreshEntitlements() async {
        var active: Set<String> = []
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.revocationDate == nil,
               StoreRules.isEntitlement(transaction.productID) {
                active.insert(transaction.productID)
            }
        }
        purchasedIDs = active
    }

    @MainActor
    func purchase(_ product: Product) async -> PurchaseOutcome {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    await refreshEntitlements()
                    return .success
                case .unverified:
                    return .failed(L10n.t("购买校验未通过，请稍后重试。", "Purchase could not be verified."))
                }
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .failed(L10n.t("未知的购买状态。", "Unknown purchase state."))
            }
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    @MainActor
    func restore() async {
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if purchasedIDs.isEmpty {
                banner = L10n.t("没有找到可恢复的购买记录。", "No previous purchases were found.")
            } else {
                banner = L10n.t("已恢复购买，感谢你的支持！", "Purchases restored. Thank you!")
            }
        } catch {
            banner = L10n.t("恢复购买失败：\(error.localizedDescription)", "Restore failed: \(error.localizedDescription)")
        }
    }

    #if DEBUG
    /// Pretends StoreKit approved the purchase so the shop flow and entitlements can be tried in sideload builds.
    func debugSimulatePurchase(productID: String) -> PurchaseOutcome {
        guard StoreProductID.all.contains(productID) else {
            return .failed(L10n.t("未知商品。", "Unknown product."))
        }
        if StoreRules.isEntitlement(productID) {
            debugPurchasedIDs.insert(productID)
            UserDefaults.standard.set(Array(debugPurchasedIDs), forKey: "otterlyDebugPurchasedIDs")
        }
        return .success
    }

    func debugResetSimulatedPurchases() {
        debugPurchasedIDs.removeAll()
        UserDefaults.standard.removeObject(forKey: "otterlyDebugPurchasedIDs")
        debugUnlockAll = false
    }
    #endif
}
