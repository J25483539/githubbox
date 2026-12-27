import Foundation
import Combine

final class SaveStore: ObservableObject {
    struct SaveData: Codable, Equatable {
        var bestStars: [String: Int] = [:]
        var coins: Int = 0
        var rescuedCreatures: [String] = []
        var muted: Bool = false
        var hintsSeen: [String] = []
        var selectedSkin: String = SkinCatalog.classicID
        var endlessBestScore: Int = 0

        init() {}

        private enum CodingKeys: String, CodingKey {
            case bestStars, coins, rescuedCreatures, muted, hintsSeen, selectedSkin, endlessBestScore
        }

        // Fields added after v1 (selectedSkin, endlessBestScore) use decodeIfPresent so older saves upgrade without losing progress.
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            bestStars = try container.decodeIfPresent([String: Int].self, forKey: .bestStars) ?? [:]
            coins = try container.decodeIfPresent(Int.self, forKey: .coins) ?? 0
            rescuedCreatures = try container.decodeIfPresent([String].self, forKey: .rescuedCreatures) ?? []
            muted = try container.decodeIfPresent(Bool.self, forKey: .muted) ?? false
            hintsSeen = try container.decodeIfPresent([String].self, forKey: .hintsSeen) ?? []
            selectedSkin = try container.decodeIfPresent(String.self, forKey: .selectedSkin) ?? SkinCatalog.classicID
            endlessBestScore = try container.decodeIfPresent(Int.self, forKey: .endlessBestScore) ?? 0
        }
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

    // MARK: - Skins & endless

    func canEquip(_ skin: OtterSkin, skinsUnlocked: Bool) -> Bool {
        skin.isFree || skinsUnlocked
    }

    /// The skin to draw right now; falls back to the classic look if a premium skin was selected but the entitlement is gone.
    func equippedSkin(skinsUnlocked: Bool) -> OtterSkin {
        let skin = SkinCatalog.skin(id: data.selectedSkin)
        return canEquip(skin, skinsUnlocked: skinsUnlocked) ? skin : .classic
    }

    @discardableResult
    func equip(skinID: String, skinsUnlocked: Bool) -> Bool {
        let skin = SkinCatalog.skin(id: skinID)
        guard canEquip(skin, skinsUnlocked: skinsUnlocked) else { return false }
        if data.selectedSkin != skin.id {
            data.selectedSkin = skin.id
            persist()
        }
        return true
    }

    /// Stores a new endless best score. Returns true when the run beat the previous record.
    @discardableResult
    func recordEndless(score: Int) -> Bool {
        guard score > data.endlessBestScore else { return false }
        data.endlessBestScore = score
        persist()
        return true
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
