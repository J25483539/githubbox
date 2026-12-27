import Foundation

enum BinKind: String, CaseIterable, Codable, Hashable {
    case plastic, metal, net

    var nameZH: String {
        switch self {
        case .plastic: return "塑料"
        case .metal: return "金属"
        case .net: return "渔网"
        }
    }

    var nameEN: String {
        switch self {
        case .plastic: return "Plastic"
        case .metal: return "Metal"
        case .net: return "Net"
        }
    }

    var name: String { L10n.t(nameZH, nameEN) }
}

enum TrashKind: String, CaseIterable, Codable, Hashable {
    case bottle, bag, straw, cap, can, lid, net, rope

    var bin: BinKind {
        switch self {
        case .bottle, .bag, .straw, .cap: return .plastic
        case .can, .lid: return .metal
        case .net, .rope: return .net
        }
    }

    var nameZH: String {
        switch self {
        case .bottle: return "塑料瓶"
        case .bag: return "塑料袋"
        case .straw: return "吸管"
        case .cap: return "瓶盖"
        case .can: return "易拉罐"
        case .lid: return "罐头盖"
        case .net: return "旧渔网"
        case .rope: return "旧绳索"
        }
    }

    var nameEN: String {
        switch self {
        case .bottle: return "Plastic Bottle"
        case .bag: return "Plastic Bag"
        case .straw: return "Straw"
        case .cap: return "Bottle Cap"
        case .can: return "Soda Can"
        case .lid: return "Tin Lid"
        case .net: return "Fishing Net"
        case .rope: return "Old Rope"
        }
    }

    var name: String { L10n.t(nameZH, nameEN) }
}

enum LevelMode: String, CaseIterable, Codable, Hashable {
    case timed, rescue, coral, ecoNoHarm, endless

    var shortNameZH: String {
        switch self {
        case .timed: return "限时清港"
        case .rescue: return "营救海龟"
        case .coral: return "珊瑚复苏"
        case .ecoNoHarm: return "生态无伤"
        case .endless: return "无尽潮汐"
        }
    }

    var shortNameEN: String {
        switch self {
        case .timed: return "Harbor Rush"
        case .rescue: return "Turtle Rescue"
        case .coral: return "Coral Revival"
        case .ecoNoHarm: return "Eco Perfect"
        case .endless: return "Endless Tide"
        }
    }

    var shortName: String { L10n.t(shortNameZH, shortNameEN) }

    var symbol: String {
        switch self {
        case .timed: return "clock.fill"
        case .rescue: return "lifepreserver.fill"
        case .coral: return "leaf.fill"
        case .ecoNoHarm: return "checkmark.seal.fill"
        case .endless: return "infinity"
        }
    }

    var ruleZH: String {
        switch self {
        case .timed: return "在时间内清完垃圾，分数越高越容易拿满三星。"
        case .rescue: return "连击达到 9 次以上，海龟就能顺利回家。"
        case .coral: return "至少保留四分之一的时间，珊瑚才来得及复苏。"
        case .ecoNoHarm: return "全程不误伤任何小生物，才能点亮三星。"
        case .endless: return "潮水会不停送来新的垃圾，每次放对都能补充潮汐时间，看你能坚持多久、拿到多少分。"
        }
    }

    var ruleEN: String {
        switch self {
        case .timed: return "Clear everything in time; higher score makes three stars easier."
        case .rescue: return "Reach a 9x combo to guide the turtle home."
        case .coral: return "Keep at least a quarter of the clock for the coral to recover."
        case .ecoNoHarm: return "Do not harm any creature to earn three stars."
        case .endless: return "The tide keeps bringing new trash. Every correct sort adds tide time — see how long you last and how high you score."
        }
    }

    var rule: String { L10n.t(ruleZH, ruleEN) }
}

enum CreatureKind: String, CaseIterable, Codable, Hashable {
    case starfish, shell, crab, seahorse, clownfish, jellyfish, octopus, turtle, leafySeadragon, seal, penguin, whale

    var nameZH: String {
        switch self {
        case .starfish: return "海星"
        case .shell: return "贝壳"
        case .crab: return "小螃蟹"
        case .seahorse: return "海马"
        case .clownfish: return "小丑鱼"
        case .jellyfish: return "水母"
        case .octopus: return "章鱼"
        case .turtle: return "海龟"
        case .leafySeadragon: return "叶海龙"
        case .seal: return "海豹"
        case .penguin: return "企鹅"
        case .whale: return "鲸鱼"
        }
    }

