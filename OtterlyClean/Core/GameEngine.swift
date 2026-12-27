import Foundation

struct GameEngine {
    static let comboWindow: TimeInterval = 6
    static let wrongPenaltyTime: TimeInterval = 3
    static let wrongPenaltyEco = 8
    static let ecoHarmPenalty = 10
    static let zoneBonusScore = 30
    static let zoneBonusEnergy = 15
    static let purificationDuration: TimeInterval = 4
    static let netSkillCost = 100
    static let netSkillMaxTargets = 3

    let level: LevelDef
    private(set) var items: [TrashItem]
    private(set) var creatures: [CreatureSpot]
    private(set) var bins: [BinKind: [UUID]]
    let totalItems: Int
    let binCapacity: Int

    private(set) var score = 0
    private(set) var combo = 0
    private(set) var maxCombo = 0
    private(set) var comboTimer: TimeInterval = 0
    private(set) var timeLeft: TimeInterval
    private(set) var eco = 100
    private(set) var energy = 0
    private(set) var shipTimer: TimeInterval
    private(set) var shippedTotal = 0
    private(set) var purificationTimer: TimeInterval = 0
    private(set) var phase: GamePhase = .playing
    private(set) var result: GameResult?
    private(set) var itemsSorted = 0
    private(set) var creaturesHarmed = 0
    private(set) var correctDrops = 0
    private var zoneCleared: Set<Int> = []

    var multiplier: Int {
        if combo >= 9 { return 3 }
        if combo >= 4 { return 2 }
        return 1
    }

    var isPurifying: Bool { purificationTimer > 0 }
    var remainingItems: Int { items.count }

    var canUseNet: Bool {
        phase == .playing && energy >= GameEngine.netSkillCost && !items.isEmpty
    }

    init(level: LevelDef, items: [TrashItem], creatures: [CreatureSpot]) {
        self.level = level
        self.items = items
        self.creatures = creatures
        self.totalItems = items.count
        self.timeLeft = level.duration
        self.shipTimer = level.shipInterval
        self.binCapacity = max(1, level.binCapacity)
        var initialBins: [BinKind: [UUID]] = [:]
        for kind in BinKind.allCases {
            initialBins[kind] = []
        }
        self.bins = initialBins
    }

    // MARK: - Player actions

    mutating func drop(itemID: UUID, into bin: BinKind) -> [GameEvent] {
        performDrop(itemID: itemID, into: bin, allowEnergyGain: true)
    }

    private mutating func performDrop(itemID: UUID, into bin: BinKind, allowEnergyGain: Bool) -> [GameEvent] {
        guard phase == .playing else { return [] }
        guard let index = items.firstIndex(where: { $0.id == itemID }) else { return [] }
        let item = items[index]

        guard item.bin == bin else {
            combo = 0
            comboTimer = 0
            eco = max(0, eco - GameEngine.wrongPenaltyEco)
            timeLeft -= GameEngine.wrongPenaltyTime
            var events: [GameEvent] = [.wrongBin(itemID: itemID, expected: item.bin), .comboReset]
            if timeLeft <= 0 {
                timeLeft = 0
                phase = .lost
                result = nil
                events.append(.lost)
            }
            return events
        }

        guard (bins[bin]?.count ?? 0) < binCapacity else {
            return [.binFull(bin: bin)]
        }

        items.remove(at: index)
        bins[bin, default: []].append(itemID)
        combo += 1
        maxCombo = max(maxCombo, combo)
        comboTimer = GameEngine.comboWindow
        let gained = 10 * multiplier
        score += gained
        if allowEnergyGain {
            let energyGain = isPurifying ? 12 : 6
            energy = min(100, energy + energyGain)
        }
        itemsSorted += 1
        correctDrops += 1

        var events: [GameEvent] = [.correct(itemID: itemID, bin: bin, gain: gained, combo: combo, multiplier: multiplier)]
        let zone = item.zone
        if !zoneCleared.contains(zone) && !items.contains(where: { $0.zone == zone }) {
            zoneCleared.insert(zone)
            score += GameEngine.zoneBonusScore
            if allowEnergyGain {
                energy = min(100, energy + GameEngine.zoneBonusEnergy)
            }
            purificationTimer = GameEngine.purificationDuration
            events.append(.zoneCleared(zone: zone, bonus: GameEngine.zoneBonusScore))
        }
        if items.isEmpty {
            finishWon()
            if let result {
                events.append(.won(result))
            }
        }
        return events
    }

    mutating func dropCreature(id: UUID, into bin: BinKind) -> [GameEvent] {
        guard phase == .playing else { return [] }
        guard let index = creatures.firstIndex(where: { $0.id == id }) else { return [] }
        let creature = creatures.remove(at: index)
        eco = max(0, eco - GameEngine.ecoHarmPenalty)
        combo = 0
        comboTimer = 0
        creaturesHarmed += 1
        return [.ecoHarm(creatureID: id, kind: creature.kind), .comboReset]
    }

