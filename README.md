# Slopcord for iOS & Apple Watch

Native SwiftUI iOS 18+ client, watchOS 11+ Apple Watch companion (`SlopcordWatch`), and `SlopcordKit` SwiftPM library for [Slopcord](https://woof.rip/slopwife/slopcord-rust).

## Screenshots

### iPhone (`Slopcord`)

| Sessions | Live Session & Steering | Fleet & Host Vitals | Usage Stats |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/ios-sessions.png" alt="Slopcord iOS sessions list" width="210" /> | <img src="docs/screenshots/ios-chat.png" alt="Slopcord iOS live session chat and steering" width="210" /> | <img src="docs/screenshots/ios-fleet.png" alt="Slopcord iOS fleet and host vitals" width="210" /> | <img src="docs/screenshots/ios-stats.png" alt="Slopcord iOS usage stats" width="210" /> |

### Apple Watch (`SlopcordWatch`)

| Voice Input & Goal Mode | Sessions | Fleet Gauges |
| :---: | :---: | :---: |
| <img src="docs/screenshots/watch-voice.png" alt="Slopcord Apple Watch voice input" width="160" /> | <img src="docs/screenshots/watch-sessions.png" alt="Slopcord Apple Watch sessions list" width="160" /> | <img src="docs/screenshots/watch-fleet.png" alt="Slopcord Apple Watch fleet CPU and RAM gauges" width="160" /> |

## Features

- **Discord Sign-In** via bot-verified DM approval (4-digit verification code) or OAuth2 PKCE (`ASWebAuthenticationSession`, `slopcord://auth/callback`) with Keychain credential storage and automatic `WatchConnectivity` sync to Apple Watch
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
