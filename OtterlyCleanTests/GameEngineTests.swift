import XCTest
@testable import OtterlyClean

final class GameEngineTests: XCTestCase {
    private func makeLevel(
        mode: LevelMode = .timed,
        duration: TimeInterval = 60,
        trashCount: Int = 3,
        zones: Int = 1,
        shipInterval: TimeInterval = 999,
        binCapacity: Int = 99,
        kinds: [TrashKind] = [.bottle]
    ) -> LevelDef {
        LevelDef(
            id: "TEST-LEVEL",
            areaIndex: 0,
            indexInArea: 1,
            mode: mode,
            duration: duration,
            trashCount: trashCount,
            creatureCount: 0,
            zones: zones,
            shipInterval: shipInterval,
            binCapacity: binCapacity,
            kinds: kinds,
            isChallenge: false
        )
    }

    private func makeItems(_ kinds: [TrashKind], zones: [Int]? = nil) -> [TrashItem] {
        kinds.enumerated().map { index, kind in
            let zone = (zones != nil && index < zones!.count) ? zones![index] : 0
            return TrashItem(id: UUID(), kind: kind, zone: zone)
        }
    }

    private func makeEngine(
        level: LevelDef,
        items: [TrashItem]? = nil,
        creatures: [CreatureSpot] = []
    ) -> GameEngine {
        let resolved = items ?? makeItems(Array(repeating: TrashKind.bottle, count: level.trashCount))
        return GameEngine(level: level, items: resolved, creatures: creatures)
    }

    // MARK: - Scoring & combo

    func testCorrectDropsRaiseComboAndMultiplier() {
        let level = makeLevel(trashCount: 5, zones: 1)
        var engine = makeEngine(level: level)
        let ids = engine.items.map { $0.id }
        var gains: [Int] = []
        for (index, id) in ids.enumerated() {
            let events = engine.drop(itemID: id, into: .plastic)
            guard case .correct(_, _, let gain, let combo, let multiplier)? = events.first else {
                XCTFail("Expected a correct event")
                return
            }
            gains.append(gain)
            XCTAssertEqual(combo, index + 1)
            XCTAssertEqual(multiplier, index + 1 >= 4 ? 2 : 1)
        }
        XCTAssertEqual(gains, [10, 10, 10, 20, 20])
        XCTAssertEqual(engine.score, 100)
        XCTAssertEqual(engine.combo, 5)
        XCTAssertEqual(engine.maxCombo, 5)
        XCTAssertEqual(engine.multiplier, 2)
        XCTAssertEqual(engine.phase, .won)
    }

    func testWrongBinPenalizesTimeEcoAndCombo() {
        let level = makeLevel(trashCount: 1, zones: 1)
        var engine = makeEngine(level: level)
        let id = engine.items[0].id
        let events = engine.drop(itemID: id, into: .metal)
        XCTAssertEqual(events, [.wrongBin(itemID: id, expected: .plastic), .comboReset])
        XCTAssertEqual(engine.items.count, 1)
        XCTAssertEqual(engine.score, 0)
        XCTAssertEqual(engine.eco, 92)
        XCTAssertEqual(engine.timeLeft, 57, accuracy: 0.0001)
        XCTAssertEqual(engine.phase, .playing)
    }

    func testWrongBinCanRunOutOfTime() {
        let level = makeLevel(duration: 2.5, trashCount: 1)
        var engine = makeEngine(level: level)
        let events = engine.drop(itemID: engine.items[0].id, into: .net)
        XCTAssertTrue(events.contains(.lost))
        XCTAssertEqual(engine.phase, .lost)
        XCTAssertEqual(engine.timeLeft, 0, accuracy: 0.0001)
        XCTAssertNil(engine.result)
    }

    func testBinFullRejectsWithoutPenalty() {
        let level = makeLevel(trashCount: 3, zones: 1, binCapacity: 1)
        var engine = makeEngine(level: level)
        let ids = engine.items.map { $0.id }
        let first = engine.drop(itemID: ids[0], into: .plastic)
        XCTAssertEqual(first.count, 1)
        let second = engine.drop(itemID: ids[1], into: .plastic)
        XCTAssertEqual(second, [.binFull(bin: .plastic)])
        XCTAssertEqual(engine.items.count, 2)
        XCTAssertEqual(engine.score, 10)
        XCTAssertEqual(engine.eco, 100)
        XCTAssertEqual(engine.timeLeft, level.duration, accuracy: 0.0001)
    }

    // MARK: - Zones & recycling ship

