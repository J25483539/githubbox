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
}
#endif
