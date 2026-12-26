[![iOS](https://img.shields.io/badge/iOS-Swift-7F77DD?style=flat)](https://developer.apple.com/ios/) [![Swift](https://img.shields.io/badge/Swift-6.0-1D9E75?logo=swift&logoColor=white&style=flat)](https://swift.org) [![CI](https://img.shields.io/github/actions/workflow/status/Syzygy-Hub/syzygy-example-ios/ci.yml?label=ci&style=flat)](https://github.com/Syzygy-Hub/syzygy-example-ios/actions/workflows/ci.yml) [![Version](https://img.shields.io/badge/version-3.5.0-D85A30?style=flat)](https://github.com/Syzygy-Hub/syzygy-example-ios/releases) [![License](https://img.shields.io/badge/License-MIT-green?style=flat)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-dark-1200.png">
  <img src="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-light-1200.png" alt="Syzygy" width="600">
</picture>

# syzygy-example-ios

The [Syzygy Base](https://github.com/Syzygy-Hub/syzygy-base-ios) 3.5.0 app, with real sign-in, plus a Features screen that shows the libraries at work.

> This is an example application. It is **not published** to any package registry. Its only release artefact is a GitHub Release.

## Purpose

This example shows how to compose the Syzygy layers in a SwiftUI app: one DI container, sign-in with session restore, and one card per library feature. Everything on the Features screen works offline, with no keys.

## Layers demonstrated

| Layer | Where it is shown |
|---|---|
| Foundation | Network, token and storage contracts used by sign-in and the demos |
| Core | `Container`, `EventBus` (Events card), `StateStore` (State card) |
| Services | `SyzygyAuthProvider`, `AuthenticatedNetworkClient`, `URLSessionNetworkClient` (sign-in, Networking and Token refresh cards) |
| AI | `OpenAICompatibleProvider` streaming through a fake `AITransport` (Streaming card) |
| UI | Every screen, and light, dark and custom themes (Theme card) |
| Base | The app itself: composition root, navigation and auth |

## Features screen

Sign in, then open **Features** on Home.

- **Networking:** a successful request, and one that fails with a clean message and succeeds on **Retry**.
- **Token refresh:** expire the access token, send 5 requests at once and see that one refresh served them all. It has its own demo session; your sign-in is not touched.
- **Events:** publish on the Core event bus and see what the subscriber received.
- **State:** a counter driven by a Core state store.
- **Streaming:** a reply that arrives word by word, with **Cancel**.
- **Theme:** System, Light, Dark, or the custom Ocean light and dark pair. The choice lasts until the app is closed.

The demo logic is in `SyzygyExample/Features/Showcase`. Its server is inside the app, so nothing is sent over the network.

## Demo login

A debug build with no server set runs in demo mode (the login screen says so):

| Field | Value |
|---|---|
| Email | `demo@syzygy.dev` |
| Password | `demo1234` |

These are demo values only, not secrets. The demo server is compiled into debug builds only. A release build with no server set refuses to sign in with "API base URL not configured."

## Use your own server

Set `apiBaseURL` in `SyzygyExample/App/AppConfig.swift`. The endpoints are described in the [Base README](https://github.com/Syzygy-Hub/syzygy-base-ios#use-your-own-server).

## Requirements

- iOS 17.0+
- Xcode 16.0+ (Swift 6)

## How to run

1. Clone the repository:
   ```sh
   git clone https://github.com/Syzygy-Hub/syzygy-example-ios.git
   cd syzygy-example-ios
   ```
2. Open `SyzygyExample.xcodeproj` in Xcode. The five Syzygy packages are referenced at exactly 3.5.0.
3. Run the `SyzygyExample` scheme on an iOS Simulator.
4. Run the unit tests:
   ```sh
   xcodebuild -project SyzygyExample.xcodeproj -scheme SyzygyExample -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
   ```

## Library compatibility

This release is built against Syzygy 3.5.0. The five layers are pinned to exactly 3.5.0 in `SyzygyExample.xcodeproj`. The `depends_on` constraints in `syzygy.yml` are `>=3.5.0`. The compatibility table is in [example-apps-standard.md](https://github.com/Syzygy-Hub/.github/blob/main/engineering/standards/example-apps-standard.md#4-compatibility-table).

| Example release | Foundation | Core | Services | AI | UI | Status |
|---|---|---|---|---|---|---|
| 3.5.0 | 3.5.0 | 3.5.0 | 3.5.0 | 3.5.0 | 3.5.0 | Current |
| 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | Previous release |
| 1.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | Earlier release |

## Versioning and release

This example versions independently of the Syzygy libraries. Releases are tagged with bare strict semver, for example `3.5.0`, with no `v` prefix. The release workflow creates a GitHub Release from the matching CHANGELOG section. Nothing is published to a registry.

## Contributing

Follow the [Syzygy contribution guide](https://github.com/Syzygy-Hub/.github/blob/main/CONTRIBUTING.md). Open a pull request against `main`.

## Security

Report security issues through the [Syzygy security policy](https://github.com/Syzygy-Hub/.github/blob/main/SECURITY.md).

## License

MIT. Copyright (c) 2026 [Ayush Kumar Sethi](https://github.com/aks5686). See [LICENSE](LICENSE).
