import XCTest
@testable import OtterlyClean

#if DEBUG
final class DebugTrialTests: XCTestCase {
    func testDebugUnlockToggleGrantsFullAccessAndPersists() {
        let defaults = UserDefaults.standard
        let previous = defaults.object(forKey: "otterlyDebugUnlockAll")
        defer {
            if let previous {
                defaults.set(previous, forKey: "otterlyDebugUnlockAll")
            } else {
                defaults.removeObject(forKey: "otterlyDebugUnlockAll")
            }
        }

        let store = StoreManager()
        store.debugUnlockAll = false
        XCTAssertFalse(store.fullUnlocked)
        XCTAssertFalse(store.skinsUnlocked)

        store.debugUnlockAll = true
        XCTAssertTrue(store.fullUnlocked)
        XCTAssertTrue(store.skinsUnlocked)
        XCTAssertTrue(store.purchasedIDs.isEmpty)
        XCTAssertTrue(defaults.bool(forKey: "otterlyDebugUnlockAll"))

        let reloaded = StoreManager()
        XCTAssertTrue(reloaded.debugUnlockAll)

        store.debugUnlockAll = false
        XCTAssertFalse(store.fullUnlocked)
        XCTAssertFalse(store.skinsUnlocked)
        XCTAssertFalse(defaults.bool(forKey: "otterlyDebugUnlockAll"))
    }

    func testDebugSimulatedPurchaseUnlocksEntitlementsAndPersists() {
        let defaults = UserDefaults.standard
        let previousUnlock = defaults.object(forKey: "otterlyDebugUnlockAll")
        let previousPurchases = defaults.object(forKey: "otterlyDebugPurchasedIDs")
        defer {
            if let previousUnlock {
                defaults.set(previousUnlock, forKey: "otterlyDebugUnlockAll")
            } else {
                defaults.removeObject(forKey: "otterlyDebugUnlockAll")
            }
            if let previousPurchases {
                defaults.set(previousPurchases, forKey: "otterlyDebugPurchasedIDs")
            } else {
                defaults.removeObject(forKey: "otterlyDebugPurchasedIDs")
            }
        }
        defaults.removeObject(forKey: "otterlyDebugUnlockAll")
        defaults.removeObject(forKey: "otterlyDebugPurchasedIDs")

        let store = StoreManager()
        XCTAssertFalse(store.fullUnlocked)
        XCTAssertFalse(store.skinsUnlocked)

        // Skin bundle only grants skins; it never touches StoreKit's purchasedIDs.
        XCTAssertEqual(store.debugSimulatePurchase(productID: StoreProductID.skinBundle), .success)
        XCTAssertTrue(store.skinsUnlocked)
        XCTAssertFalse(store.fullUnlocked)
        XCTAssertTrue(store.purchasedIDs.isEmpty)

        // Tips succeed without granting entitlements; unknown products fail.
        XCTAssertEqual(store.debugSimulatePurchase(productID: StoreProductID.tipSmall), .success)
        XCTAssertFalse(store.fullUnlocked)
        XCTAssertEqual(
            store.debugSimulatePurchase(productID: "com.otterlyclean.unknown"),
            .failed(L10n.t("未知商品。", "Unknown product."))
        )

        // Full version grants everything and survives a fresh StoreManager (persisted).
        XCTAssertEqual(store.debugSimulatePurchase(productID: StoreProductID.fullUnlock), .success)
        XCTAssertTrue(store.fullUnlocked)
        XCTAssertTrue(store.skinsUnlocked)
        let reloaded = StoreManager()
        XCTAssertTrue(reloaded.fullUnlocked)
        XCTAssertTrue(reloaded.skinsUnlocked)

        store.debugResetSimulatedPurchases()
        XCTAssertFalse(store.fullUnlocked)
        XCTAssertFalse(store.skinsUnlocked)
        XCTAssertFalse(StoreManager().fullUnlocked)
        XCTAssertFalse(StoreManager().skinsUnlocked)
    }
}
#endif
