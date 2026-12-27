import Foundation
import Combine

final class SaveStore: ObservableObject {
    struct SaveData: Codable, Equatable {
        var bestStars: [String: Int] = [:]
        var coins: Int = 0
        var rescuedCreatures: [String] = []
        var ownedSkins: [String] = []
        var muted: Bool = false
        var hintsSeen: [String] = []
    }

    static let storageKey = "otterly.save.v1"

    private let defaults: UserDefaults
    @Published var data: SaveData

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let raw = defaults.data(forKey: SaveStore.storageKey),
           let decoded = try? JSONDecoder().decode(SaveData.self, from: raw) {
            self.data = decoded
        } else {
            self.data = SaveData()
        }
    }

    var totalStars: Int {
        data.bestStars.values.reduce(0, +)
    }

    var maxStars: Int {
        LevelCatalog.all.count * 3
    }

    var rescuedCount: Int {
        data.rescuedCreatures.count
    }

    func stars(for levelID: String) -> Int {
        data.bestStars[levelID] ?? 0
    }

    func starsInArea(_ area: Int) -> Int {
        LevelCatalog.levels(area: area).reduce(0) { $0 + stars(for: $1.id) }
    }

    func isAreaUnlocked(area: Int, fullUnlocked: Bool) -> Bool {
        if area == 0 || fullUnlocked { return true }
        return totalStars >= area * 12
    }

    func isLevelUnlocked(_ level: LevelDef, fullUnlocked: Bool) -> Bool {
        guard isAreaUnlocked(area: level.areaIndex, fullUnlocked: fullUnlocked) else { return false }
        if level.indexInArea <= 1 { return true }
        let previousID = "L-\(level.areaIndex + 1)-\(level.indexInArea - 1)"
        return stars(for: previousID) >= 1
    }

    func hasRescued(_ kind: CreatureKind) -> Bool {
        data.rescuedCreatures.contains(kind.rawValue)
    }

    @discardableResult
    func record(result: GameResult, creature: CreatureKind?) -> Int {
        let previous = data.bestStars[result.levelID] ?? 0
        if result.stars > previous {
            data.bestStars[result.levelID] = result.stars
        }
        let coinsEarned = result.stars * 5 + (result.creaturesHarmed == 0 ? 3 : 0)
        data.coins += coinsEarned
        if let creature, result.stars >= 1, !data.rescuedCreatures.contains(creature.rawValue) {
            data.rescuedCreatures.append(creature.rawValue)
        }
        persist()
        return coinsEarned
    }

    func setMuted(_ muted: Bool) {
        data.muted = muted
        persist()
    }

    func markHintSeen(_ key: String) {
        if !data.hintsSeen.contains(key) {
            data.hintsSeen.append(key)
            persist()
        }
    }

    func resetProgress() {
        let keptMuted = data.muted
        data = SaveData()
        data.muted = keptMuted
        persist()
    }

    private func persist() {
        if let encoded = try? JSONEncoder().encode(data) {
            defaults.set(encoded, forKey: SaveStore.storageKey)
        }
    }
}
