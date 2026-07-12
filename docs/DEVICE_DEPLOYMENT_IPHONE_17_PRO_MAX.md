# Deploy to iPhone 17 Pro Max

## Prerequisites

- A Mac with Xcode 26.6 or a newer compatible stable Xcode.
- The iPhone 17 Pro Max connected by USB-C for the first installation.
- An Apple Account added to Xcode.
- A dedicated Auth0 Native application configured according to `AUTH0_SETUP.md`.
- The iPhone running a non-beta iOS release supported by the selected Xcode, unless the Mac is intentionally using a matching Xcode beta.

## 1. Configure Auth0 first

Run from Terminal in the project directory:

```bash
./scripts/configure-auth0.sh 'YOUR_NATIVE_AUTH0_CLIENT_ID'
```

Confirm the script prints this callback/logout URL:

```text
org.mycroftai.johnnyjohnny://dev-ude3gljkecu7ylzt.us.auth0.com/ios/org.mycroftai.johnnyjohnny/callback
```

## 2. Open the project

Open:

```text
JohnnyJohnny.xcodeproj
```

Xcode should resolve the exact Auth0.swift 2.25.0 package dependency. In the Project navigator, confirm that **Package Dependencies** contains Auth0.

## 3. Select signing

1. Select the blue **JohnnyJohnny** project.
2. Select the **JohnnyJohnny** app target.
3. Open **Signing & Capabilities**.
4. Enable **Automatically manage signing**.
5. Select the correct development team.
6. Confirm the bundle identifier is `org.mycroftai.johnnyjohnny`.

If the identifier is unavailable in the selected team, change it to a reverse-DNS value controlled by that team and then update the Auth0 callback/logout URLs to match.

No additional entitlement is required for App Intents, speech recognition, microphone access, or direct device installation.

## 4. Prepare the iPhone

1. Unlock the iPhone.
2. Connect it to the Mac.
3. Tap **Trust** if the iPhone asks whether to trust the computer.
4. Enter the device passcode.
5. In Xcode, open **Window → Devices and Simulators** and wait for pairing to finish.
6. Enable Developer Mode on the iPhone if iOS requests it, then restart and confirm the setting.

## 5. Build and run

1. Choose the `JohnnyJohnny` scheme.
2. Choose the connected iPhone 17 Pro Max as the destination.
3. Press **Run**.
4. If iOS blocks the developer certificate, follow the device prompt to trust the developer profile, then run again.

The app's minimum deployment target is iOS 18.0, so it can run on the iPhone 17 Pro Max without tying source code to one screen size or one OS point release.

## 6. First-launch permissions

During the first acceptance pass:

1. Sign in through Auth0.
2. Press and hold the microphone.
3. Allow **Speech Recognition**.
4. Allow **Microphone**.
5. Speak a short request and release the control.
6. Review and edit the recognized text before sending.

Denied permissions are surfaced as a recoverable app error. Re-enable them in the iPhone's Settings app under the Johnny-Johnny entry.

## 7. Validate the assistant

Perform each check:

- Auth0 login returns to the app.
- Settings shows the authenticated subject and `invoke:assistant` scope.
- The model menu contains only server-returned models.
- Press-and-hold starts and stops with haptic feedback.
- Live partial transcription appears.
- The transcript can be edited, cancelled, and sent.
- A typed message works without microphone access.
- The assistant response appears as text.
- **Read aloud** and **Stop** work.
- Automatic read-aloud can be toggled.
- A Bluetooth headset becomes the active input/output route when selected by iOS.
- Failed messages show **Retry**.
- Airplane Mode produces the Offline state.
- The local transcript survives app termination.
- **Start a new conversation** clears the local transcript.
- Keep Awake only prevents dimming while enabled and while the app is foregrounded.

## 8. Add the Action button shortcut

The app exports an App Shortcut named:

```text
Talk to Johnny-Johnny
```

After the app has been launched at least once:

1. Open the Shortcuts app and verify the shortcut appears under Johnny-Johnny.
2. Run it once from Shortcuts. The app should open and enter hands-free listening mode.
3. Open **Settings → Action Button** on the iPhone.
4. Swipe to **Shortcut**.
5. Tap **Choose a Shortcut**.
6. Select **Talk to Johnny-Johnny**.
7. Hold the Action button.
8. Confirm immediate app launch, haptic feedback, the Listening state, and live transcription.

If the user is signed out, the shortcut opens the login screen and preserves the pending listen action. After successful login and bootstrap, listening begins.

## 9. Accessibility pass

- Increase Dynamic Type to an accessibility size and confirm controls remain reachable.
- Enable VoiceOver and verify the microphone announces **Talk to Johnny-Johnny** or **Stop listening**.
- Confirm message actions are available through VoiceOver and context menus.
- Verify contrast in both normal and increased-contrast settings.
- Confirm the microphone remains reachable one-handed near the bottom trailing edge.

## 10. Run automated tests

With the iPhone connected or an iPhone simulator available:

```bash
./scripts/verify-project.sh
```

A physical-device build is still required for final microphone, Bluetooth, haptic, Auth0 callback, Keychain refresh, Keep Awake, Siri, Shortcuts, and Action-button acceptance.
