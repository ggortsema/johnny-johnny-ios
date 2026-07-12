# Johnny-Johnny for iPhone

Native SwiftUI voice controller for the authenticated Johnny-Johnny assistant.

The app is intentionally assistant-only. It does not reproduce the web workspace's Documentation, Git, reconciliation, raw JSON, or administration surfaces.

## What is implemented

- Auth0 Universal Login using Authorization Code Flow with PKCE.
- Access and refresh token storage through Auth0.swift `CredentialsManager` and the iOS Keychain.
- Authenticated identity check through `GET /api/v1/auth/whoami`.
- Server-owned model catalog through `GET /api/v1/assistant/models`.
- Assistant requests through `POST /api/v1/assistant/responses`.
- Large press-and-hold microphone control with haptic start/stop feedback.
- Hands-free listening mode with silence-based completion.
- Live speech transcription, editable review, cancel, and text fallback.
- Manual and automatic spoken responses with a stop control.
- Bluetooth-compatible iOS audio routing.
- Microphone capture is terminated when the app enters the background; any partial transcript is preserved for review.
- Local, on-device conversation transcript with retry, copy, clear, and new-conversation actions.
- Explicit Ready, Listening, Transcribing, Review, Sending, Thinking, Speaking, Offline, Authentication Expired, and Request Failed states.
- Server allowlist model selection with local last-selection memory.
- Foreground-only Keep Awake setting.
- `Talk to Johnny-Johnny` App Shortcut for Siri, Shortcuts, and the iPhone Action button.
- Dynamic Type, VoiceOver labels, text selection, and adaptable SwiftUI layouts.

## Project configuration

| Setting | Value |
|---|---|
| Product | `JohnnyJohnny` |
| Bundle identifier | `org.mycroftai.johnnyjohnny` |
| Minimum deployment target | iOS 18.0 |
| Primary acceptance device | iPhone 17 Pro Max |
| API origin | `https://johnny-johnny.mycroftai.org` |
| API base URL | `https://johnny-johnny.mycroftai.org/api/v1` |
| Auth0 domain | `dev-ude3gljkecu7ylzt.us.auth0.com` |
| Auth0 dependency | Auth0.swift 2.25.0, exact Swift Package version |

No client secret or language-model provider credential is present in the app.

## One required value before login can work

Create a dedicated **Native** application in the existing Auth0 tenant, then place its public Client ID in:

```text
JohnnyJohnny/Resources/Auth0.plist
```

Replace:

```text
REPLACE_WITH_NATIVE_AUTH0_CLIENT_ID
```

Or run:

```bash
./scripts/configure-auth0.sh 'YOUR_NATIVE_AUTH0_CLIENT_ID'
```

Register this exact URL as both an Allowed Callback URL and an Allowed Logout URL:

```text
org.mycroftai.johnnyjohnny://dev-ude3gljkecu7ylzt.us.auth0.com/ios/org.mycroftai.johnnyjohnny/callback
```

See [`docs/AUTH0_SETUP.md`](docs/AUTH0_SETUP.md) for the complete tenant checklist.

## Open and run

1. Install Xcode 26.6 or another Xcode release that supports the iOS version installed on the device.
2. Open `JohnnyJohnny.xcodeproj`.
3. Allow Xcode to resolve Auth0.swift 2.25.0.
4. Select the `JohnnyJohnny` target, then **Signing & Capabilities**.
5. Select the Apple development team.
6. Keep `org.mycroftai.johnnyjohnny` or change it consistently in Xcode and Auth0.
7. Connect and trust the iPhone 17 Pro Max.
8. Select that device as the run destination and press **Run**.

The source includes no paid-Apple-only capability. A free Apple Account can run directly on a personal device; normal free-provisioning limitations still apply. App Store or TestFlight distribution requires the Apple Developer Program.

The exact device walkthrough is in [`docs/DEVICE_DEPLOYMENT_IPHONE_17_PRO_MAX.md`](docs/DEVICE_DEPLOYMENT_IPHONE_17_PRO_MAX.md). Static and contract validation performed for this delivery is recorded in [`docs/VALIDATION_REPORT.md`](docs/VALIDATION_REPORT.md).

## Tests and local verification

On a Mac with Xcode installed:

```bash
./scripts/verify-project.sh
```

The script validates the project and privacy manifests, checks Auth0 configuration, resolves package dependencies, builds the simulator target, and runs the unit tests on an iPhone 17 Pro Max simulator by default. A placeholder Native Client ID produces a warning; set `REQUIRE_AUTH0_CONFIG=1` to make it a verification failure. Override the simulator with `IOS_SIMULATOR_DESTINATION` when needed.

Unit tests cover:

- the three Johnny-Johnny API response contracts;
- request encoding, model-selection fallback, and stable API error decoding;
- Native Auth0 configuration validation and callback URL construction;
- endpoint path construction;
- local transcript round-trip and clearing;
- one-shot Action-button intent consumption.

## Source layout

```text
JohnnyJohnny/
  App/            composition root and SwiftUI app entry
  Intents/        App Intent and App Shortcut
  Models/         provider-neutral API and conversation models
  Resources/      Info.plist, Auth0.plist, privacy manifest, colors, and app icon
  Services/       authentication, API, speech, audio, network, persistence
  Support/        configuration, endpoint, error, and theme helpers
  ViewModels/     assistant interaction state machine
  Views/          native assistant UI
JohnnyJohnnyTests/
docs/
scripts/
```

## Deliberate boundaries

- Auth0-specific behavior is isolated in `AuthSession`.
- HTTP behavior is isolated in `JohnnyJohnnyAPIClient`.
- Speech recognition and speech synthesis are independent adapters.
- The phone does not perform assistant orchestration or hold provider credentials.
- Only the current message is sent because the current backend assistant endpoint is stateless.
- The visible conversation transcript remains local until a server conversation contract is intentionally designed.

## Current limitation

This environment cannot create the tenant's Native Auth0 application, select the user's Apple developer team, sign the product, or physically run it on the target iPhone. Those are account- and device-bound steps. The project contains the implementation and a deterministic checklist for completing them on the user's Mac.
