import Foundation
import Combine

final class GameSession: ObservableObject {
    let level: LevelDef
    private(set) var engine: GameEngine
    @Published private(set) var snapshot: GameSnapshot

    var onEvents: (([GameEvent]) -> Void)?
    var onRestart: (() -> Void)?

    init(level: LevelDef) {
        self.level = level
        let content = LevelFactory.makeContent(for: level)
        let engine = GameEngine(level: level, items: content.items, creatures: content.creatures)
        self.engine = engine
        self.snapshot = engine.snapshot()
    }

    func advance(dt: TimeInterval) {
        guard snapshot.phase == .playing, dt > 0 else { return }
        let events = engine.tick(dt: dt)
        publish(events)
    }

    func drop(itemID: UUID, into bin: BinKind) {
        let events = engine.drop(itemID: itemID, into: bin)
        publish(events)
    }

    func dropCreature(id: UUID, into bin: BinKind) {
        let events = engine.dropCreature(id: id, into: bin)
        publish(events)
    }

    func useNet() {
        let events = engine.useNetSkill()
        publish(events)
    }

    func restart() {
        let content = LevelFactory.makeContent(for: level)
        engine = GameEngine(level: level, items: content.items, creatures: content.creatures)
        snapshot = engine.snapshot()
        onRestart?()
    }

    private func publish(_ events: [GameEvent]) {
        let newSnapshot = engine.snapshot()
        if newSnapshot != snapshot {
            snapshot = newSnapshot
        }
        if !events.isEmpty {
            onEvents?(events)
        }
    }
}