    func testZoneClearedBonusAndPurificationWindow() {
        let level = makeLevel(trashCount: 3, zones: 2)
        let items = makeItems([.bottle, .bottle, .bottle], zones: [0, 0, 1])
        var engine = makeEngine(level: level, items: items)
        let first = engine.drop(itemID: items[0].id, into: .plastic)
        XCTAssertFalse(first.contains(.zoneCleared(zone: 0, bonus: 30)))
        let second = engine.drop(itemID: items[1].id, into: .plastic)
        XCTAssertTrue(second.contains(.zoneCleared(zone: 0, bonus: 30)))
        XCTAssertEqual(engine.score, 50)
        XCTAssertEqual(engine.energy, 27)
        XCTAssertTrue(engine.isPurifying)
        let snap = engine.snapshot()
        XCTAssertEqual(snap.zoneRemaining, [0, 1])
        _ = engine.tick(dt: 4.5)
        XCTAssertFalse(engine.isPurifying)
    }

    func testShipArrivalEmptiesBinsAndScores() {
        let level = makeLevel(trashCount: 4, zones: 2, shipInterval: 10, binCapacity: 2)
        let items = makeItems([.bottle, .can, .bottle, .can], zones: [0, 1, 0, 1])
        var engine = makeEngine(level: level, items: items)
        _ = engine.drop(itemID: items[0].id, into: .plastic)
        _ = engine.drop(itemID: items[1].id, into: .metal)
        _ = engine.drop(itemID: items[2].id, into: .plastic)
        let scoreBefore = engine.score
        let events = engine.tick(dt: 10)
        XCTAssertTrue(events.contains(.shipArrived(itemsShipped: 3, bonus: 30, fullBins: 1)))
        XCTAssertEqual(engine.bins[.plastic]?.count, 0)
        XCTAssertEqual(engine.bins[.metal]?.count, 0)
        XCTAssertEqual(engine.shippedTotal, 3)
        XCTAssertEqual(engine.score, scoreBefore + 30)
    }

    // MARK: - Creatures & net skill

    func testCreatureHarmPenalizesEcoAndCombo() {
        let level = makeLevel(trashCount: 2, zones: 1)
        let items = makeItems([.bottle, .bottle], zones: [0, 0])
        let creature = CreatureSpot(id: UUID(), kind: .turtle, zone: 0)
        var engine = makeEngine(level: level, items: items, creatures: [creature])
        _ = engine.drop(itemID: items[0].id, into: .plastic)
        XCTAssertEqual(engine.combo, 1)
        let events = engine.dropCreature(id: creature.id, into: .plastic)
        XCTAssertEqual(events, [.ecoHarm(creatureID: creature.id, kind: .turtle), .comboReset])
        XCTAssertEqual(engine.eco, 90)
        XCTAssertEqual(engine.combo, 0)
        XCTAssertEqual(engine.creaturesHarmed, 1)
        XCTAssertTrue(engine.creatures.isEmpty)
        // Dropping the same creature again is a no-op
        XCTAssertEqual(engine.dropCreature(id: creature.id, into: .plastic), [])
        XCTAssertEqual(engine.eco, 90)
    }

    func testNetSkillAutoSortsThreeItemsAndWins() {
        let level = makeLevel(trashCount: 20, zones: 1)
        let items = makeItems(Array(repeating: .bottle, count: 20))
        var engine = makeEngine(level: level, items: items)
        for index in 0..<17 {
            _ = engine.drop(itemID: items[index].id, into: .plastic)
        }
        XCTAssertEqual(engine.items.count, 3)
        XCTAssertEqual(engine.energy, 100)
        XCTAssertTrue(engine.canUseNet)
        let events = engine.useNetSkill()
        guard case .netSkill(let targets)? = events.first else {
            XCTFail("Expected netSkill event first")
            return
        }
        XCTAssertEqual(targets.count, 3)
        XCTAssertEqual(engine.items.count, 0)
        XCTAssertEqual(engine.phase, .won)
        XCTAssertEqual(engine.energy, 0)
        XCTAssertEqual(engine.itemsSorted, 20)
        XCTAssertTrue(events.contains(where: { event in
            if case .won = event { return true }
            return false
        }))
    }

    func testNetSkillRequiresFullEnergy() {
        let level = makeLevel(trashCount: 3, zones: 1)
        var engine = makeEngine(level: level)
        XCTAssertFalse(engine.canUseNet)
        XCTAssertEqual(engine.useNetSkill(), [])
        XCTAssertEqual(engine.items.count, 3)
    }

    // MARK: - Time & results

