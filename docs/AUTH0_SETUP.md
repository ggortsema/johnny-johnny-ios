# Auth0 Native Application Setup

## Fixed application values

```text
Application name: Johnny-Johnny iPhone
Application type: Native
Bundle identifier: org.mycroftai.johnnyjohnny
Auth0 domain: dev-ude3gljkecu7ylzt.us.auth0.com
API audience: https://johnny-johnny.mycroftai.org
Requested scopes: openid profile email offline_access invoke:assistant
```

## 1. Create the application

In the existing Auth0 tenant:

1. Open **Applications → Applications**.
2. Create a new application named **Johnny-Johnny iPhone**.
3. Select **Native** as the application type.
4. Confirm that the client is public and does not require a client secret for the native authorization-code exchange.
5. Copy the public Client ID. Do not copy a client secret into the project.

The web SPA Client ID must not be reused. The native app has a different redirect boundary and should have its own grant, token, and revocation policy.

## 2. Configure callback and logout URLs

Add this exact custom-scheme URL to both **Allowed Callback URLs** and **Allowed Logout URLs**:

```text
org.mycroftai.johnnyjohnny://dev-ude3gljkecu7ylzt.us.auth0.com/ios/org.mycroftai.johnnyjohnny/callback
```

The value is derived from:

```text
BUNDLE_IDENTIFIER://AUTH0_DOMAIN/ios/BUNDLE_IDENTIFIER/callback
```

The project registers `org.mycroftai.johnnyjohnny` as an iOS URL scheme in `Info.plist`.

Universal Link callbacks can be added later, but they require corresponding Auth0 device settings, an Apple team identifier, and the Associated Domains capability. The first device build intentionally uses the simpler custom-scheme path.

## 3. Enable the API and refresh behavior

1. Confirm that the Johnny-Johnny API identifier is:

   ```text
   https://johnny-johnny.mycroftai.org
   ```

2. In the API settings, enable **Allow Offline Access** so `offline_access` can return a refresh token.
3. Keep Authorization Code and Refresh Token grants enabled for the Native application.
4. Use refresh-token rotation and expiration settings appropriate to the tenant's security policy.
5. Confirm the native client does not use a token-endpoint client secret.

## 4. Grant assistant permission

The authenticated user must receive:

```text
invoke:assistant
```

Use the tenant's existing Auth0 role/permission assignment model. The app verifies the granted scope through `/api/v1/auth/whoami` before enabling the assistant. A valid login without this permission produces a clear insufficient-scope state rather than attempting an assistant request.

## 5. Configure the project

From the project root:

```bash
./scripts/configure-auth0.sh 'YOUR_NATIVE_AUTH0_CLIENT_ID'
```

Or edit:

```text
JohnnyJohnny/Resources/Auth0.plist
```

The expected file values are:

```xml
<key>ClientId</key>
<string>YOUR_NATIVE_AUTH0_CLIENT_ID</string>
<key>Domain</key>
<string>dev-ude3gljkecu7ylzt.us.auth0.com</string>
<key>Audience</key>
<string>https://johnny-johnny.mycroftai.org</string>
<key>Scope</key>
<string>openid profile email offline_access invoke:assistant</string>
<key>APIBaseURL</key>
<string>https://johnny-johnny.mycroftai.org/api/v1</string>
```

## 6. Acceptance check

After installing on the iPhone:

1. Tap **Sign in securely**.
2. Complete Auth0 Universal Login.
3. Confirm the app returns from Safari/Auth0 instead of reporting a callback mismatch.
4. Open Settings in the app and confirm the subject and granted scopes appear.
5. Confirm `invoke:assistant` is present.
6. Leave the app until the access token expires, then return and make an assistant request to exercise refresh-token renewal.
7. Sign out and verify the refresh token is revoked, the Auth0 browser session is cleared, and local Keychain credentials are removed.

## Bundle identifier changes

Changing the bundle identifier changes all of these together:

- Xcode product bundle identifier;
- URL scheme in the built `Info.plist`;
- Auth0 Allowed Callback URL;
- Auth0 Allowed Logout URL;
- Auth0 Device Settings App ID if Universal Links are added later.

Use one value consistently. The shipped default is `org.mycroftai.johnnyjohnny`.
