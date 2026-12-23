# Slopcord for iOS & Apple Watch

Native SwiftUI iOS 18+ client, watchOS 11+ Apple Watch companion (`SlopcordWatch`), and `SlopcordKit` SwiftPM library for [Slopcord](https://woof.rip/slopwife/slopcord-rust).

## Screenshots

<img src="docs/screenshots/ios-signin.png" alt="Slopcord iOS sign-in screen" width="300" />

## Features

- **Discord OAuth2 PKCE SSO** via `ASWebAuthenticationSession` (`slopcord://auth/callback`) with Keychain credential storage and automatic `WatchConnectivity` sync to Apple Watch
- **Apple HIG SwiftUI interface** (`TabView`, `NavigationStack`, inset grouped lists, `.searchable`, `.refreshable`, swipe actions, SF Symbols, Dynamic Type, VoiceOver labels, dark & light mode)
- **Apple Watch companion (`SlopcordWatch`)** with 16 kHz PCM WAV voice recording & live waveform metering, native `TextFieldLink` dictation, Whisper STT / Edge TTS read-aloud, session steering, and Fleet circular CPU/RAM gauges
- **Live SSE session streaming** with tool invocation disclosure groups, thinking summaries, live steering, agent/model switching, and stop/interrupt controls
- **Fleet & Host Vitals**, **Usage Stats** (tokens, energy, 14-day pulse), and **Scheduled Tasks** management

## Verification on Linux (Nix)

```sh
nix build
nix flake check
```

Open `Slopcord.xcodeproj` in Xcode 16+ on macOS to run on iOS Simulator or iPhone/iPad.