    var nameEN: String {
        switch self {
        case .starfish: return "Starfish"
        case .shell: return "Seashell"
        case .crab: return "Little Crab"
        case .seahorse: return "Seahorse"
        case .clownfish: return "Clownfish"
        case .jellyfish: return "Jellyfish"
        case .octopus: return "Octopus"
        case .turtle: return "Sea Turtle"
        case .leafySeadragon: return "Leafy Seadragon"
        case .seal: return "Seal"
        case .penguin: return "Penguin"
        case .whale: return "Whale"
        }
    }

    var name: String { L10n.t(nameZH, nameEN) }

    var storyZH: String {
        switch self {
        case .starfish: return "喜欢趴在浅滩的礁石上晒“水下太阳”，被渔网缠住时会一动也不动。"
        case .shell: return "浅滩的小小清洁工，把沙粒一点点过滤成透亮的海水。"
        case .crab: return "横着走的小机灵鬼，一受惊就钻进沙子里只露出两只眼睛。"
        case .seahorse: return "珊瑚湾的慢生活家，用尾巴卷住珊瑚枝随水流轻轻摇摆。"
        case .clownfish: return "住在海葵里的橙白小条纹，是珊瑚湾最热心的领路人。"
        case .jellyfish: return "像一把透明的小伞，夜里会发出淡淡的蓝光。"
        case .octopus: return "海藻林里的躲猫猫冠军，一秒就能把自己藏进海带丛里。"
        case .turtle: return "顺着洋流旅行了几十年的老船长，最爱吃海藻林的水草。"
        case .leafySeadragon: return "长得和海藻一模一样，是海藻林里最会伪装的舞者。"
        case .seal: return "圆滚滚的极地抱抱官，喜欢在浮冰边上翻肚皮晒太阳。"
        case .penguin: return "穿燕尾服的极地绅士，走路一摇一摆，游泳却快得像箭。"
        case .whale: return "极地冰海的大歌星，歌声能顺着洋流传到很远的海湾。"
        }
    }

    var storyEN: String {
        switch self {
        case .starfish: return "Loves sunbathing on shallow reefs and freezes when tangled in nets."
        case .shell: return "A tiny filter that turns grains of sand into crystal-clear water."
        case .crab: return "Walks sideways and dives into the sand the moment it gets startled."
        case .seahorse: return "Holds onto coral branches and sways gently with the current."
        case .clownfish: return "An orange-and-white guide who lives happily among the anemones."
        case .jellyfish: return "A see-through umbrella that glows soft blue after dark."
        case .octopus: return "Hide-and-seek champion of the kelp forest."
        case .turtle: return "An old captain who has ridden the currents for decades."
        case .leafySeadragon: return "Looks just like seaweed and dances through the kelp."
        case .seal: return "A round polar hugger that naps beside the ice floes."
        case .penguin: return "A tuxedoed gentleman: waddles on land, rockets underwater."
        case .whale: return "The singer of the polar sea, whose song drifts for miles."
        }
    }

    var story: String { L10n.t(storyZH, storyEN) }

    static let draggablePool: [CreatureKind] = [.starfish, .shell, .crab, .leafySeadragon]
}

struct TrashItem: Identifiable, Hashable {
    let id: UUID
    let kind: TrashKind
    let zone: Int

    var bin: BinKind { kind.bin }
}

struct CreatureSpot: Identifiable, Hashable {
    let id: UUID
    let kind: CreatureKind
    let zone: Int
}

struct LevelDef: Identifiable, Hashable {
    let id: String
    let areaIndex: Int
    let indexInArea: Int
    let mode: LevelMode
    let duration: TimeInterval
    let trashCount: Int
    let creatureCount: Int
    let zones: Int
    let shipInterval: TimeInterval
    let binCapacity: Int
    let kinds: [TrashKind]
    let isChallenge: Bool

    var displayIndex: String { isEndless ? "∞" : "\(areaIndex + 1)-\(indexInArea)" }
    var isEndless: Bool { mode == .endless }
    var isFree: Bool { areaIndex == 0 && !isEndless }
}

enum GamePhase: Equatable {
    case playing, won, lost
}

struct NetTarget: Equatable, Hashable {
    let itemID: UUID
    let bin: BinKind
}

