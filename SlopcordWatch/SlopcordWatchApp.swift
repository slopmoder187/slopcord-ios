import SlopcordKit
import SwiftUI

@main
struct SlopcordWatchApp: App {
    @State private var store = WatchStore()

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environment(store)
                .task {
                    await store.bootstrap()
                }
        }
    }
}
