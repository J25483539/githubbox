import SwiftUI

@main
struct OtterlyCleanApp: App {
    @StateObject private var save = SaveStore()
    @StateObject private var store = StoreManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(save)
                .environmentObject(store)
                .preferredColorScheme(.light)
                .task {
                    await store.load()
                }
        }
    }
}