    mutating func useNetSkill() -> [GameEvent] {
        guard phase == .playing, energy >= GameEngine.netSkillCost else { return [] }
        var targets: [NetTarget] = []
        var virtualCounts: [BinKind: Int] = [:]
        for kind in BinKind.allCases {
            virtualCounts[kind] = bins[kind]?.count ?? 0
        }
        for item in items where targets.count < GameEngine.netSkillMaxTargets {
            let bin = item.bin
            let used = virtualCounts[bin] ?? 0
            if used < binCapacity {
                virtualCounts[bin] = used + 1
                targets.append(NetTarget(itemID: item.id, bin: bin))
            }
        }
        guard !targets.isEmpty else { return [] }
        energy = 0
        var events: [GameEvent] = [.netSkill(targets: targets)]
        for target in targets {
            events.append(contentsOf: performDrop(itemID: target.itemID, into: target.bin, allowEnergyGain: false))
        }
        return events
    }

    // MARK: - Time

    mutating func tick(dt: TimeInterval) -> [GameEvent] {
        guard phase == .playing, dt > 0 else { return [] }
        var events: [GameEvent] = []
        timeLeft -= dt

        if comboTimer > 0 {
            comboTimer -= dt
            if comboTimer <= 0 {
                comboTimer = 0
                if combo > 0 {
                    combo = 0
                    events.append(.comboReset)
                }
            }
        }

        if purificationTimer > 0 {
            purificationTimer = max(0, purificationTimer - dt)
        }

        shipTimer -= dt
        if shipTimer <= 0 {
            shipTimer += level.shipInterval
            if shipTimer <= 0 {
                shipTimer = level.shipInterval
            }
            events.append(contentsOf: arriveShip())
        }

        if timeLeft <= 0 {
            timeLeft = 0
            phase = .lost
            result = nil
            events.append(.lost)
        }
        return events
    }

    private mutating func arriveShip() -> [GameEvent] {
        var shipped = 0
        var fullBins = 0
        for kind in BinKind.allCases {
            let count = bins[kind]?.count ?? 0
            guard count > 0 else { continue }
            shipped += count
            if count >= binCapacity {
                fullBins += 1
            }
            bins[kind] = []
        }
        shippedTotal += shipped
        let bonus = shipped * 5 + fullBins * 15
        score += bonus
        let energyGain = shipped * 4 + fullBins * 10
        if energyGain > 0 {
            energy = min(100, energy + energyGain)
        }
        return [.shipArrived(itemsShipped: shipped, bonus: bonus, fullBins: fullBins)]
    }

    // MARK: - Result

    private mutating func finishWon() {
        let timeBonus = max(0, Int((timeLeft * 2).rounded()))
        let ecoBonus: Int
        if eco >= 100 {
            ecoBonus = 30
        } else if eco >= 85 {
            ecoBonus = 20
        } else if eco >= 60 {
            ecoBonus = 10
        } else {
            ecoBonus = 0
        }
        let comboBonus: Int
        if maxCombo >= 9 {
            comboBonus = 40
        } else if maxCombo >= 4 {
            comboBonus = 20
        } else {
            comboBonus = 0
        }
        let finalScore = score + timeBonus + ecoBonus + comboBonus
        let stars: Int
        if eco >= 85 && meetsThreeStarCondition(timeBonus: timeBonus) {
            stars = 3
        } else if eco >= 70 {
            stars = 2
        } else {
            stars = 1
        }
        result = GameResult(
            levelID: level.id,
            score: finalScore,
            baseScore: score,
            comboBonus: comboBonus,
            ecoBonus: ecoBonus,
            timeBonus: timeBonus,
            stars: stars,
            maxCombo: maxCombo,
            eco: eco,
            timeLeft: timeLeft,
            itemsSorted: itemsSorted,
            totalItems: totalItems,
            creaturesHarmed: creaturesHarmed,
            mode: level.mode
        )
        phase = .won
    }

    private func meetsThreeStarCondition(timeBonus: Int) -> Bool {
        switch level.mode {
        case .timed:
            return score + timeBonus >= level.trashCount * 24 + 60
        case .rescue:
            return maxCombo >= 9
        case .coral:
            return timeLeft >= level.duration * 0.25
        case .ecoNoHarm:
            return eco == 100
        }
    }

    // MARK: - Snapshot

    func snapshot() -> GameSnapshot {
        let zoneCount = max(1, level.zones)
        var zoneRemaining = [Int](repeating: 0, count: zoneCount)
        for item in items where item.zone >= 0 && item.zone < zoneCount {
            zoneRemaining[item.zone] += 1
        }
        var binCounts: [Int] = []
        for kind in BinKind.allCases {
            binCounts.append(bins[kind]?.count ?? 0)
        }
        return GameSnapshot(
            levelID: level.id,
            phase: phase,
            score: score,
            combo: combo,
            multiplier: multiplier,
            timeTenths: max(0, Int((timeLeft * 10).rounded(.up))),
            duration: level.duration,
            eco: eco,
            energy: energy,
            itemsLeft: items.count,
            totalItems: totalItems,
            zoneRemaining: zoneRemaining,
            zoneCount: zoneCount,
            binCounts: binCounts,
            binCapacity: binCapacity,
            shipTenths: max(0, Int((shipTimer * 10).rounded(.up))),
            result: result,
            canUseNet: canUseNet
        )
    }
}
