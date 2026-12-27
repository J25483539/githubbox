import SpriteKit
import UIKit

final class GameScene: SKScene {
    static let designSize = CGSize(width: 390, height: 844)

    weak var session: GameSession?
    var skin: OtterSkin = .classic

    private let backgroundLayer = SKNode()
    private let playLayer = SKNode()
    private let fxLayer = SKNode()

    private var itemNodes: [UUID: SKNode] = [:]
    private var creatureNodes: [UUID: SKNode] = [:]
    private var zonePanels: [Int: SKShapeNode] = [:]
    private var zoneTitles: [Int: SKLabelNode] = [:]
    private var purifiedZones: Set<Int> = []
    private var binNodes: [BinKind: SKNode] = [:]
    private var binPips: [BinKind: [SKShapeNode]] = [:]
    private var binHitRects: [BinKind: CGRect] = [:]
    private var shipNode: SKNode?
    private var shipCountdown: SKLabelNode?
    private var otterNode: SKNode?

    private var lastUpdateTime: TimeInterval = 0
    private var draggingNode: SKNode?
    private var draggingID: UUID?
    private var draggingCreatureID: UUID?
    private var dragOrigin = CGPoint.zero

    private let tileSize: CGFloat = 46
    private let panelGap: CGFloat = 8
    private let panelHeight: CGFloat = 328
    private let panelCenterY: CGFloat = 396
    private let gridTopY: CGFloat = 510
    private let gridRowStep: CGFloat = 50
    private let binY: CGFloat = 88

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        backgroundColor = SK.color(0x004789)
        guard playLayer.parent == nil else { return }
        backgroundLayer.zPosition = 0
        playLayer.zPosition = 10
        fxLayer.zPosition = 100
        addChild(backgroundLayer)
        addChild(playLayer)
        addChild(fxLayer)
        buildBackground()
        rebuild()
    }

    override func update(_ currentTime: TimeInterval) {
        guard let session = session else { return }
        defer { lastUpdateTime = currentTime }
        guard lastUpdateTime > 0 else { return }
        let dt = min(max(0, currentTime - lastUpdateTime), 0.05)
        session.advance(dt: dt)
        updateShipCountdown(session.snapshot.shipTenths)
    }

    // MARK: - Static background

    private func buildBackground() {
        backgroundLayer.removeAllChildren()
        if let session = session, let image = UIImage(named: "AreaBackground\(session.level.areaIndex + 1)") {
            buildImageBackground(image)
            return
        }
        let mid = SK.rect(size: CGSize(width: 390, height: 844), color: SK.color(0x004789))
        mid.position = CGPoint(x: 195, y: 422)
        backgroundLayer.addChild(mid)

        let shallow = SK.rect(size: CGSize(width: 390, height: 300), color: SK.color(0x0E7EC3))
        shallow.position = CGPoint(x: 195, y: 694)
        backgroundLayer.addChild(shallow)

        let topLight = SK.rect(size: CGSize(width: 390, height: 20), color: SK.color(0x00A1D4))
        topLight.position = CGPoint(x: 195, y: 834)
        backgroundLayer.addChild(topLight)

        let deep = SK.rect(size: CGSize(width: 390, height: 240), color: SK.color(0x01407A))
        deep.position = CGPoint(x: 195, y: 120)
        backgroundLayer.addChild(deep)

        for (x, width) in [(84.0, 70.0), (204.0, 84.0), (312.0, 64.0)] {
            let ray = SK.rect(size: CGSize(width: CGFloat(width), height: 430), color: UIColor.white.withAlphaComponent(0.05))
            ray.position = CGPoint(x: CGFloat(x), y: 640)
            ray.zRotation = 0.32
            backgroundLayer.addChild(ray)
        }

        let bubbles: [(CGFloat, CGFloat, CGFloat)] = [
            (40, 742, 7), (86, 688, 4), (130, 762, 5), (262, 748, 6), (330, 690, 4), (356, 756, 7), (170, 706, 3)
        ]
        for (x, y, r) in bubbles {
            let bubble = SKShapeNode(circleOfRadius: r)
            bubble.fillColor = UIColor.white.withAlphaComponent(0.12)
            bubble.strokeColor = UIColor.white.withAlphaComponent(0.32)
            bubble.lineWidth = 1.5
            bubble.position = CGPoint(x: x, y: y)
            backgroundLayer.addChild(bubble)
        }

        // sand
        let sand = SK.rect(size: CGSize(width: 390, height: 176), color: SK.color(0xE9C189))
        sand.position = CGPoint(x: 195, y: 88)
        backgroundLayer.addChild(sand)
        let sandLit = SK.rect(size: CGSize(width: 390, height: 8), color: SK.color(0xEFC58C))
        sandLit.position = CGPoint(x: 195, y: 174)
        backgroundLayer.addChild(sandLit)
        let sandPatch = SK.rect(size: CGSize(width: 74, height: 14), radius: 7, color: SK.color(0xDEB580))
        sandPatch.position = CGPoint(x: 330, y: 22)
        backgroundLayer.addChild(sandPatch)

        // reef decor at the edges (below panels)
        let kelp1 = SK.rect(size: CGSize(width: 10, height: 44), radius: 5, color: SK.color(0x5F7C25))
        kelp1.position = CGPoint(x: 8, y: 186)
        kelp1.zRotation = -0.12
        backgroundLayer.addChild(kelp1)
        let kelp2 = SK.rect(size: CGSize(width: 8, height: 30), radius: 4, color: SK.color(0x86962F))
        kelp2.position = CGPoint(x: 17, y: 178)
        kelp2.zRotation = 0.2
        backgroundLayer.addChild(kelp2)
        let coralA = SK.rect(size: CGSize(width: 9, height: 26), radius: 4.5, color: SK.color(0xDF7169))
        coralA.position = CGPoint(x: 382, y: 190)
        coralA.zRotation = 0.14
        backgroundLayer.addChild(coralA)
        let coralB = SK.rect(size: CGSize(width: 8, height: 18), radius: 4, color: SK.color(0xB9651E))
        coralB.position = CGPoint(x: 373, y: 182)
        coralB.zRotation = -0.2
        backgroundLayer.addChild(coralB)
        let star = SK.circle(radius: 6, color: SK.color(0xF19122))
        star.position = CGPoint(x: 300, y: 164)
        backgroundLayer.addChild(star)
    }

    private func buildImageBackground(_ image: UIImage) {
        let sceneSize = GameScene.designSize
        let sprite = SKSpriteNode(texture: SKTexture(image: image))
        let scale = max(sceneSize.width / image.size.width, sceneSize.height / image.size.height)
        sprite.size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        sprite.position = CGPoint(x: sceneSize.width / 2, y: sceneSize.height / 2)
        backgroundLayer.addChild(sprite)

        // Soft navy veil keeps white zone titles and HUD text readable over the illustrated backdrop.
        let veil = SK.rect(size: sceneSize, color: SK.color(0x0B2B4C, alpha: 0.18))
        veil.position = CGPoint(x: sceneSize.width / 2, y: sceneSize.height / 2)
        backgroundLayer.addChild(veil)
    }

    // MARK: - Playfield

    func rebuild() {
        draggingNode = nil
        draggingID = nil
        draggingCreatureID = nil
        lastUpdateTime = 0
        playLayer.removeAllChildren()
        fxLayer.removeAllChildren()
        itemNodes.removeAll()
        creatureNodes.removeAll()
        zonePanels.removeAll()
        zoneTitles.removeAll()
        binNodes.removeAll()
        binPips.removeAll()
        binHitRects.removeAll()
        purifiedZones.removeAll()
        shipNode = nil
        shipCountdown = nil
        otterNode = nil
        buildPlayfield()
    }

    func setSkin(_ skin: OtterSkin) {
        guard self.skin != skin else { return }
        self.skin = skin
        otterNode?.removeFromParent()
        otterNode = nil
        guard playLayer.parent != nil else { return }
        buildOtter()
    }

    private func buildPlayfield() {
        guard let session = session else { return }
        let level = session.level
        let snap = session.snapshot
        let zoneCount = max(1, snap.zoneCount)
        let totalWidth: CGFloat = 390 - 24
        let panelWidth = (totalWidth - panelGap * CGFloat(zoneCount - 1)) / CGFloat(zoneCount)

        for zone in 0..<zoneCount {
            let x = 12 + CGFloat(zone) * (panelWidth + panelGap) + panelWidth / 2
            let panel = SKShapeNode(rectOf: CGSize(width: panelWidth, height: panelHeight), cornerRadius: 18)
            panel.position = CGPoint(x: x, y: panelCenterY)
            panel.fillColor = UIColor.white.withAlphaComponent(0.08)
            panel.strokeColor = UIColor.white.withAlphaComponent(0.22)
            panel.lineWidth = 1.5
            panel.zPosition = -2
            panel.name = "zone-\(zone)"
            playLayer.addChild(panel)
            zonePanels[zone] = panel

            let title = SK.label("", size: 12, color: SK.color(0xFFF6E3, alpha: 0.9), weight: "Semibold")
            title.position = CGPoint(x: x, y: panelCenterY + panelHeight / 2 - 15)
            title.zPosition = -1
            playLayer.addChild(title)
            zoneTitles[zone] = title
        }

        var counters: [Int: Int] = [:]
        for item in session.engine.items {
            let zone = item.zone
            let slot = counters[zone, default: 0]
            counters[zone] = slot + 1
            let clampedZone = min(max(0, zone), zoneCount - 1)
            let panelX = 12 + CGFloat(clampedZone) * (panelWidth + panelGap) + panelWidth / 2
            let column = slot % 2
            let row = slot / 2
            let dx: CGFloat = (column == 0 ? -1 : 1) * panelWidth * 0.23
            let y = gridTopY - CGFloat(row) * gridRowStep
            let node = makeItemNode(kind: item.kind)
            node.position = CGPoint(x: panelX + dx, y: y)
            node.name = "item-\(item.id.uuidString)"
            playLayer.addChild(node)
            itemNodes[item.id] = node
        }

        for (i, creature) in session.engine.creatures.enumerated() {
            let node = makeCreatureNode(kind: creature.kind)
            let x = min(284, 56 + CGFloat(i) * 60)
            let y = 198 + CGFloat(i % 2) * 14
            node.position = CGPoint(x: x, y: y)
            node.name = "creature-\(creature.id.uuidString)"
            playLayer.addChild(node)
            creatureNodes[creature.id] = node
        }

        buildBins(capacity: max(1, level.binCapacity))
        buildShip()
        buildOtter()
        syncBins()
    }

    private func makeItemNode(kind: TrashKind) -> SKNode {
        let container = SKNode()
        let shadow = SK.rect(size: CGSize(width: tileSize, height: tileSize), radius: 14, color: SK.color(0x0B2B4C, alpha: 0.28))
        shadow.position = CGPoint(x: 0, y: -3)
        container.addChild(shadow)
        let tile = SK.rect(size: CGSize(width: tileSize, height: tileSize), radius: 14, color: SK.color(0xFFF6E3))
        container.addChild(tile)
        container.addChild(BlockArt.trashGlyph(kind: kind))
        return container
    }

    private func makeCreatureNode(kind: CreatureKind) -> SKNode {
        let container = SKNode()
        let shadow = SK.ellipse(size: CGSize(width: 36, height: 10), color: SK.color(0x2B2118, alpha: 0.18))
        shadow.position = CGPoint(x: 0, y: -13)
        container.addChild(shadow)
        let glyph = BlockArt.creatureGlyph(kind: kind)
        glyph.setScale(1.2)
        container.addChild(glyph)
        return container
    }

    private func buildBins(capacity: Int) {
        for kind in BinKind.allCases {
            let x = binCenterX(kind)
            let container = SKNode()
            container.position = CGPoint(x: x, y: binY)
            container.name = "bin-\(kind.rawValue)"

            let main: UIColor
            let shade: UIColor
            switch kind {
            case .plastic:
                main = SK.color(0x005FB6)
                shade = SK.color(0x024077)
            case .metal:
                main = SK.color(0xD39608)
                shade = SK.color(0x9D6E01)
            case .net:
                main = SK.color(0x346B31)
                shade = SK.color(0x0F4825)
            }

            let body = SK.rect(size: CGSize(width: 90, height: 96), radius: 14, color: main)
            container.addChild(body)

            let opening = SK.rect(size: CGSize(width: 66, height: 22), radius: 11, color: SK.color(0x0B2B4C, alpha: 0.85))
            opening.position = CGPoint(x: 0, y: 32)
            container.addChild(opening)

            let glyph = BlockArt.binGlyph(kind: kind)
            glyph.position = CGPoint(x: 0, y: 2)
            container.addChild(glyph)

            let label = SK.label(kind.name, size: 15, color: SK.color(0xFFF6E3), weight: "Semibold")
            label.position = CGPoint(x: 0, y: -22)
            container.addChild(label)

            let base = SK.rect(size: CGSize(width: 84, height: 14), radius: 7, color: shade)
            base.position = CGPoint(x: 0, y: -38)
            container.addChild(base)

            var pips: [SKShapeNode] = []
            for i in 0..<capacity {
                let pip = SK.rect(size: CGSize(width: 16, height: 8), radius: 4, color: UIColor.white.withAlphaComponent(0.3))
                let offset = (CGFloat(i) - CGFloat(capacity - 1) / 2) * 20
                pip.position = CGPoint(x: offset, y: 60)
                container.addChild(pip)
                pips.append(pip)
            }
            binPips[kind] = pips
            playLayer.addChild(container)
            binNodes[kind] = container
            binHitRects[kind] = CGRect(x: x - 48, y: 22, width: 96, height: 132)
        }
    }

    private func buildShip() {
        let ship = SKNode()
        ship.position = CGPoint(x: 350, y: 592)
        let hull = SK.poly(
            [CGPoint(x: -26, y: 6), CGPoint(x: 26, y: 6), CGPoint(x: 16, y: -10), CGPoint(x: -16, y: -10)],
            color: SK.color(0xF2E7E5)
        )
        ship.addChild(hull)
        let hullShade = SK.poly(
            [CGPoint(x: 2, y: 6), CGPoint(x: 26, y: 6), CGPoint(x: 16, y: -10), CGPoint(x: 0, y: -10)],
            color: SK.color(0xE7D8D7)
        )
        ship.addChild(hullShade)
        let cabin = SK.rect(size: CGSize(width: 18, height: 12), radius: 3, color: SK.color(0xD94730))
        cabin.position = CGPoint(x: -2, y: 14)
        ship.addChild(cabin)
        let funnel = SK.rect(size: CGSize(width: 8, height: 10), radius: 2, color: SK.color(0x0B2B4C))
        funnel.position = CGPoint(x: -2, y: 24)
        ship.addChild(funnel)
        playLayer.addChild(ship)
        shipNode = ship

        let chip = SKNode()
        chip.position = CGPoint(x: 300, y: 592)
        let chipBg = SK.rect(size: CGSize(width: 54, height: 26), radius: 13, color: SK.color(0x0B2B4C, alpha: 0.75))
        chip.addChild(chipBg)
        let label = SK.label("16s", size: 14, color: SK.color(0xFFF6E3), weight: "Semibold")
        chip.addChild(label)
        playLayer.addChild(chip)
        shipCountdown = label

        for i in 0..<6 {
            let dash = SK.rect(size: CGSize(width: 14, height: 4), radius: 2, color: UIColor.white.withAlphaComponent(0.55))
            dash.position = CGPoint(x: 130 + CGFloat(i) * 24, y: 592)
            playLayer.addChild(dash)
        }
    }

    private func buildOtter() {
        let otter = BlockArt.otter(height: 108, skin: skin)
        otter.position = CGPoint(x: 340, y: 154)
        otter.zPosition = 5
        otter.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.moveBy(x: 0, y: 3, duration: 0.9),
            SKAction.moveBy(x: 0, y: -3, duration: 0.9)
        ])), withKey: "idle")
        playLayer.addChild(otter)
        otterNode = otter
    }

    // MARK: - Sync from snapshot

    /// Endless mode refills purified zones mid-round; create nodes for any item or creature the engine added since the last sync.
    private func syncSpawnedEntities() {
        guard let session = session else { return }
        let zoneCount = max(1, session.snapshot.zoneCount)
        let totalWidth: CGFloat = 390 - 24
        let panelWidth = (totalWidth - panelGap * CGFloat(zoneCount - 1)) / CGFloat(zoneCount)

        var counters: [Int: Int] = [:]
        for item in session.engine.items {
            let zone = item.zone
            let slot = counters[zone, default: 0]
            counters[zone] = slot + 1
            guard itemNodes[item.id] == nil else { continue }
            let clampedZone = min(max(0, zone), zoneCount - 1)
            let panelX = 12 + CGFloat(clampedZone) * (panelWidth + panelGap) + panelWidth / 2
            let column = slot % 2
            let row = slot / 2
            let dx: CGFloat = (column == 0 ? -1 : 1) * panelWidth * 0.23
            let y = gridTopY - CGFloat(row) * gridRowStep
            let node = makeItemNode(kind: item.kind)
            node.position = CGPoint(x: panelX + dx, y: y)
            node.name = "item-\(item.id.uuidString)"
            node.setScale(0.2)
            node.run(SKAction.scale(to: 1.0, duration: 0.18))
            playLayer.addChild(node)
            itemNodes[item.id] = node
        }

        for (index, creature) in session.engine.creatures.enumerated() where creatureNodes[creature.id] == nil {
            let node = makeCreatureNode(kind: creature.kind)
            let x = min(284, 56 + CGFloat(index) * 60)
            let y = 198 + CGFloat(index % 2) * 14
            node.position = CGPoint(x: x, y: y)
            node.name = "creature-\(creature.id.uuidString)"
            node.setScale(0.2)
            node.run(SKAction.scale(to: 1.0, duration: 0.18))
            playLayer.addChild(node)
            creatureNodes[creature.id] = node
        }
    }

    private func syncBins() {
        guard let snap = session?.snapshot else { return }
        updateBinPips(counts: snap.binCounts, capacity: snap.binCapacity)
        updateZoneTitles(remaining: snap.zoneRemaining)
        updateShipCountdown(snap.shipTenths)
    }

    private func updateBinPips(counts: [Int], capacity: Int) {
        for (index, kind) in BinKind.allCases.enumerated() {
            let count = index < counts.count ? counts[index] : 0
            let isFull = count >= capacity
            guard let pips = binPips[kind] else { continue }
            for (i, pip) in pips.enumerated() {
                if i < count {
                    pip.fillColor = SK.color(isFull ? 0xF3AF19 : 0xFFF6E3)
                } else {
                    pip.fillColor = UIColor.white.withAlphaComponent(0.3)
                }
            }
        }
    }

    private func updateZoneTitles(remaining: [Int]) {
        let letters = ["A", "B", "C", "D"]
        for (zone, label) in zoneTitles {
            let count = zone < remaining.count ? remaining[zone] : 0
            let letter = letters[min(max(0, zone), letters.count - 1)]
            if count == 0 {
                label.text = L10n.t("\(letter) 区 · 已净化", "Zone \(letter) · Clean")
                label.fontColor = SK.color(0x8CC63F)
            } else {
                label.text = L10n.t("\(letter) 区 · 剩 \(count)", "Zone \(letter) · \(count) left")
                label.fontColor = SK.color(0xFFF6E3, alpha: 0.9)
                if purifiedZones.remove(zone) != nil, let panel = zonePanels[zone] {
                    panel.fillColor = UIColor.white.withAlphaComponent(0.08)
                    panel.strokeColor = UIColor.white.withAlphaComponent(0.22)
                }
            }
        }
    }

    private func updateShipCountdown(_ tenths: Int) {
        let seconds = max(1, (tenths + 9) / 10)
        shipCountdown?.text = "\(seconds)s"
        shipCountdown?.fontColor = seconds <= 3 ? SK.color(0xF3AF19) : SK.color(0xFFF6E3)
    }

    private func binCenterX(_ bin: BinKind) -> CGFloat {
        switch bin {
        case .plastic: return 55
        case .metal: return 153
        case .net: return 251
        }
    }

    private func bin(under point: CGPoint) -> BinKind? {
        for kind in BinKind.allCases {
            if let rect = binHitRects[kind], rect.contains(point) {
                return kind
            }
        }
        return nil
    }

    // MARK: - Touch / drag

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let session = session else { return }
        guard session.snapshot.phase == .playing, draggingNode == nil else { return }
        let point = touch.location(in: self)
        guard let target = touchedTarget(at: point) else { return }
        draggingNode = target.node
        dragOrigin = target.node.position
        draggingID = target.isCreature ? nil : target.id
        draggingCreatureID = target.isCreature ? target.id : nil
        target.node.removeAction(forKey: "idle")
        target.node.zPosition = 60
        SoundEngine.shared.play(.tap)
        Haptics.impact(.light)
        let liftScale: CGFloat = target.isCreature ? 1.3 : 1.14
        target.node.run(SKAction.group([
            SKAction.scale(to: liftScale, duration: 0.08),
            SKAction.move(to: CGPoint(x: point.x, y: point.y + 26), duration: 0.06)
        ]))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let node = draggingNode else { return }
        let point = touch.location(in: self)
        node.position = CGPoint(x: point.x, y: point.y + 26)
        highlightBin(under: point)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let node = draggingNode else { return }
        finishDrag(node: node, at: touch.location(in: self))
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let node = draggingNode else { return }
        cancelDrag(node: node)
    }

    private func touchedTarget(at point: CGPoint) -> (node: SKNode, id: UUID, isCreature: Bool)? {
        for hit in nodes(at: point) {
            var current: SKNode? = hit
            while let node = current {
                if let name = node.name {
                    if name.hasPrefix("item-"),
                       let id = UUID(uuidString: String(name.dropFirst(5))),
                       let itemNode = itemNodes[id] {
                        return (itemNode, id, false)
                    }
                    if name.hasPrefix("creature-"),
                       let id = UUID(uuidString: String(name.dropFirst(9))),
                       let creatureNode = creatureNodes[id] {
                        return (creatureNode, id, true)
                    }
                }
                current = node.parent
            }
        }
        return nil
    }

    private func finishDrag(node: SKNode, at point: CGPoint) {
        let itemID = draggingID
        let creatureID = draggingCreatureID
        let origin = dragOrigin
        draggingNode = nil
        draggingID = nil
        draggingCreatureID = nil
        clearBinHighlight()
        node.zPosition = 0

        guard let targetBin = bin(under: point) else {
            returnToOrigin(node: node, origin: origin, scale: 1.0)
            return
        }
        guard let session = session else {
            returnToOrigin(node: node, origin: origin, scale: 1.0)
            return
        }
        if let itemID = itemID {
            session.drop(itemID: itemID, into: targetBin)
        } else if let creatureID = creatureID {
            session.dropCreature(id: creatureID, into: targetBin)
        }
    }

    private func cancelDrag(node: SKNode) {
        let origin = dragOrigin
        draggingNode = nil
        draggingID = nil
        draggingCreatureID = nil
        clearBinHighlight()
        node.zPosition = 0
        returnToOrigin(node: node, origin: origin, scale: 1.0)
    }

    private func returnToOrigin(node: SKNode, origin: CGPoint, scale: CGFloat) {
        node.removeAllActions()
        node.run(SKAction.group([
            SKAction.move(to: origin, duration: 0.18),
            SKAction.scale(to: scale, duration: 0.18)
        ]))
    }

    private func highlightBin(under point: CGPoint) {
        let hovered = bin(under: point)
        for kind in BinKind.allCases {
            guard let node = binNodes[kind] else { continue }
            let target: CGFloat = (kind == hovered) ? 1.08 : 1.0
            if abs(node.xScale - target) > 0.001 {
                node.removeAction(forKey: "hover")
                node.run(SKAction.scale(to: target, duration: 0.08), withKey: "hover")
            }
        }
    }

    private func clearBinHighlight() {
        for kind in BinKind.allCases {
            binNodes[kind]?.removeAction(forKey: "hover")
            binNodes[kind]?.setScale(1.0)
        }
    }

    // MARK: - Events -> animations

    func handle(events: [GameEvent]) {
        syncSpawnedEntities()
        syncBins()
        for event in events {
            switch event {
            case .correct(let itemID, let bin, let gain, let combo, let multiplier):
                animateCorrect(itemID: itemID, bin: bin, gain: gain, multiplier: multiplier)
                SoundEngine.shared.play(.correct, combo: combo)
                Haptics.impact(.light)
            case .wrongBin(let itemID, _):
                animateReturn(itemID: itemID, text: "-3s", color: SK.color(0xD94730))
                SoundEngine.shared.play(.wrongBin)
                Haptics.notify(.error)
            case .binFull(let bin):
                shakeBin(bin)
                SoundEngine.shared.play(.binFull)
                Haptics.impact(.rigid)
            case .zoneCleared(let zone, let bonus):
                purifyZone(zone: zone, bonus: bonus)
                SoundEngine.shared.play(.zoneCleared)
                Haptics.impact(.medium)
            case .shipArrived(let shipped, let bonus, _):
                animateShip(shipped: shipped, bonus: bonus)
                if shipped > 0 {
                    SoundEngine.shared.play(.shipArrived)
                    Haptics.impact(.soft)
                }
            case .ecoHarm(let creatureID, _):
                animateCreatureHarm(creatureID: creatureID)
                SoundEngine.shared.play(.ecoHarm)
                Haptics.notify(.error)
            case .comboReset:
                break
            case .netSkill(let targets):
                animateNetSkill(targets: targets)
                SoundEngine.shared.play(.netSkill)
                Haptics.impact(.heavy)
            case .won:
                celebrate()
                SoundEngine.shared.play(.win)
                Haptics.notify(.success)
            case .lost:
                otterNode?.removeAction(forKey: "idle")
                otterNode?.run(SKAction.rotate(byAngle: -0.12, duration: 0.3))
                SoundEngine.shared.play(.lose)
                Haptics.notify(.error)
            }
        }
    }

    private func animateCorrect(itemID: UUID, bin: BinKind, gain: Int, multiplier: Int) {
        guard let node = itemNodes[itemID] else { return }
        itemNodes[itemID] = nil
        let x = binCenterX(bin)
        let target = CGPoint(x: x, y: 122)
        let move = SKAction.move(to: target, duration: 0.16)
        move.timingMode = .easeIn
        let shrink = SKAction.scale(to: 0.25, duration: 0.16)
        node.run(SKAction.sequence([SKAction.group([move, shrink]), SKAction.removeFromParent()]))
        let text = multiplier > 1 ? "+\(gain) ×\(multiplier)" : "+\(gain)"
        floatText(text, at: CGPoint(x: x, y: 160), color: SK.color(0xFFF6E3))
        confetti(at: CGPoint(x: x, y: 142), count: 4)
        pulse(binNodes[bin])
    }

    private func animateNetSkill(targets: [NetTarget]) {
        for target in targets {
            itemNodes[target.itemID]?.run(SKAction.sequence([
                SKAction.scale(to: 1.28, duration: 0.08),
                SKAction.scale(to: 1.0, duration: 0.08)
            ]))
        }
        floatText(L10n.t("渔网发动！", "Net skill!"), at: CGPoint(x: 195, y: 580), color: SK.color(0x8CC63F))
    }

    private func animateReturn(itemID: UUID, text: String, color: UIColor) {
        guard let node = itemNodes[itemID] else { return }
        let origin = dragOrigin
        node.removeAllActions()
        node.zPosition = 60
        node.run(SKAction.sequence([
            SKAction.group([SKAction.move(to: origin, duration: 0.2), SKAction.scale(to: 1.0, duration: 0.2)]),
            SKAction.run { node.zPosition = 0 }
        ]))
        floatText(text, at: CGPoint(x: origin.x, y: origin.y + 36), color: color)
    }

    private func animateCreatureHarm(creatureID: UUID) {
        guard let node = creatureNodes[creatureID] else { return }
        let origin = dragOrigin
        node.removeAllActions()
        node.zPosition = 60
        let back = SKAction.group([SKAction.move(to: origin, duration: 0.2), SKAction.scale(to: 1.0, duration: 0.2)])
        let shake = SKAction.sequence([
            SKAction.rotate(byAngle: 0.2, duration: 0.06),
            SKAction.rotate(byAngle: -0.4, duration: 0.1),
            SKAction.rotate(byAngle: 0.2, duration: 0.06)
        ])
        let leave = SKAction.group([
            SKAction.fadeOut(withDuration: 0.22),
            SKAction.moveBy(x: 0, y: 24, duration: 0.22)
        ])
        node.run(SKAction.sequence([
            back,
            SKAction.run { node.zPosition = 0 },
            shake,
            leave,
            SKAction.run { [weak self] in self?.creatureNodes[creatureID] = nil },
            SKAction.removeFromParent()
        ]))
        floatText(L10n.t("生态 -10", "Eco -10"), at: CGPoint(x: origin.x, y: origin.y + 36), color: SK.color(0xD94730))
    }

    private func shakeBin(_ bin: BinKind) {
        guard let node = binNodes[bin] else { return }
        node.removeAction(forKey: "shake")
        let shake = SKAction.sequence([
            SKAction.moveBy(x: 5, y: 0, duration: 0.04),
            SKAction.moveBy(x: -10, y: 0, duration: 0.08),
            SKAction.moveBy(x: 5, y: 0, duration: 0.04)
        ])
        node.run(shake, withKey: "shake")
        floatText(L10n.t("桶满啦", "Bin full"), at: CGPoint(x: node.position.x, y: 172), color: SK.color(0xF3AF19))
    }

    private func purifyZone(zone: Int, bonus: Int) {
        guard let panel = zonePanels[zone] else { return }
        purifiedZones.insert(zone)
        panel.fillColor = SK.color(0x8CC63F, alpha: 0.24)
        panel.strokeColor = SK.color(0x8CC63F, alpha: 0.85)
        panel.removeAction(forKey: "pulse")
        panel.run(SKAction.sequence([
            SKAction.scale(to: 1.05, duration: 0.12),
            SKAction.scale(to: 1.0, duration: 0.16)
        ]), withKey: "pulse")
        let point = CGPoint(x: panel.position.x, y: panelCenterY + 108)
        floatText(L10n.t("净化 +\(bonus)", "Clean +\(bonus)"), at: point, color: SK.color(0xCED461))
        confetti(at: point, count: 6)
    }

    private func animateShip(shipped: Int, bonus: Int) {
        guard let ship = shipNode else { return }
        ship.removeAllActions()
        ship.run(SKAction.sequence([
            SKAction.scale(to: 1.12, duration: 0.12),
            SKAction.scale(to: 1.0, duration: 0.16)
        ]))
        if shipped > 0 {
            floatText(L10n.t("回收 +\(bonus)", "Recycled +\(bonus)"), at: CGPoint(x: 316, y: 628), color: SK.color(0xF3AF19))
            pulse(binNodes[.plastic])
            pulse(binNodes[.metal])
            pulse(binNodes[.net])
        }
    }

    private func celebrate() {
        if let otter = otterNode {
            otter.removeAction(forKey: "idle")
            let up = SKAction.moveBy(x: 0, y: 22, duration: 0.18)
            up.timingMode = .easeOut
            let down = SKAction.moveBy(x: 0, y: -22, duration: 0.18)
            down.timingMode = .easeIn
            otter.run(SKAction.sequence([up, down, up, down]))
        }
        for i in 0..<3 {
            confetti(at: CGPoint(x: 80 + CGFloat(i) * 115, y: 520), count: 6)
        }
    }

    private func pulse(_ node: SKNode?) {
        node?.run(SKAction.sequence([
            SKAction.scale(to: 1.06, duration: 0.07),
            SKAction.scale(to: 1.0, duration: 0.09)
        ]))
    }

    private func floatText(_ text: String, at point: CGPoint, color: UIColor) {
        let label = SK.label(text, size: 17, color: color, weight: "Semibold")
        label.position = point
        label.zPosition = 5
        fxLayer.addChild(label)
        label.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 34, duration: 0.65),
                SKAction.fadeOut(withDuration: 0.65)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    private func confetti(at point: CGPoint, count: Int) {
        let colors: [UIColor] = [
            SK.color(0x8CC63F), SK.color(0xF3AF19), SK.color(0xFFF6E3), SK.color(0xDF7169), SK.color(0x00A1D4)
        ]
        for i in 0..<max(1, count) {
            let piece = SK.rect(size: CGSize(width: 6, height: 6), radius: 1.5, color: colors[i % colors.count])
            piece.position = point
            fxLayer.addChild(piece)
            let angle = CGFloat(i) / CGFloat(max(1, count)) * .pi + 0.3
            let direction: CGFloat = i % 2 == 0 ? 1 : -1
            let dx = cos(angle) * 46 * direction
            let dy = 30 + CGFloat(i % 3) * 12
            let up = SKAction.moveBy(x: dx, y: dy, duration: 0.3)
            up.timingMode = .easeOut
            let down = SKAction.moveBy(x: dx * 0.4, y: -72, duration: 0.45)
            down.timingMode = .easeIn
            piece.run(SKAction.sequence([up, down, SKAction.removeFromParent()]))
        }
    }
}
