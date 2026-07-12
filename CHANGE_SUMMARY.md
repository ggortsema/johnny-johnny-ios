# Change Summary

**Story:** Native iPhone Voice Controller  
**Version:** 1.0.0 initial implementation  
**Primary device:** iPhone 17 Pro Max  
**Bundle identifier:** `org.mycroftai.johnnyjohnny`

## Behavior delivered

A native SwiftUI assistant controller now authenticates through a dedicated Auth0 Native application using PKCE, calls the existing authenticated Johnny-Johnny API, captures and reviews voice input, speaks responses, stores the visible transcript locally, exposes the server model allowlist, and supports Action-button launch through an App Shortcut.

The app remains an interaction adapter. It does not duplicate backend orchestration, provider credentials, documentation, Git administration, reconciliation, or tool execution.

## Files affected

### Added — application

```text
JohnnyJohnny/App/AppContainer.swift
JohnnyJohnny/App/JohnnyJohnnyApp.swift
JohnnyJohnny/Intents/TalkToJohnnyJohnnyIntent.swift
JohnnyJohnny/Models/APIModels.swift
JohnnyJohnny/Models/ConversationMessage.swift
JohnnyJohnny/Models/InteractionState.swift
JohnnyJohnny/Resources/Auth0.plist
JohnnyJohnny/Resources/Info.plist
JohnnyJohnny/Resources/PrivacyInfo.xcprivacy
JohnnyJohnny/Resources/Assets.xcassets/**
JohnnyJohnny/Services/AppSettings.swift
JohnnyJohnny/Services/AuthSession.swift
JohnnyJohnny/Services/Haptics.swift
JohnnyJohnny/Services/JohnnyJohnnyAPIClient.swift
JohnnyJohnny/Services/NetworkMonitor.swift
JohnnyJohnny/Services/PendingAppActionStore.swift
JohnnyJohnny/Services/SpeechPlaybackController.swift
JohnnyJohnny/Services/SpeechRecognitionController.swift
JohnnyJohnny/Services/TranscriptStore.swift
JohnnyJohnny/Support/AppConfiguration.swift
JohnnyJohnny/Support/EndpointBuilder.swift
JohnnyJohnny/Support/JohnnyJohnnyError.swift
JohnnyJohnny/Support/Theme.swift
JohnnyJohnny/ViewModels/AssistantViewModel.swift
JohnnyJohnny/Views/AssistantView.swift
JohnnyJohnny/Views/BootView.swift
JohnnyJohnny/Views/ConfigurationRequiredView.swift
JohnnyJohnny/Views/ErrorCard.swift
JohnnyJohnny/Views/LoginView.swift
JohnnyJohnny/Views/MessageBubble.swift
JohnnyJohnny/Views/RootView.swift
JohnnyJohnny/Views/SettingsView.swift
JohnnyJohnny/Views/StatusPill.swift
```

### Added — validation and delivery

```text
JohnnyJohnnyTests/APIContractTests.swift
JohnnyJohnnyTests/AppConfigurationTests.swift
JohnnyJohnnyTests/EndpointBuilderTests.swift
JohnnyJohnnyTests/PendingAppActionStoreTests.swift
JohnnyJohnnyTests/TranscriptStoreTests.swift
JohnnyJohnny.xcodeproj/**
README.md
CHANGE_SUMMARY.md
docs/AUTH0_SETUP.md
docs/DEVICE_DEPLOYMENT_IPHONE_17_PRO_MAX.md
docs/ACCEPTANCE_CHECKLIST.md
docs/VALIDATION_REPORT.md
scripts/configure-auth0.sh
scripts/generate-xcode-project.py
scripts/verify-project.sh
.gitignore
```

## Imports added

- `AppIntents` for the App Intent, App Shortcut, and Shortcuts link.
- `Auth0` for Universal Login and `CredentialsManager`.
- `AVFoundation` for recording, audio sessions, and speech synthesis.
- `Combine` for observable services and event subscriptions.
- `Foundation` for networking, persistence, encoding, configuration, and notifications.
- `Network` for reachability state.
- `Speech` for live speech recognition.
- `SwiftUI` for the native interface.
- `UIKit` for haptics, clipboard access, and foreground idle-timer behavior.
- `XCTest` for API-contract, persistence, endpoint, and intent-store tests.

## Imports removed or replaced

None. This is a new native target.

## Methods and behaviors added

### Authentication

- `AuthSession.restore()`
- `AuthSession.login()`
- `AuthSession.accessToken()`
- `AuthSession.logout()` with refresh-token revocation, browser-session clearing, and guaranteed local clearing
- `AuthSession.markExpired()`
- `AuthSession.clearError()`

### API boundary

- `JohnnyJohnnyAPIClient.whoAmI()`
- `JohnnyJohnnyAPIClient.modelCatalog()`
- `JohnnyJohnnyAPIClient.generateResponse(text:model:)`
- authenticated generic request/error normalization

### Voice adapters

- `SpeechRecognitionController.start(mode:)`
- `SpeechRecognitionController.stop()`
- `SpeechRecognitionController.cancel()`
- silence-based hands-free finalization
- background capture termination with partial-transcript preservation
- `SpeechPlaybackController.speak(_:)`
- `SpeechPlaybackController.stop()` with utterance-identity-safe completion

### Conversation state

- authenticated bootstrap, reconnect recovery, and contract verification
- press-and-hold and hands-free capture state transitions
- editable transcript review and cancellation
- send, retry, copy, speak, stop, clear, and model selection
- local transcript persistence
- offline and normalized failure handling
- pending Action-button listen-action consumption

### Device integration

- foreground-only idle-timer control
- haptic feedback
- `TalkToJohnnyJohnnyIntent.perform()`
- `JohnnyJohnnyShortcuts.appShortcuts`

## Methods replaced

None. This is the first native iPhone implementation.

## Configuration still owned outside source

- Auth0 Native application creation and public Client ID; the checked-in value is intentionally a non-secret placeholder.
- Allowed callback and logout URL registration.
- Auth0 user/role assignment for `invoke:assistant`.
- Apple development-team selection and signing.
- Physical-device acceptance on the user's iPhone 17 Pro Max.
