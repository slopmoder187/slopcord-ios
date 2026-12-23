# slopcord-ios

Native SwiftUI iOS client and `SlopcordKit` SwiftPM library for Slopcord (`https://slopcord.freifick.net`), built following Apple Human Interface Guidelines (iOS 18+) with Discord OAuth2 PKCE SSO (`ASWebAuthenticationSession`).

## Layout

- `SlopcordKit/`: pure Swift 6.0 SwiftPM library (`Models`, `PKCEAuth`, `SlopcordAPI`, `SSEParser`, `SlopcordFormat`) + XCTest suite (`SlopcordKitTests`). Builds and tests on Linux and macOS/iOS.
- `Config/`: target Info.plists (`Slopcord-Info.plist` for `slopcord://` URL scheme, `SlopcordWatch-Info.plist` for Watch companion & microphone usage), kept outside synchronized source folders so Xcode does not copy them as bundle resources.
- `Slopcord/`: native SwiftUI app (Xcode 16 synchronized folder, `Slopcord.xcodeproj` `objectVersion 77`):
  - `Services/`: `KeychainStore` (iOS Keychain), `WatchSessionBridge` (`WatchConnectivity` credential sync), `DiscordAuthCoordinator` (`ASWebAuthenticationSession` with `slopcord://` callback scheme), `AppStore` (`@MainActor @Observable`).
  - `Views/`: `SignInView`, `MainTabView`, `SessionsView`, `SessionDetailView`, `NewSessionSheet`, `FleetView`, `StatsView`, `TasksView`, `SettingsView`.
  - `Assets.xcassets/`: adaptive monochrome `AccentColor` (`#18181B` light / `#F4F4F5` dark) and 1024×1024 `AppIcon`.
- `SlopcordWatch/`: native watchOS 11+ Apple Watch companion app (`net.freifick.slopcord.watchkitapp`), embedded inside `Slopcord.app/Watch`:
  - `Services/`: `WatchKeychainStore`, `VoiceRecorder` (16 kHz mono PCM WAV recorder with live metering + TTS audio playback + haptics), `WatchStore` (`WatchConnectivity` Discord SSO sync from iPhone + direct `SlopcordAPI` voice/sessions/fleet control).
  - `Views/`: `WatchRootView` (Voice Task/Goal recording + native `TextFieldLink` dictation, Sessions list & Voice Steer/Read Aloud detail, Fleet circular CPU/RAM gauges).
- `.github/workflows/ios.yml`: macOS Xcode CI building `SlopcordKit` (`swift test`), iOS + embedded watchOS device Release builds, watchOS Simulator build, and iOS Simulator smoke launch + screenshot artifact.

## Commands

- `nix build`: builds `SlopcordKit` and runs `swift test` on Linux.
- `nix flake check`: builds/tests `SlopcordKit`, parses every iOS & watchOS SwiftUI file (`swiftc -parse`), runs `swift-format lint --strict`, validates both `Info.plist` files, and runs `secret-scan`.
- Format: `nix develop -c swift-format format -i --recursive Slopcord SlopcordWatch SlopcordKit/Package.swift SlopcordKit/Sources SlopcordKit/Tests`
- iOS & watchOS Xcode builds are verified in GitHub Actions (`.github/workflows/ios.yml`, `macos-26-intel`).

## CI & Remotes

- Origin: `https://woof.rip/slopwife/slopcord-ios.git` (public, MIT).
- GitHub (for macOS Xcode CI): `https://github.com/slopmoder187/slopcord-ios.git` (`github` remote).
- Hydra CI: `https://hydra.kyouma.net/project/slopcord-ios` (jobset `main`).
