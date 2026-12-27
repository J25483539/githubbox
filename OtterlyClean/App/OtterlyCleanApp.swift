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
                .onAppear {
                    SoundEngine.shared.isMuted = save.data.muted
                }
                .onChange(of: save.data.muted) { newValue in
                    SoundEngine.shared.isMuted = newValue
                }
        }
    }
}
