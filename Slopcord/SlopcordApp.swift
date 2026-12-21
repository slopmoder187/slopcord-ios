import SlopcordKit
import SwiftUI

@main
struct SlopcordApp: App {
    @State private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            Group {
                if store.initializing {
                    ProgressView("Connecting to Slopcord…")
                } else if store.signedIn {
                    MainTabView()
                        .environment(store)
                } else {
                    SignInView()
                        .environment(store)
                }
            }
            .task {
                await store.restoreSession()
            }
            .onOpenURL { url in
                Task {
                    await store.handleDeepLink(url)
                }
            }
        }
    }
}
