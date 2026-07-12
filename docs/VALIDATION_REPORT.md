# Validation Report

**Artifact:** Johnny-Johnny Native iPhone Voice Controller 1.0.0  
**Validation date:** July 12, 2026  
**Primary acceptance device:** iPhone 17 Pro Max

## Source-contract audit

The supplied Johnny-Johnny agent and UI archives were inspected before implementing the native client. The app is constrained to the existing provider-neutral authenticated API boundary:

```text
GET  /api/v1/auth/whoami
GET  /api/v1/assistant/models
POST /api/v1/assistant/responses
```

The native Codable models match the archived request and response field names, including `client_id`, `default_model`, `is_default`, `response_id`, `input_tokens`, and `output_tokens`. The API error decoder consumes the stable `error.code` and `error.message` envelope.

## Automated validation completed in the delivery environment

- Every application and test Swift source passed `swiftc -parse` with Swift 6.2.1.
- Sixteen provider-neutral XCTest cases compiled and passed, covering API contracts, model fallback, Auth0 configuration, endpoint construction, transcript persistence, and pending App Intent consumption.
- A separate compiled runtime smoke test passed for the same provider-neutral core boundaries.
- `project.pbxproj`, `Info.plist`, `Auth0.plist`, and `PrivacyInfo.xcprivacy` passed property-list validation.
- Asset-catalog JSON passed JSON parsing; the app icon is a 1024 × 1024 RGB PNG.
- The deterministic Xcode project generator completed successfully.
- The generated project contains one iOS application target and one unit-test target.
- Every Swift source is present exactly once in the expected target source phase.
- The application resource phase contains the asset catalog, Auth0 configuration, and privacy manifest.
- Auth0.swift is pinned to exact version 2.25.0.
- Shell scripts passed `bash -n`; the project generator passed Python syntax validation.
- A repository scan found no Auth0 client secret, OpenAI/provider key, private key, bearer token, or other credential material.

## Deliberately pending on macOS and the physical device

The delivery environment is Linux and does not include Xcode, the iOS SDK, code signing, an Apple development team, or access to the target phone. Therefore these checks remain part of device acceptance rather than being represented as completed:

- Swift Package resolution and full `xcodebuild build`/`xcodebuild test` under Xcode;
- signed installation on the iPhone 17 Pro Max;
- live Auth0 login, callback, logout, Keychain restoration, and refresh-token renewal;
- live calls to the deployed Johnny-Johnny API with the user's Auth0 account;
- microphone, partial transcription, silence completion, haptics, Bluetooth routing, and speech playback;
- foreground Keep Awake behavior;
- Siri, Shortcuts discovery, and Action-button launch into listening mode;
- Dynamic Type and VoiceOver acceptance on the physical device.

Run `./scripts/verify-project.sh` on the Mac, then complete `docs/ACCEPTANCE_CHECKLIST.md` on the iPhone. The only intentionally unresolved source configuration is the public Client ID of a dedicated Auth0 Native application.
