# slopcord-ios

Native SwiftUI iOS client and `SlopcordKit` SwiftPM library for Slopcord (`https://slopcord.freifick.net`), built following Apple Human Interface Guidelines (iOS 18+) with Discord OAuth2 PKCE SSO (`ASWebAuthenticationSession`).

## Layout

- `SlopcordKit/`: pure Swift 6.0 SwiftPM library (`Models`, `PKCEAuth`, `SlopcordAPI`, `SSEParser`, `SlopcordFormat`) + XCTest suite (`SlopcordKitTests`). Builds and tests on Linux and macOS/iOS.
- `Slopcord/`: native SwiftUI app (Xcode 16 synchronized folder, `Slopcord.xcodeproj` `objectVersion 77`):
  - `Services/`: `KeychainStore` (iOS Keychain), `DiscordAuthCoordinator` (`ASWebAuthenticationSession` with `slopcord://` callback scheme), `AppStore` (`@MainActor @Observable`).
  - `Views/`: `SignInView`, `MainTabView`, `SessionsView`, `SessionDetailView`, `NewSessionSheet`, `FleetView`, `StatsView`, `TasksView`, `SettingsView`.
  - `Info.plist`: registers the `slopcord` URL scheme (`CFBundleURLTypes`).
  - `Assets.xcassets/`: `AccentColor` (`#5865F2`) and 1024×1024 `AppIcon`.

## Commands

- `nix build`: builds `SlopcordKit` and runs `swift test` on Linux.
- `nix flake check`: builds/tests `SlopcordKit`, parses every SwiftUI app file (`swiftc -parse`), runs `swift-format lint --strict`, validates `Info.plist`, and runs `secret-scan`.
- Format: `nix develop -c swift-format format -i --recursive Slopcord SlopcordKit/Package.swift SlopcordKit/Sources SlopcordKit/Tests`
- iOS app bundle compilation requires Xcode on macOS (`open Slopcord.xcodeproj` -> build for Simulator or device). It cannot be compiled into an `.ipa` on Linux; note this honestly when reporting.

## CI & Remotes

- Origin: `https://woof.rip/slopwife/slopcord-ios.git` (public, MIT).
- Hydra CI: `https://hydra.kyouma.net/project/slopcord-ios` (jobset `main`).
