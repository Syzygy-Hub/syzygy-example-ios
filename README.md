[![iOS](https://img.shields.io/badge/iOS-Swift-7F77DD?style=flat)](https://developer.apple.com/ios/) [![Swift](https://img.shields.io/badge/Swift-6.0-1D9E75?logo=swift&logoColor=white&style=flat)](https://swift.org) [![CI](https://img.shields.io/github/actions/workflow/status/Syzygy-Hub/syzygy-example-ios/ci.yml?label=ci&style=flat)](https://github.com/Syzygy-Hub/syzygy-example-ios/actions/workflows/ci.yml) [![Version](https://img.shields.io/badge/version-3.5.7-D85A30?style=flat)](https://github.com/Syzygy-Hub/syzygy-example-ios/releases) [![License](https://img.shields.io/badge/License-MIT-green?style=flat)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-dark-1200.png">
  <img src="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-light-1200.png" alt="Syzygy" width="600">
</picture>

# syzygy-example-ios

The [Syzygy Base](https://github.com/Syzygy-Hub/syzygy-base-ios) skeleton grown into a full app: sign-in, a paged activity list, settings, Demo mode, and a showcase of every library.

> This is an example application. It is **not published** to any package registry. Its only release artefact is a GitHub Release.

## Purpose

This example shows how to compose the Syzygy layers in a SwiftUI app: one DI container, sign-in with session restore, data screens, and a showcase page per library. With Demo mode on (the default) nothing leaves the device and no keys are needed.

## Screens

| Screen | What it shows |
|---|---|
| Sign in | Email and password, checked by your server or by the demo backend |
| Home | A greeting from `GET /me`, and links to the other screens |
| Activity | `GET /items` in the paged list, with pull to refresh |
| Assistant | A chat with a streamed reply, and a tool that changes the theme |
| Showcase | **Together** (cards that mix libraries), then Foundation, Core, Services, UI and AI |
| Settings | Demo mode, Appearance, AI Settings, app details and **Sign out** |

`Features/` holds the app and `Showcase/` everything that only exists to show a library. Files listed under `sharedWithBase` in `showcase-coverage.json` are the same as in Base.

## Demo mode

On by default, in debug and release builds. A **Demo** badge shows on every screen, and a backend inside the app (`App/Demo/DemoBackend.swift`) answers every request, whatever server address is set.

| Field | Value |
|---|---|
| Email | `demo@syzygy.dev` |
| Password | `demo1234` |

These are demo values only, not secrets. Turn Demo mode off in **Settings**: that signs the demo user out, clears the demo data and switches to your server. With no address set, sign-in then says "API base URL not configured". A real session is kept while Demo mode is on and comes back when it is turned off.

## Assistant and AI Settings

The assistant works without a key: it then uses the demo assistant, which runs on the device. Try "dark mode". To use a real service, turn Demo mode off and open **Settings > AI Settings**:

| Provider | Fields |
|---|---|
| OpenAI-style | Base URL, model, API key |
| Claude | Model, API key |
| Custom | URL, model, API key; `Features/Assistant/CustomService.swift` is the template to change for your service |

While Demo mode is on, the demo assistant is always used, whatever is saved. The key is kept in the Keychain, never shown or logged, and **Remove key** deletes it. A key stored on a device can still be extracted: a production app should call its own server.

## Connect your server

Set `apiBaseURL` in `SyzygyExample/App/AppConfig.swift` (`dev` for Debug builds, `prod` for Release builds, which accept `https` only), then turn Demo mode off. The server answers:

| Request | Answer |
|---|---|
| `POST /auth/login` with JSON `email`, `password` | `{"access_token","refresh_token","expires_in"}`; 400, 401 or 403 when refused |
| `POST /auth/refresh` with form fields `grant_type=refresh_token`, `refresh_token` | The same fields; 400 or 401 signs the user out |
| `POST /auth/logout` | Any answer; the device is signed out either way |
| `GET /me` | `{"name","email"}` |
| `GET /items?page=1&page_size=20` | `{"items":[{"id","title","created_at"}],"page","page_size","total"}`, newest first |

`/me` and `/items` get `Authorization: Bearer <access token>` over `https`. `id` is a string and `created_at` is ISO 8601, for example `2026-12-30T10:00:00Z`.

## Requirements

- iOS 17.0+
- Xcode 16.0+ (Swift 6)

## How to run

1. Clone the repository:
   ```sh
   git clone https://github.com/Syzygy-Hub/syzygy-example-ios.git
   cd syzygy-example-ios
   ```
2. This version needs the 3.5.7 libraries, and the project still pins 3.5.0. Until they are published, add local clones of the five libraries to a workspace, as the [Base README](https://github.com/Syzygy-Hub/syzygy-base-ios#before-357-is-published) describes, and open that.
3. Run the `SyzygyExample` scheme on an iOS Simulator.
4. Run the unit tests:
   ```sh
   xcodebuild -project SyzygyExample.xcodeproj -scheme SyzygyExample -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
   ```

## Library compatibility

Version 3.5.7 needs the 3.5.7 libraries. Until they are published the five layers stay pinned to exactly 3.5.0 in `SyzygyExample.xcodeproj`. The `depends_on` constraints in `syzygy.yml` are `>=3.5.0`. The compatibility table is in [example-apps-standard.md](https://github.com/Syzygy-Hub/.github/blob/main/engineering/standards/example-apps-standard.md#4-compatibility-table).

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
