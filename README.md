# Slopcord for iOS

Native SwiftUI (iOS 18+) mobile client and `SlopcordKit` library for [Slopcord](https://woof.rip/slopwife/slopcord-rust).

## Features

- **Discord OAuth2 PKCE SSO** via `ASWebAuthenticationSession` (`slopcord://auth/callback`) with Keychain credential storage
- **Apple HIG SwiftUI interface** (`TabView`, `NavigationStack`, inset grouped lists, `.searchable`, `.refreshable`, swipe actions, SF Symbols, Dynamic Type, VoiceOver labels, dark & light mode)
- **Live SSE session streaming** with tool invocation disclosure groups, thinking summaries, live steering, agent/model switching, and stop/interrupt controls
- **Fleet & Host Vitals**, **Usage Stats** (tokens, energy, 14-day pulse), and **Scheduled Tasks** management

## Verification on Linux (Nix)

```sh
nix build
nix flake check
```

Open `Slopcord.xcodeproj` in Xcode 16+ on macOS to run on iOS Simulator or iPhone/iPad.
