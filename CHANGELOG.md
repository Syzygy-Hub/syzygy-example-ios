# Changelog

All notable changes to `syzygy-example-ios` are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.5.7] - 2026-12-30

Requires the Syzygy 3.5.7 libraries. The app now starts from the Base 3.5.7 skeleton.

### Added
- Demo mode, on by default in debug and release builds: a backend inside the app, a badge on every screen, and a switch in Settings
- Home greets the user from `GET /me`; Activity lists `GET /items` page by page
- Assistant: a chat with a streamed reply, stop, retry, and a tool that changes the theme
- AI Settings: Demo, OpenAI-style, Claude or Custom, with the key in the Keychain
- Appearance (System, Light, Dark), kept across restarts
- Showcase: every public feature of the five libraries, with a gallery of every UI component
- `showcase-coverage.json`: the files shared with Base, and the public names that are not shown, with reasons
- Tests that open every showcase entry and use its first control

### Changed
- **Breaking:** the Features screen is now Showcase > Together
- **Breaking:** the demo account works in release builds too, and only while Demo mode is on
- **Breaking:** release builds accept only an `https` server address; debug builds also accept `http` to `localhost` or `127.0.0.1`
- Tokens are sent over `https` only, in debug builds too: at refresh and at sign-out
- Signing out clears the user, the activity list, the chat and what the showcase saved
- The Theme card changes its own preview panel; the look of the app is set in Settings

### Removed
- **Breaking:** `AuthMode`, `DemoAuthTransport` and `ThemeSettings`

## [3.5.0] - 2026-12-26

The app is now the Syzygy Base 3.5.0 app plus a Features screen.

### Added
- Real sign-in through Services: login, refresh and logout endpoints, Keychain storage, session restore
- Settings screen, crash-reporting hook, dev and prod configuration, app icons
- Features screen: networking with error and retry, one token refresh for concurrent requests, Core events and state, streaming with cancel, and system, light, dark and custom themes
- Unit tests for authentication, the DI container and the demo logic

### Changed
- **Breaking:** Syzygy libraries at exactly 3.5.0
- **Breaking:** iOS 17.0 is the minimum (was 26.5)
- **Breaking:** the demo account is now `demo@syzygy.dev` / `demo1234`
- **Breaking:** the demo login is in debug builds only; a release build with no server set refuses to sign in
- **Breaking:** the demo session is now kept in the Keychain and restored at launch (was in memory only)
- **Breaking:** `AppDependencies.container` is replaced by the async `makeContainer()`
- **Breaking:** no default server; set `apiBaseURL` in `AppConfig`

### Removed
- **Breaking:** `useDemoLogin`, `DemoAuthRepository`, `OfflineLLMProvider`, the mock auth types, app colour and font tokens, extensions and setup stubs
- UI test target
- Personal signing team ID

## [3.0.0] - 2026-10-18

### Added
- Release workflow `.github/workflows/release.yml` from the Hub's app release template. It fires on strict bare-semver tags and calls `app-release.yml@main`.
- Library compatibility table in the README.
- The demo login is documented as shipping in all build types, including release builds.

### Changed
- CI caller aligned with the Hub's iOS app CI template. Triggers are push-only with tags excluded, matching the libraries. Xcode version is left to the runner default because no installed Xcode path could be confirmed for the iOS 26.5 target.
- README rewritten to the v3.0.0 facts. The one-time rename steps are removed.
- `MARKETING_VERSION` set to 3.0.0. `CURRENT_PROJECT_VERSION` stays at 1.

## [1.0.0] - 2026-10-16

### Added
- Home screen showing the signed-in state and user, with buttons to open Features and to log out
- Features screen demonstrating each layer with public APIs and no keys: Foundation (`SyzygyID`), Core (`ConfigRegistry`, `FeatureFlag`), Services (`UserDefaultsStorageProvider`, `StorageServiceError`), AI (`LLMProvider` with an offline provider written in the app) and UI (`PrimaryButton`, `CardView`, `ProgressBar`)
- Offline `LLMProvider` implementation in the app (`OfflineLLMProvider`)

### Changed
- Syzygy packages pinned to exactly 3.0.0 (Foundation, Core, Services, AI, UI)
- App renamed from SyzygyBase to Syzygy Example (bundle ID `com.syzygyhub.example`, project `SyzygyExample`)

