import Foundation

struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

enum LevelFactory {
    static func seed(for level: LevelDef) -> UInt64 {
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in level.id.utf8 {
            hash = (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01B3
        }
        return hash
    }

    static func makeContent(for level: LevelDef, makeID: () -> UUID = UUID.init) -> (items: [TrashItem], creatures: [CreatureSpot]) {
        var rng = SeededRNG(seed: seed(for: level))
        let zones = max(1, level.zones)
        let kinds = level.kinds.isEmpty ? TrashKind.allCases : level.kinds

        var items: [TrashItem] = []
        items.reserveCapacity(level.trashCount)
        for i in 0..<max(0, level.trashCount) {
            let kind = kinds[Int(rng.next() % UInt64(kinds.count))]
            items.append(TrashItem(id: makeID(), kind: kind, zone: i % zones))
        }

        var creatures: [CreatureSpot] = []
        let pool = CreatureKind.draggablePool
        creatures.reserveCapacity(max(0, level.creatureCount))
        for i in 0..<max(0, level.creatureCount) {
            let kind = pool[Int(rng.next() % UInt64(pool.count))]
            creatures.append(CreatureSpot(id: makeID(), kind: kind, zone: (i + 1) % zones))
        }
        return (items, creatures)
    }
}

enum LevelCatalog {
    static let levelsPerArea = 9
    static let maxTrashPerLevel = 36
    static let endlessID = "L-ENDLESS"

    private static let areaZeroKinds: [TrashKind] = [.bottle, .can, .net, .bag, .straw, .rope]
    private static let regularModes: [LevelMode] = [.timed, .rescue, .coral, .timed, .ecoNoHarm, .rescue, .coral, .ecoNoHarm]

    static let all: [LevelDef] = {
        var result: [LevelDef] = []
        for area in 0..<SeaArea.all.count {
            for index in 1...levelsPerArea {
                result.append(makeLevel(area: area, indexInArea: index))
            }
        }
        return result
    }()

    /// Endless tide mode, unlocked by the full version. Kept out of `all` so star totals and "next level" only cover the 36 campaign levels.
    static let endless = LevelDef(
        id: endlessID,
        areaIndex: 0,
        indexInArea: 0,
        mode: .endless,
        duration: 30,
        trashCount: 9,
        creatureCount: 2,
        zones: 3,
        shipInterval: 12,
        binCapacity: 3,
        kinds: TrashKind.allCases,
        isChallenge: false
    )

    static func makeLevel(area: Int, indexInArea idx: Int) -> LevelDef {
        let challenge = idx == levelsPerArea
        let mode: LevelMode = challenge ? .timed : regularModes[(idx - 1) % regularModes.count]
        let baseTrash = 8 + (idx - 1) * 2 + area * 2
        let trashCount = min(maxTrashPerLevel, challenge ? baseTrash + 6 : baseTrash)
        let duration: TimeInterval = challenge ? Double(85 + area * 5) : Double(50 + idx * 4 + area * 3)
        let zones = idx == 1 ? 2 : 3
        let shipInterval: TimeInterval = TimeInterval(max(8, 16 - area - (challenge ? 2 : 0)))
        let creatureCount = 2 + idx % 3
        let kinds = area == 0 ? areaZeroKinds : TrashKind.allCases
        return LevelDef(
            id: "L-\(area + 1)-\(idx)",
            areaIndex: area,
            indexInArea: idx,
            mode: mode,
            duration: duration,
            trashCount: trashCount,
            creatureCount: creatureCount,
            zones: zones,
            shipInterval: shipInterval,
            binCapacity: 3,
            kinds: kinds,
            isChallenge: challenge
        )
    }

    static func level(id: String) -> LevelDef? {
        if id == endlessID { return endless }
        return all.first { $0.id == id }
    }

    static func levels(area: Int) -> [LevelDef] {
        all.filter { $0.areaIndex == area }
    }

    static func firstLevel(area: Int) -> LevelDef? {
        levels(area: area).first
    }

    static func next(after level: LevelDef) -> LevelDef? {
        guard let position = all.firstIndex(of: level), position + 1 < all.count else { return nil }
        return all[position + 1]
    }
}
