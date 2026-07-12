# Native iPhone Voice Controller Acceptance Checklist

## Authentication

- [ ] Dedicated Auth0 application type is Native.
- [ ] No client secret is present in source, resources, build settings, or logs.
- [ ] Custom callback URL is registered and login returns to the app.
- [ ] Custom logout URL is registered and logout completes.
- [ ] Logout revokes the refresh token and removes local Keychain credentials.
- [ ] Credentials survive app restart through Keychain storage.
- [ ] Expired access token is renewed through the refresh token.
- [ ] Invalid or expired authentication is represented clearly.
- [ ] `/api/v1/auth/whoami` returns the expected subject and `invoke:assistant`.

## Assistant

- [ ] Model catalog loads from the authenticated server allowlist.
- [ ] Server default is used when no local selection exists.
- [ ] Last selected model is remembered locally.
- [ ] Typed assistant requests succeed.
- [ ] Assistant responses always render as text.
- [ ] Failed requests can be retried.
- [ ] Messages can be copied.
- [ ] Local transcript survives app restart.
- [ ] New conversation and clear transcript work without mutating server state.

## Voice input

- [ ] Press-and-hold begins capture.
- [ ] Release ends capture.
- [ ] Start and stop produce haptics.
- [ ] Listening and Transcribing states are visible.
- [ ] Partial speech recognition updates live.
- [ ] Final transcript enters editable Review state.
- [ ] Review can be cancelled.
- [ ] Hands-free capture completes after silence.
- [ ] Microphone and speech permission denials are recoverable.

## Spoken response

- [ ] Read aloud starts speech synthesis.
- [ ] Stop ends an in-progress spoken response.
- [ ] Automatic read-aloud setting is persisted.
- [ ] Selected Bluetooth route is respected by iOS.

## Device behavior

- [ ] Keep Awake only applies while enabled and foregrounded.
- [ ] Offline state appears when connectivity is lost.
- [ ] UI remains usable at accessibility Dynamic Type sizes.
- [ ] VoiceOver labels and actions are meaningful.
- [ ] Layout is comfortable on iPhone 17 Pro Max in portrait and landscape.

## Action button, Siri, and Shortcuts

- [ ] `Talk to Johnny-Johnny` appears in Shortcuts.
- [ ] Shortcut opens the app.
- [ ] Authenticated shortcut invocation enters hands-free listening.
- [ ] Signed-out invocation resumes listening after login.
- [ ] Shortcut can be assigned to the iPhone Action button.
- [ ] Action-button invocation provides immediate visible and haptic feedback.
