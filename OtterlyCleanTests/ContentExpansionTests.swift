import XCTest
@testable import OtterlyClean

final class ContentExpansionTests: XCTestCase {
    // MARK: - Helpers

    private func withCleanDefaults(_ body: (UserDefaults) -> Void) {
        let suiteName = "otterly.tests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Could not create test defaults")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }
        body(defaults)
    }

    private func makeEndlessLevel(
        binCapacity: Int = 99,
        shipInterval: TimeInterval = 999,
        trashCount: Int = 9,
        zones: Int = 3
    ) -> LevelDef {
        LevelDef(
            id: "TEST-ENDLESS",
            areaIndex: 0,
            indexInArea: 0,
            mode: .endless,
            duration: 30,
            trashCount: trashCount,
            creatureCount: 2,
            zones: zones,
            shipInterval: shipInterval,
            binCapacity: binCapacity,
            kinds: TrashKind.allCases,
            isChallenge: false
        )
    }

    private func makeEndlessEngine(level: LevelDef) -> GameEngine {
        let content = LevelFactory.makeContent(for: level)
        return GameEngine(level: level, items: content.items, creatures: content.creatures)
    }

    private func isCorrect(_ event: GameEvent) -> Bool {
        if case .correct = event { return true }
        return false
    }

    // MARK: - Endless catalog

    func testEndlessCatalogEntryStaysOutOfCampaign() {
        let endless = LevelCatalog.endless
        XCTAssertEqual(endless.id, "L-ENDLESS")
        XCTAssertEqual(endless.mode, .endless)
        XCTAssertTrue(endless.isEndless)
        XCTAssertFalse(endless.isFree, "Endless mode belongs to the Full Version, not the free chapter")
        XCTAssertEqual(endless.displayIndex, "∞")
        XCTAssertEqual(endless.areaIndex, 0)
        XCTAssertEqual(endless.indexInArea, 0)
        XCTAssertEqual(endless.duration, 30)
        XCTAssertEqual(endless.zones, 3)
        XCTAssertFalse(endless.isChallenge)
        XCTAssertEqual(endless.mode.shortNameZH, "无尽潮汐")
        XCTAssertEqual(endless.mode.symbol, "infinity")

        XCTAssertEqual(LevelCatalog.all.count, 36)
        XCTAssertFalse(LevelCatalog.all.contains(endless))
        XCTAssertEqual(LevelCatalog.level(id: LevelCatalog.endlessID), endless)
        XCTAssertNil(LevelCatalog.next(after: endless), "Campaign chaining must not lead into or out of endless mode")
        XCTAssertNil(LevelCatalog.next(after: LevelCatalog.all[35]))
        XCTAssertEqual(LevelCatalog.levels(area: 0).count, 9)

        let first = LevelFactory.makeContent(for: endless)
        let second = LevelFactory.makeContent(for: endless)
        XCTAssertEqual(first.items.count, 9)
        XCTAssertEqual(first.creatures.count, 2)
        XCTAssertEqual(first.items.map { $0.kind }, second.items.map { $0.kind })
        XCTAssertEqual(first.items.map { $0.zone }, second.items.map { $0.zone })
        XCTAssertEqual(first.creatures.map { $0.kind }, second.creatures.map { $0.kind })
        var perZone: [Int: Int] = [:]
        for item in first.items {
            XCTAssertTrue(item.zone >= 0 && item.zone < endless.zones)
            perZone[item.zone, default: 0] += 1
        }
        XCTAssertEqual(perZone.values.max(), 3)
        XCTAssertTrue(first.creatures.allSatisfy { $0.zone >= 0 && $0.zone < endless.zones })
    }

    // MARK: - Endless engine

    func testEndlessTimeBankGainsOnCorrectDrop() {
        let level = makeEndlessLevel()
        var engine = makeEndlessEngine(level: level)
        XCTAssertTrue(engine.isEndless)
        XCTAssertEqual(engine.phase, .playing)
        XCTAssertEqual(engine.timeLeft, 30, accuracy: 0.0001)

        let initial = engine.snapshot()
        XCTAssertEqual(initial.totalItems, 9)
        XCTAssertEqual(initial.sortedCount, 0)
        XCTAssertEqual(initial.tideFill, 0.5, accuracy: 0.0001)

        guard let item = engine.items.first(where: { $0.zone == 0 }) else {
            XCTFail("Expected an item in zone 0")
            return
        }
        let events = engine.drop(itemID: item.id, into: item.bin)
        XCTAssertTrue(events.contains(where: isCorrect))
        XCTAssertFalse(events.contains(.lost))
        XCTAssertEqual(engine.timeLeft, 32.5, accuracy: 0.0001)
        XCTAssertEqual(engine.waves, 0, "Zone 0 still holds items, so no wave spawns yet")
        XCTAssertEqual(engine.totalItems, 9)
        XCTAssertEqual(engine.items.count, 8)
        XCTAssertEqual(engine.phase, .playing)
        XCTAssertNil(engine.result)

        let after = engine.snapshot()
        XCTAssertEqual(after.sortedCount, 1)
        XCTAssertEqual(after.tideFill, 32.5 / 60.0, accuracy: 0.0001)
    }

    func testEndlessZoneClearSpawnsWaveAndKeepsPlaying() {
        let level = makeEndlessLevel()
        var engine = makeEndlessEngine(level: level)
        let zoneZero = engine.items.filter { $0.zone == 0 }
        XCTAssertEqual(zoneZero.count, 3)

        var clearedEvents = 0
        for item in zoneZero {
            let events = engine.drop(itemID: item.id, into: item.bin)
            XCTAssertTrue(events.contains(where: isCorrect))
            clearedEvents += events.filter { $0 == .zoneCleared(zone: 0, bonus: GameEngine.zoneBonusScore) }.count
        }
        XCTAssertEqual(clearedEvents, 1)
        XCTAssertEqual(engine.waves, 1)
        XCTAssertEqual(engine.items.filter { $0.zone == 0 }.count, 3)
        XCTAssertEqual(engine.items.count, 9)
        XCTAssertEqual(engine.totalItems, 12)
        XCTAssertEqual(engine.creatures.count, 2, "Odd waves do not bring a new creature")
        XCTAssertEqual(engine.phase, .playing)
        XCTAssertNil(engine.result)
        // 3 correct drops (+2.5s each) and one zone clear (+5s) on top of the 30s starting bank
        XCTAssertEqual(engine.timeLeft, 42.5, accuracy: 0.0001)

        let snap = engine.snapshot()
        XCTAssertEqual(snap.sortedCount, 3)
        XCTAssertEqual(snap.itemsLeft, 9)
        XCTAssertEqual(snap.totalItems, 12)
        XCTAssertEqual(snap.zoneRemaining, [3, 3, 3])
    }

    func testEndlessWavesRampAndCreaturesCap() {
        let level = makeEndlessLevel()
        var engine = makeEndlessEngine(level: level)
        XCTAssertEqual(engine.creatures.count, 2)

        var spawnedPerWave: [Int] = []
        for _ in 0..<10 {
            let before = engine.items.count
            let wavesBefore = engine.waves
            let zoneItems = engine.items.filter { $0.zone == 0 }
            XCTAssertFalse(zoneItems.isEmpty)
            for item in zoneItems {
                let events = engine.drop(itemID: item.id, into: item.bin)
                XCTAssertTrue(events.contains(where: isCorrect))
            }
            XCTAssertEqual(engine.waves, wavesBefore + 1)
            spawnedPerWave.append(engine.items.count - before + zoneItems.count)
            XCTAssertEqual(engine.phase, .playing, "Endless mode never ends in a win")
            XCTAssertNil(engine.result)
            XCTAssertLessThanOrEqual(engine.creatures.count, GameEngine.endlessMaxCreatures)
        }

        XCTAssertEqual(spawnedPerWave, [3, 4, 4, 5, 5, 6, 6, 6, 6, 6])
        XCTAssertEqual(engine.creatures.count, 3, "Creatures stop spawning at the cap")
        XCTAssertEqual(engine.creatures.last?.zone, 0)
        if let kind = engine.creatures.last?.kind {
            XCTAssertTrue(CreatureKind.draggablePool.contains(kind))
        } else {
            XCTFail("Expected a spawned creature")
        }
        XCTAssertEqual(engine.timeLeft, GameEngine.endlessMaxTime, accuracy: 0.0001)
        XCTAssertEqual(engine.phase, .playing)
        XCTAssertNil(engine.result)
    }

    func testEndlessTideTimeIsCappedAtSixtySeconds() {
        let level = makeEndlessLevel(trashCount: 33)
        var engine = makeEndlessEngine(level: level)
        let zoneZero = engine.items.filter { $0.zone == 0 }
        XCTAssertEqual(zoneZero.count, 11)
        for item in zoneZero {
            let events = engine.drop(itemID: item.id, into: item.bin)
            XCTAssertTrue(events.contains(where: isCorrect))
        }
        // 30 + 11 * 2.5 + 5 = 62.5, clamped to the 60s bank limit
        XCTAssertEqual(engine.timeLeft, 60, accuracy: 0.0001)
        XCTAssertEqual(engine.waves, 1)
        XCTAssertEqual(engine.items.filter { $0.zone == 0 }.count, 3)
        XCTAssertEqual(engine.phase, .playing)
    }

    func testEndlessShipArrivalRefillsTime() {
        let level = makeEndlessLevel(binCapacity: 2, shipInterval: 10)
        let items = [
            TrashItem(id: UUID(), kind: .bottle, zone: 0),
            TrashItem(id: UUID(), kind: .bottle, zone: 0),
            TrashItem(id: UUID(), kind: .bottle, zone: 0),
            TrashItem(id: UUID(), kind: .can, zone: 1),
            TrashItem(id: UUID(), kind: .can, zone: 1),
            TrashItem(id: UUID(), kind: .can, zone: 1),
            TrashItem(id: UUID(), kind: .net, zone: 2)
        ]
        var engine = GameEngine(level: level, items: items, creatures: [])
        for item in [items[0], items[1]] {
            XCTAssertTrue(engine.drop(itemID: item.id, into: .plastic).contains(where: isCorrect))
        }
        for item in [items[3], items[4]] {
            XCTAssertTrue(engine.drop(itemID: item.id, into: .metal).contains(where: isCorrect))
        }
        XCTAssertEqual(engine.waves, 0, "Zones 0 and 1 each still hold an item")
        XCTAssertEqual(engine.timeLeft, 40, accuracy: 0.0001)

        let events = engine.tick(dt: 10)
        XCTAssertTrue(events.contains(.shipArrived(itemsShipped: 4, bonus: 50, fullBins: 2)))
        XCTAssertEqual(engine.shippedTotal, 4)
        XCTAssertEqual(engine.bins[.plastic]?.isEmpty, true)
        XCTAssertEqual(engine.bins[.metal]?.isEmpty, true)
        XCTAssertEqual(engine.score, 100)
        // 40s bank - 10s tick + 4 items * 0.5s + 2 full bins * 1s
        XCTAssertEqual(engine.timeLeft, 34, accuracy: 0.0001)
        XCTAssertEqual(engine.phase, .playing)
    }

    func testEndlessWrongBinDrainsBankAndEndsRun() {
        let level = makeEndlessLevel()
        var engine = makeEndlessEngine(level: level)
        let item = engine.items[0]
        let wrongBin: BinKind = item.bin == .plastic ? .metal : .plastic
        let events = engine.drop(itemID: item.id, into: wrongBin)
        XCTAssertEqual(events, [.wrongBin(itemID: item.id, expected: item.bin), .comboReset])
        XCTAssertEqual(engine.timeLeft, 27, accuracy: 0.0001)
        XCTAssertEqual(engine.eco, 92)
        XCTAssertEqual(engine.phase, .playing)

        let lostEvents = engine.tick(dt: 27)
        XCTAssertTrue(lostEvents.contains(.lost))
        XCTAssertEqual(engine.phase, .lost)
        XCTAssertEqual(engine.timeLeft, 0, accuracy: 0.0001)
        XCTAssertNil(engine.result)
        XCTAssertEqual(engine.drop(itemID: item.id, into: item.bin), [], "No actions are accepted once the tide runs out")
        let snap = engine.snapshot()
        XCTAssertEqual(snap.phase, .lost)
        XCTAssertEqual(snap.sortedCount, 0)
        XCTAssertEqual(snap.tideFill, 0, accuracy: 0.0001)
    }

    // MARK: - Skins & save data

    func testSkinCatalogShape() {
        XCTAssertEqual(SkinCatalog.classicID, "classic")
        XCTAssertEqual(SkinCatalog.all.count, 4)
        XCTAssertEqual(Set(SkinCatalog.all.map { $0.id }).count, 4)
        XCTAssertEqual(SkinCatalog.all.first, SkinCatalog.classic)
        XCTAssertTrue(SkinCatalog.classic.isFree)
        XCTAssertEqual(SkinCatalog.all.filter { $0.isFree }.map { $0.id }, ["classic"])
        XCTAssertEqual(SkinCatalog.premium.map { $0.id }, ["scarf", "shell", "snow"])
        XCTAssertTrue(SkinCatalog.premium.allSatisfy { !$0.isFree })

        XCTAssertEqual(SkinCatalog.premium.map { $0.accessory }, [.scarf, .shellPendant, .none])
        XCTAssertEqual(SkinCatalog.scarf.palette, OtterPalette.classic)
        XCTAssertEqual(SkinCatalog.shellPendant.palette, OtterPalette.classic)
        XCTAssertEqual(SkinCatalog.snowCoat.palette, .snow)
        XCTAssertNotEqual(OtterPalette.snow, OtterPalette.classic)
        XCTAssertEqual(OtterPalette.classic.furMid, 0xB88046)

        XCTAssertEqual(SkinCatalog.skin(id: "scarf"), SkinCatalog.scarf)
        XCTAssertEqual(SkinCatalog.skin(id: "shell"), SkinCatalog.shellPendant)
        XCTAssertEqual(SkinCatalog.skin(id: "snow"), SkinCatalog.snowCoat)
        XCTAssertEqual(SkinCatalog.skin(id: "unknown"), SkinCatalog.classic)
        XCTAssertEqual(OtterSkin.classic, SkinCatalog.classic)

        for skin in SkinCatalog.all {
            XCTAssertFalse(skin.nameZH.isEmpty)
            XCTAssertFalse(skin.nameEN.isEmpty)
            XCTAssertFalse(skin.taglineZH.isEmpty)
            XCTAssertFalse(skin.taglineEN.isEmpty)
            XCTAssertFalse(skin.name.isEmpty)
            XCTAssertFalse(skin.tagline.isEmpty)
        }
    }

    func testSaveStoreEquipsSkinsOnlyWithEntitlement() {
        withCleanDefaults { defaults in
            let store = SaveStore(defaults: defaults)
            XCTAssertEqual(store.data.selectedSkin, "classic")
            XCTAssertEqual(store.equippedSkin(skinsUnlocked: false), .classic)
            XCTAssertEqual(store.equippedSkin(skinsUnlocked: true), .classic)

            XCTAssertFalse(store.equip(skinID: "scarf", skinsUnlocked: false), "Premium skins stay locked without the entitlement")
            XCTAssertEqual(store.data.selectedSkin, "classic")
            XCTAssertEqual(store.equippedSkin(skinsUnlocked: false), .classic)

            XCTAssertTrue(store.equip(skinID: "scarf", skinsUnlocked: true))
            XCTAssertEqual(store.data.selectedSkin, "scarf")
            XCTAssertEqual(store.equippedSkin(skinsUnlocked: true), SkinCatalog.scarf)
            XCTAssertEqual(store.equippedSkin(skinsUnlocked: false), .classic, "Losing the entitlement falls back to the classic look")

            let reloaded = SaveStore(defaults: defaults)
            XCTAssertEqual(reloaded.data.selectedSkin, "scarf")
            XCTAssertEqual(reloaded.equippedSkin(skinsUnlocked: true), SkinCatalog.scarf)
            XCTAssertEqual(reloaded.equippedSkin(skinsUnlocked: false), .classic)

            XCTAssertTrue(reloaded.equip(skinID: "snow", skinsUnlocked: true))
            XCTAssertEqual(reloaded.equippedSkin(skinsUnlocked: true), SkinCatalog.snowCoat)

            XCTAssertTrue(reloaded.equip(skinID: "classic", skinsUnlocked: false), "The free look is always equippable")
            XCTAssertEqual(reloaded.data.selectedSkin, "classic")
            XCTAssertEqual(reloaded.equippedSkin(skinsUnlocked: false), SkinCatalog.classic)

            // Unknown ids fall back to classic rather than failing.
            XCTAssertTrue(reloaded.equip(skinID: "no-such-skin", skinsUnlocked: false))
            XCTAssertEqual(reloaded.data.selectedSkin, "classic")

            // A save holding a premium selection stays classic on disk until the purchase is active.
            XCTAssertTrue(reloaded.equip(skinID: "shell", skinsUnlocked: true))
            let restored = SaveStore(defaults: defaults)
            XCTAssertEqual(restored.data.selectedSkin, "shell")
            XCTAssertEqual(restored.equippedSkin(skinsUnlocked: false), .classic)
            XCTAssertEqual(restored.equippedSkin(skinsUnlocked: true), SkinCatalog.shellPendant)
        }
    }

    func testSaveStoreEndlessBestScore() {
        withCleanDefaults { defaults in
            let store = SaveStore(defaults: defaults)
            XCTAssertEqual(store.data.endlessBestScore, 0)
            XCTAssertFalse(store.recordEndless(score: 0), "Zero never counts as a record")
            XCTAssertTrue(store.recordEndless(score: 120))
            XCTAssertEqual(store.data.endlessBestScore, 120)
            XCTAssertFalse(store.recordEndless(score: 120), "Ties do not overwrite the record")
            XCTAssertFalse(store.recordEndless(score: 80))
            XCTAssertEqual(store.data.endlessBestScore, 120)
            XCTAssertTrue(store.recordEndless(score: 300))
            XCTAssertEqual(store.data.endlessBestScore, 300)

            let reloaded = SaveStore(defaults: defaults)
            XCTAssertEqual(reloaded.data.endlessBestScore, 300)
            XCTAssertEqual(reloaded.totalStars, 0, "Endless runs never award campaign stars")
            XCTAssertEqual(reloaded.data.coins, 0)
        }
    }

    func testSaveDataMigratesLegacyPayloadAndResets() {
        withCleanDefaults { defaults in
            let legacy = """
            {"bestStars":{"L-1-1":2},"coins":10,"rescuedCreatures":["shell"],"ownedSkins":[],"muted":true,"hintsSeen":[]}
            """
            defaults.set(Data(legacy.utf8), forKey: SaveStore.storageKey)

            let store = SaveStore(defaults: defaults)
            XCTAssertEqual(store.stars(for: "L-1-1"), 2)
            XCTAssertEqual(store.data.coins, 10)
            XCTAssertEqual(store.data.rescuedCreatures, ["shell"])
            XCTAssertTrue(store.data.muted)
            XCTAssertTrue(store.data.hintsSeen.isEmpty)
            XCTAssertEqual(store.data.selectedSkin, SkinCatalog.classicID)
            XCTAssertEqual(store.data.endlessBestScore, 0)
            XCTAssertEqual(store.equippedSkin(skinsUnlocked: false), .classic)

            XCTAssertTrue(store.equip(skinID: "shell", skinsUnlocked: true))
            XCTAssertTrue(store.recordEndless(score: 240))

            store.resetProgress()
            XCTAssertEqual(store.totalStars, 0)
            XCTAssertEqual(store.data.coins, 0)
            XCTAssertTrue(store.data.rescuedCreatures.isEmpty)
            XCTAssertEqual(store.data.selectedSkin, SkinCatalog.classicID)
            XCTAssertEqual(store.data.endlessBestScore, 0)
            XCTAssertTrue(store.data.muted, "Reset keeps the player's sound preference")

            let reloaded = SaveStore(defaults: defaults)
            XCTAssertEqual(reloaded.totalStars, 0)
            XCTAssertEqual(reloaded.data.selectedSkin, SkinCatalog.classicID)
            XCTAssertEqual(reloaded.data.endlessBestScore, 0)
            XCTAssertTrue(reloaded.data.muted)
        }
    }

    // MARK: - Store rules

    func testStoreRulesEntitlementsAndStorefront() {
        XCTAssertEqual(StoreRules.entitlementIDs, [StoreProductID.fullUnlock, StoreProductID.skinBundle])
        XCTAssertTrue(StoreRules.isEntitlement(StoreProductID.fullUnlock))
        XCTAssertTrue(StoreRules.isEntitlement(StoreProductID.skinBundle))
        XCTAssertFalse(StoreRules.isEntitlement(StoreProductID.tipSmall))
        XCTAssertFalse(StoreRules.isEntitlement(StoreProductID.tipMedium))
        XCTAssertFalse(StoreRules.isEntitlement(StoreProductID.tipLarge))

        XCTAssertFalse(StoreRules.fullUnlocked(purchasedIDs: []))
        XCTAssertFalse(StoreRules.skinsUnlocked(purchasedIDs: []))
        XCTAssertFalse(StoreRules.fullUnlocked(purchasedIDs: [StoreProductID.skinBundle]))
        XCTAssertTrue(StoreRules.skinsUnlocked(purchasedIDs: [StoreProductID.skinBundle]))
        XCTAssertTrue(StoreRules.fullUnlocked(purchasedIDs: [StoreProductID.fullUnlock]))
        XCTAssertTrue(StoreRules.skinsUnlocked(purchasedIDs: [StoreProductID.fullUnlock]), "Full Version includes every skin")
        XCTAssertTrue(StoreRules.fullUnlocked(purchasedIDs: [StoreProductID.fullUnlock, StoreProductID.skinBundle]))
        let tips: Set<String> = [StoreProductID.tipSmall, StoreProductID.tipMedium, StoreProductID.tipLarge]
        XCTAssertFalse(StoreRules.fullUnlocked(purchasedIDs: tips))
        XCTAssertFalse(StoreRules.skinsUnlocked(purchasedIDs: tips))

        // Only non-consumables survive as entitlements; tips are filtered out.
        let entitlements = Set(StoreProductID.all.filter { StoreRules.isEntitlement($0) })
        XCTAssertEqual(entitlements, [StoreProductID.fullUnlock, StoreProductID.skinBundle])

        XCTAssertFalse(StoreRules.iapAvailable(storefrontCountry: "CHN"))
        XCTAssertTrue(StoreRules.iapAvailable(storefrontCountry: "USA"))
        XCTAssertTrue(StoreRules.iapAvailable(storefrontCountry: "JPN"))
        XCTAssertTrue(StoreRules.iapAvailable(storefrontCountry: "HKG"))
    }
}
