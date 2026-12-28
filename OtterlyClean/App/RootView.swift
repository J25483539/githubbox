import SwiftUI

enum GameRoute: Hashable {
    case map
    case level(LevelDef)
    case codex
    case shop
}

final class Router: ObservableObject {
    @Published var path: [GameRoute]

    init(path: [GameRoute] = []) {
        self.path = path
    }

    func push(_ route: GameRoute) {
        path.append(route)
    }

    func replaceTop(_ route: GameRoute) {
        if path.isEmpty {
            path = [route]
        } else {
            path[path.count - 1] = route
        }
    }

    func pop() {
        if !path.isEmpty {
            path.removeLast()
        }
    }

    func popToRoot() {
        path.removeAll()
    }

    func popToMap() {
        if let index = path.lastIndex(of: .map) {
            path = Array(path.prefix(index + 1))
        } else {
            path = [.map]
        }
    }
}

struct RootView: View {
    @StateObject private var router: Router

    init() {
        _router = StateObject(wrappedValue: Router(path: RootView.autostartPath()))
    }

    /// Debug-only launch hooks used by CI: `-otterlyAutostartLevel L-1-1` (or `L-ENDLESS`) opens a level,
    /// `-otterlyAutostartRoute shop|map|codex` opens a screen, as the initial route.
    /// The path must be set before the first render; mutating it from onAppear stalls the launch screen.
    private static func autostartPath() -> [GameRoute] {
        #if DEBUG
        if let id = UserDefaults.standard.string(forKey: "otterlyAutostartLevel"),
           let level = LevelCatalog.level(id: id) {
            return [.level(level)]
        }
        switch UserDefaults.standard.string(forKey: "otterlyAutostartRoute") {
        case "shop": return [.shop]
        case "map": return [.map]
        case "codex": return [.codex]
        default: break
        }
        #endif
        return []
    }

    var body: some View {
        ZStack {
            HomeView()
            ForEach(router.path.indices, id: \.self) { index in
                routeView(router.path[index])
                    .id(router.path[index])
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .trailing)))
            }
        }
        .animation(.easeInOut(duration: 0.24), value: router.path)
        .environmentObject(router)
        .tint(Palette.navy)
    }

    @ViewBuilder
    private func routeView(_ route: GameRoute) -> some View {
        switch route {
        case .map:
            AreaMapView()
        case .level(let level):
            GameScreenView(level: level)
        case .codex:
            CodexView()
        case .shop:
            ShopView()
        }
    }
}
