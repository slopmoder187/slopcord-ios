import SlopcordKit
import SwiftUI

struct MainTabView: View {
    @Environment(AppStore.self) private var store
    @State private var showSettings = false

    var body: some View {
        TabView {
            Tab("Sessions", systemImage: "bubble.left.and.text.bubble.right") {
                SessionsView(showSettings: $showSettings)
            }
            Tab("Fleet", systemImage: "cpu") {
                FleetView(showSettings: $showSettings)
            }
            Tab("Stats", systemImage: "chart.bar.xaxis") {
                StatsView(showSettings: $showSettings)
            }
            Tab("Tasks", systemImage: "clock.badge.checkmark") {
                TasksView(showSettings: $showSettings)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environment(store)
        }
        .overlay(alignment: .top) {
            if let message = store.bannerMessage {
                Text(message)
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
                    .shadow(radius: 6)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: message) {
                        try? await Task.sleep(for: .seconds(2.8))
                        if store.bannerMessage == message {
                            store.bannerMessage = nil
                        }
                    }
            }
        }
        .animation(.snappy, value: store.bannerMessage)
    }
}

struct ProfileToolbarButton: View {
    let user: DiscordUser?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color(red: 0.345, green: 0.396, blue: 0.949))
                    .frame(width: 30, height: 30)
                Text(String((user?.displayName.first ?? "S")).uppercased())
                    .font(.caption.bold())
                    .foregroundStyle(.white)
            }
        }
        .accessibilityLabel("Account and settings")
    }
}