    func testTimeOutLoses() {
        let level = makeLevel(duration: 60)
        var engine = makeEngine(level: level)
        let events = engine.tick(dt: 61)
        XCTAssertTrue(events.contains(.lost))
        XCTAssertEqual(engine.phase, .lost)
        XCTAssertEqual(engine.timeLeft, 0, accuracy: 0.0001)
        XCTAssertNil(engine.result)
        XCTAssertEqual(engine.tick(dt: 1), [])
    }

    func testComboDecaysAfterWindow() {
        let level = makeLevel(trashCount: 3, zones: 1)
        var engine = makeEngine(level: level)
        _ = engine.drop(itemID: engine.items[0].id, into: .plastic)
        XCTAssertEqual(engine.combo, 1)
        let events = engine.tick(dt: 6.5)
        XCTAssertTrue(events.contains(.comboReset))
        XCTAssertEqual(engine.combo, 0)
        XCTAssertEqual(engine.multiplier, 1)
    }

    func testWinningResultScoresAndThreeStars() {
        let level = makeLevel(mode: .timed, duration: 60, trashCount: 3, zones: 1)
        var engine = makeEngine(level: level)
        for id in engine.items.map({ $0.id }) {
            _ = engine.drop(itemID: id, into: .plastic)
        }
        let result = engine.result
        XCTAssertEqual(result?.baseScore, 60)
        XCTAssertEqual(result?.timeBonus, 120)
        XCTAssertEqual(result?.ecoBonus, 30)
        XCTAssertEqual(result?.comboBonus, 0)
        XCTAssertEqual(result?.score, 210)
        XCTAssertEqual(result?.stars, 3)
        XCTAssertEqual(result?.itemsSorted, 3)
        XCTAssertEqual(result?.totalItems, 3)
        XCTAssertEqual(engine.phase, .won)
    }

    func testEcoNoHarmModeNeedsPerfectEcoForThreeStars() {
        let level = makeLevel(mode: .ecoNoHarm, duration: 60, trashCount: 1, zones: 1)
        let creature = CreatureSpot(id: UUID(), kind: .crab, zone: 0)
        var engine = makeEngine(level: level, creatures: [creature])
        _ = engine.dropCreature(id: creature.id, into: .plastic)
        _ = engine.drop(itemID: engine.items[0].id, into: .plastic)
        XCTAssertEqual(engine.result?.eco, 90)
        XCTAssertEqual(engine.result?.stars, 2)
    }

    func testRescueModeNeedsNineComboForThreeStars() {
        let level = makeLevel(mode: .rescue, duration: 60, trashCount: 3, zones: 1)
        var engine = makeEngine(level: level)
        for id in engine.items.map({ $0.id }) {
            _ = engine.drop(itemID: id, into: .plastic)
        }
        XCTAssertEqual(engine.result?.eco, 100)
        XCTAssertEqual(engine.result?.stars, 2)
    }

    func testSnapshotReflectsProgress() {
        let level = makeLevel(trashCount: 3, zones: 2, shipInterval: 10)
        let items = makeItems([.bottle, .bottle, .can], zones: [0, 0, 1])
        var engine = makeEngine(level: level, items: items)
        let snap = engine.snapshot()
        XCTAssertEqual(snap.totalItems, 3)
        XCTAssertEqual(snap.itemsLeft, 3)
        XCTAssertEqual(snap.zoneRemaining, [2, 1])
        XCTAssertEqual(snap.purificationPercent, 0)
        XCTAssertEqual(snap.binCounts, [0, 0, 0])
        XCTAssertEqual(snap.timeTenths, 600)
        XCTAssertEqual(snap.shipTenths, 100)
        XCTAssertFalse(snap.canUseNet)
        _ = engine.drop(itemID: items[0].id, into: .plastic)
        let after = engine.snapshot()
        XCTAssertEqual(after.purificationPercent, 33)
        XCTAssertEqual(after.zoneRemaining, [1, 1])
        XCTAssertEqual(after.binCounts, [1, 0, 0])
        XCTAssertEqual(after.itemsLeft, 2)
    }

    // MARK: - Catalog, factory, save

    func testLevelCatalogShape() {
        XCTAssertEqual(LevelCatalog.all.count, 36)
        XCTAssertEqual(Set(LevelCatalog.all.map { $0.id }).count, 36)
        for area in 0..<SeaArea.all.count {
            XCTAssertEqual(LevelCatalog.levels(area: area).count, 9)
        }
        XCTAssertEqual(LevelCatalog.all.first?.id, "L-1-1")
        XCTAssertEqual(LevelCatalog.all.first?.isFree, true)
        XCTAssertEqual(LevelCatalog.all.last?.id, "L-4-9")
        XCTAssertEqual(LevelCatalog.all.last?.isChallenge, true)
        XCTAssertTrue(LevelCatalog.all.filter { $0.isFree }.allSatisfy { $0.areaIndex == 0 })
        XCTAssertFalse(LevelCatalog.all.filter { $0.areaIndex > 0 }.contains(where: { $0.isFree }))
        XCTAssertEqual(LevelCatalog.next(after: LevelCatalog.all[0])?.id, "L-1-2")
        XCTAssertNil(LevelCatalog.next(after: LevelCatalog.all[35]))
        XCTAssertNotNil(LevelCatalog.level(id: "L-2-5"))
        XCTAssertNil(LevelCatalog.level(id: "L-9-9"))
    }