struct GameResult: Equatable {
    let levelID: String
    let score: Int
    let baseScore: Int
    let comboBonus: Int
    let ecoBonus: Int
    let timeBonus: Int
    let stars: Int
    let maxCombo: Int
    let eco: Int
    let timeLeft: TimeInterval
    let itemsSorted: Int
    let totalItems: Int
    let creaturesHarmed: Int
    let mode: LevelMode
}

enum GameEvent: Equatable {
    case correct(itemID: UUID, bin: BinKind, gain: Int, combo: Int, multiplier: Int)
    case wrongBin(itemID: UUID, expected: BinKind)
    case binFull(bin: BinKind)
    case zoneCleared(zone: Int, bonus: Int)
    case shipArrived(itemsShipped: Int, bonus: Int, fullBins: Int)
    case ecoHarm(creatureID: UUID, kind: CreatureKind)
    case comboReset
    case netSkill(targets: [NetTarget])
    case won(GameResult)
    case lost
}

struct GameSnapshot: Equatable {
    let levelID: String
    let phase: GamePhase
    let score: Int
    let combo: Int
    let multiplier: Int
    let timeTenths: Int
    let duration: TimeInterval
    let eco: Int
    let energy: Int
    let itemsLeft: Int
    let totalItems: Int
    let zoneRemaining: [Int]
    let zoneCount: Int
    let binCounts: [Int]
    let binCapacity: Int
    let shipTenths: Int
    let result: GameResult?
    let canUseNet: Bool

    var purificationPercent: Int {
        guard totalItems > 0 else { return 100 }
        let ratio = Double(totalItems - itemsLeft) / Double(totalItems)
        return min(100, max(0, Int((ratio * 100).rounded())))
    }

    var energyPercent: Int { min(100, max(0, energy)) }

    var energyFill: Double { Double(energyPercent) / 100.0 }

    var remainingSeconds: Int { max(0, (timeTenths + 9) / 10) }

    var shipSeconds: Int { max(0, (shipTenths + 9) / 10) }

    var sortedCount: Int { max(0, totalItems - itemsLeft) }

    var tideFill: Double {
        min(1, max(0, Double(timeTenths) / (GameEngine.endlessMaxTime * 10)))
    }
}

struct SeaArea: Identifiable, Hashable {
    let index: Int
    let nameZH: String
    let nameEN: String
    let taglineZH: String
    let taglineEN: String
    let colorHex: UInt32
    let accentHex: UInt32
    let creatures: [CreatureKind]

    var id: Int { index }
    var name: String { L10n.t(nameZH, nameEN) }
    var tagline: String { L10n.t(taglineZH, taglineEN) }

    static let all: [SeaArea] = [
        SeaArea(
            index: 0,
            nameZH: "浅滩",
            nameEN: "Shallows",
            taglineZH: "阳光最足的第一片海，港口刚刚苏醒。",
            taglineEN: "The sunniest bay, where every cleanup begins.",
            colorHex: 0x1E9AD6,
            accentHex: 0x00A1D4,
            creatures: [.starfish, .shell, .crab]
        ),
        SeaArea(
            index: 1,
            nameZH: "珊瑚湾",
            nameEN: "Coral Bay",
            taglineZH: "五彩珊瑚的家，需要更细心的照看。",
            taglineEN: "A colorful reef that needs gentle hands.",
            colorHex: 0xDF7169,
            accentHex: 0xF19122,
            creatures: [.seahorse, .clownfish, .jellyfish]
        ),
        SeaArea(
            index: 2,
            nameZH: "海藻林",
            nameEN: "Kelp Forest",
            taglineZH: "摇曳的海带森林，藏着最会伪装的小家伙。",
            taglineEN: "Swaying kelp hides the cleverest hiders.",
            colorHex: 0x4E9A3C,
            accentHex: 0x86962F,
            creatures: [.octopus, .turtle, .leafySeadragon]
        ),
        SeaArea(
            index: 3,
            nameZH: "极地冰海",
            nameEN: "Polar Ice",
            taglineZH: "浮冰与极光之间，是鲸歌回荡的远方。",
            taglineEN: "Where ice floes drift and whale songs echo.",
            colorHex: 0x6FB7D9,
            accentHex: 0xA9D8EE,
            creatures: [.seal, .penguin, .whale]
        )
    ]

    static func area(at index: Int) -> SeaArea {
        let clamped = min(max(index, 0), all.count - 1)
        return all[clamped]
    }
}
