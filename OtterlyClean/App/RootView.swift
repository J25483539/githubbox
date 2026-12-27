import SwiftUI

enum GameRoute: Hashable {
    case map
    case level(LevelDef)
    case codex
    case shop
}

final class Router: ObservableObject {
    @Published var path: [GameRoute] = []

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
    @StateObject private var router = Router()

    var body: some View {
        NavigationStack(path: $router.path) {
            HomeView()
                .navigationDestination(for: GameRoute.self) { route in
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
        .environmentObject(router)
        .tint(Palette.navy)
        .onAppear {
            #if DEBUG
            // Lets CI capture a gameplay screenshot: launch with `-otterlyAutostartLevel L-1-1`.
            if router.path.isEmpty,
               let id = UserDefaults.standard.string(forKey: "otterlyAutostartLevel"),
               let level = LevelCatalog.level(id: id) {
                router.path = [.level(level)]
            }
            #endif
        }
    }
}
