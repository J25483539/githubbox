import Foundation

enum OtterAccessory: String, Codable, Hashable {
    case none, scarf, shellPendant
}

/// Fur / belly / muzzle tones shared by the SwiftUI mascot Canvas and the SpriteKit otter.
struct OtterPalette: Codable, Hashable {
    let furLit: UInt32
    let furMid: UInt32
    let furShade: UInt32
    let furDeep: UInt32
    let bellyLit: UInt32
    let bellyMid: UInt32
    let bellyShade: UInt32
    let muzzleLit: UInt32
    let muzzle: UInt32
    let muzzleShade: UInt32

    static let classic = OtterPalette(
        furLit: 0xE3A564, furMid: 0xB88046, furShade: 0x81582D, furDeep: 0x5A3C1C,
        bellyLit: 0xE2B683, bellyMid: 0xD5AA7E, bellyShade: 0xC59B76,
        muzzleLit: 0xD9AC76, muzzle: 0xCC9A64, muzzleShade: 0xB98A55
    )

    static let snow = OtterPalette(
        furLit: 0xFFFFFF, furMid: 0xDCE9F2, furShade: 0xB4C8D8, furDeep: 0x7E98AE,
        bellyLit: 0xFFFFFF, bellyMid: 0xF1F7FB, bellyShade: 0xD9E6F0,
        muzzleLit: 0xFFFFFF, muzzle: 0xF0F6FA, muzzleShade: 0xCFDFEA
    )
}

struct OtterSkin: Identifiable, Hashable {
    let id: String
    let nameZH: String
    let nameEN: String
    let taglineZH: String
    let taglineEN: String
    let accessory: OtterAccessory
    let palette: OtterPalette
    let isFree: Bool

    var name: String { L10n.t(nameZH, nameEN) }
    var tagline: String { L10n.t(taglineZH, taglineEN) }
}

enum SkinCatalog {
    static let classicID = "classic"

    static let classic = OtterSkin(
        id: classicID,
        nameZH: "原色阿拾",
        nameEN: "Classic Otter",
        taglineZH: "最熟悉的小海獭，头顶一株小嫩芽。",
        taglineEN: "The familiar little otter with a sprout on top.",
        accessory: .none,
        palette: .classic,
        isFree: true
    )

    static let scarf = OtterSkin(
        id: "scarf",
        nameZH: "小红围巾",
        nameEN: "Cozy Scarf",
        taglineZH: "海风再大也不怕，红围巾在胸前打个结。",
        taglineEN: "A knotted red scarf for breezy sea days.",
        accessory: .scarf,
        palette: .classic,
        isFree: false
    )

    static let shellPendant = OtterSkin(
        id: "shell",
        nameZH: "贝壳吊坠",
        nameEN: "Shell Pendant",
        taglineZH: "在浅滩捡到的宝贝贝壳，挂在胸前当护身符。",
        taglineEN: "A lucky shell from the shallows, worn as a pendant.",
        accessory: .shellPendant,
        palette: .classic,
        isFree: false
    )

    static let snowCoat = OtterSkin(
        id: "snow",
        nameZH: "雪团毛色",
        nameEN: "Snow Coat",
        taglineZH: "极地初雪染白的绒毛，像一团会游泳的雪。",
        taglineEN: "Fur as white as the first polar snow.",
        accessory: .none,
        palette: .snow,
        isFree: false
    )

    static let all: [OtterSkin] = [classic, scarf, shellPendant, snowCoat]

    static let premium: [OtterSkin] = all.filter { !$0.isFree }

    static func skin(id: String) -> OtterSkin {
        all.first { $0.id == id } ?? classic
    }
}

extension OtterSkin {
    static let classic = SkinCatalog.classic
}