    func testLevelFactoryIsDeterministicAndFitsGrids() {
        let level = LevelCatalog.all[13]
        let a = LevelFactory.makeContent(for: level)
        let b = LevelFactory.makeContent(for: level)
        XCTAssertEqual(a.items.count, level.trashCount)
        XCTAssertEqual(a.creatures.count, level.creatureCount)
        XCTAssertEqual(a.items.map { $0.kind }, b.items.map { $0.kind })
        XCTAssertEqual(a.items.map { $0.zone }, b.items.map { $0.zone })
        XCTAssertEqual(a.creatures.map { $0.kind }, b.creatures.map { $0.kind })
        XCTAssertTrue(a.items.allSatisfy { $0.zone >= 0 && $0.zone < level.zones })
        XCTAssertTrue(a.items.allSatisfy { level.kinds.contains($0.kind) })
        XCTAssertTrue(a.creatures.allSatisfy { CreatureKind.draggablePool.contains($0.kind) })

        for level in LevelCatalog.all {
            let content = LevelFactory.makeContent(for: level)
            XCTAssertEqual(content.items.count, level.trashCount, "Level \(level.id) item count")
            var counts: [Int: Int] = [:]
            for item in content.items {
                XCTAssertTrue(item.zone >= 0 && item.zone < level.zones, "Level \(level.id) zone range")
                counts[item.zone, default: 0] += 1
            }
            XCTAssertLessThanOrEqual(counts.values.max() ?? 0, 12, "Level \(level.id) overflows a zone grid")
            XCTAssertTrue(content.creatures.allSatisfy { $0.zone >= 0 && $0.zone < level.zones })
        }
    }

    func testSaveStoreRecordsProgressAndReloads() {
        let suiteName = "otterly.tests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Could not create test defaults")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = SaveStore(defaults: defaults)
        let best = GameResult(
            levelID: "L-1-1", score: 210, baseScore: 60, comboBonus: 0, ecoBonus: 30, timeBonus: 120,
            stars: 3, maxCombo: 3, eco: 100, timeLeft: 60, itemsSorted: 3, totalItems: 3,
            creaturesHarmed: 0, mode: .timed
        )
        store.record(result: best, creature: .starfish)
        XCTAssertEqual(store.stars(for: "L-1-1"), 3)
        XCTAssertEqual(store.totalStars, 3)
        XCTAssertEqual(store.data.coins, 18)
        XCTAssertTrue(store.hasRescued(.starfish))
        XCTAssertTrue(store.isLevelUnlocked(LevelCatalog.all[1], fullUnlocked: false))
        XCTAssertFalse(store.isLevelUnlocked(LevelCatalog.all[8], fullUnlocked: false))
        XCTAssertFalse(store.isAreaUnlocked(area: 1, fullUnlocked: false))
        XCTAssertTrue(store.isAreaUnlocked(area: 1, fullUnlocked: true))

        let worse = GameResult(
            levelID: "L-1-1", score: 100, baseScore: 60, comboBonus: 0, ecoBonus: 10, timeBonus: 30,
            stars: 1, maxCombo: 3, eco: 70, timeLeft: 15, itemsSorted: 3, totalItems: 3,
            creaturesHarmed: 0, mode: .timed
        )
        store.record(result: worse, creature: .shell)
        XCTAssertEqual(store.stars(for: "L-1-1"), 3, "Lower star runs must not overwrite the best")
        XCTAssertEqual(store.data.coins, 26)

        let reloaded = SaveStore(defaults: defaults)
        XCTAssertEqual(reloaded.totalStars, 3)
        XCTAssertEqual(reloaded.data.coins, 26)
        XCTAssertEqual(reloaded.data.rescuedCreatures.count, 2)

        reloaded.resetProgress()
        XCTAssertEqual(reloaded.totalStars, 0)
        XCTAssertEqual(reloaded.data.coins, 0)
        XCTAssertTrue(reloaded.data.rescuedCreatures.isEmpty)
    }
}
