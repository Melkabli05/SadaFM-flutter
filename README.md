# SadaFM mobile

SadaFM is a Flutter client for social voice rooms and language exchange. The Android and iOS runners use the application identifier `com.sadafm.mobile`. The app uses Material, Riverpod and go_router. Interface languages are English, French and Arabic.

## Run locally

Use Flutter 3.50.3 or a compatible stable SDK. Run `./bootstrap.sh` to resolve packages, generate translations, check imports and formatting, analyze the source and run the test suite.

The default entry point uses Auth0 Universal Login and the two SadaFM services. Supply public configuration from the intended environment in an untracked `config.local.json`:

```json
{
  "AUTH0_DOMAIN": "YOUR_TENANT_DOMAIN",
  "AUTH0_NATIVE_CLIENT_ID": "YOUR_NATIVE_CLIENT_ID",
  "AUTH0_AUDIENCE": "YOUR_API_IDENTIFIER",
  "USER_API_ORIGIN": "https://YOUR_USER_SERVICE_HOST",
  "LIVE_API_ORIGIN": "https://YOUR_LIVE_SERVICE_HOST"
}
```

Register a native Auth0 application with the API audience and refresh-token grant configured, and authorize the native client for that API. For this build, add the following URLs to both Allowed Callback URLs and Allowed Logout URLs, replacing the domain with your tenant domain.

```text
com.sadafm.mobile://YOUR_TENANT_DOMAIN/android/com.sadafm.mobile/callback
com.sadafm.mobile://YOUR_TENANT_DOMAIN/ios/com.sadafm.mobile/callback
```

```sh
flutter run --dart-define-from-file=config.local.json
```

Production service origins must be HTTPS origins. The app uses Auth0’s native DPoP support: access tokens are sender-constrained, and each HTTP or SSE request gets a proof for its own URL and method. Credentials and the DPoP key are managed by the Auth0 native SDK. When configuration is missing, the default entry explains that sign-in is unavailable.

### Native device notifications (optional configuration)

Use the existing Android and iOS Firebase app registrations for `com.sadafm.mobile`. Add their **public app options** to your untracked `config.local.json` (same build as Auth0 and service origins):

```json
{
  "FIREBASE_PROJECT_ID": "YOUR_FIREBASE_PROJECT_ID",
  "FIREBASE_MESSAGING_SENDER_ID": "YOUR_PROJECT_NUMBER",
  "FIREBASE_ANDROID_APP_ID": "YOUR_ANDROID_APP_ID",
  "FIREBASE_ANDROID_API_KEY": "YOUR_ANDROID_APP_API_KEY",
  "FIREBASE_IOS_APP_ID": "YOUR_IOS_APP_ID",
  "FIREBASE_IOS_API_KEY": "YOUR_IOS_APP_API_KEY"
}
```

Build with `--dart-define-from-file=config.local.json`. Android generates native Firebase resources; the iOS Thin Binary phase generates the native Firebase plist in the built bundle. Unconfigured builds keep in-app SSE alerts and show push as unavailable. Do not commit a service-account key, APNs signing key, or local configuration.

Enable Push Notifications for the iOS App ID and provisioning profile and upload the APNs key to the Firebase project using the owner console. Debug uses the development APNs entitlement; profile/release uses production. Verify the signed entitlement matches the selected provisioning profile. The native app opts in at Settings → Notifications → Device notifications; it does not ask on launch. Disable/revoke before sign-out, refresh the token on foreground, and use authenticated inbox and thread navigation instead of trusting remote URLs.

The existing server sends FCM tokens, not Firebase Installation IDs; use the supported token API until a separately audited backend upgrade changes the send target. Ordinary push notifications need device/staging verification. Current DM data-only payloads need native backend delivery configuration; do not claim background DM notifications work. Foreground notifications continue to use SSE. See [FlutterFire setup](https://firebase.google.com/docs/flutter/setup) and [FCM Flutter setup](https://firebase.google.com/docs/cloud-messaging/flutter/get-started).

### Local Android backend development

Local mobile development must go through the frontend proxy so the DPoP proof URL matches the origin allowlisted by both backend `dev` profiles. Run each command from its service repository root in a separate terminal.

User service, on port 8081:

```sh
MICRONAUT_ENVIRONMENTS=dev MICRONAUT_SERVER_PORT=8081 ./gradlew run
```

Live service, on port 8080:

```sh
MICRONAUT_ENVIRONMENTS=dev ./gradlew run
```

Set these values in `SadaFM-frontend/.env`:

```ini
USER_SERVICE_URL=http://localhost:8081
VOICE_SERVICE_URL=http://localhost:8080
```

Then start the frontend from its repository root:

```sh
npm start
```

Reverse the proxy port to a physical Android device:

```sh
adb reverse tcp:4200 tcp:4200
```

Set both service origins in `config.local.json` to `http://127.0.0.1:4200`, then run:

```sh
flutter run --dart-define-from-file=config.local.json --dart-define=LOCAL_DEVELOPMENT=true
```

The local HTTP exception is limited to Android debug builds and the loopback proxy on port 4200. Do not point the app directly at backend ports 8080 or 8081. For iOS local development, use an HTTPS tunnel or HTTPS frontend preview; local cleartext HTTP is not enabled for iOS.

For a separate local preview with sample rooms, messages and achievements, run `flutter run -t lib/main_preview.dart`. The preview uses in-memory data. The signed-in app also uses the audited DM contract; preview chats never contact it.

In the offline preview, open **Micro-Mic practice** to try an invitation and a
30-second turn, **Travel stories — full stage** to switch between the poll and
quiz, or **Solo warm-up** to try host actions. These scenarios never send room
commands or use a real microphone.

The **Android offline preview** workflow builds the demo from `main` and
uploads a debug APK named for the source commit. It installs alongside the
signed-in app as **SadaFM Preview**. Use the same entry point and identifier
locally with:

```bash
flutter build apk --debug --target lib/main_preview.dart --dart-define=SADAFM_ANDROID_PREVIEW=true
./scripts/check-android-debug-apk.sh build/app/outputs/flutter-apk/app-debug.apk com.sadafm.mobile.preview
```

## Verification

For an Android debug APK, use a full JDK (CI uses JDK 17; check
`javac -version`) and install the SDK components pinned in the Flutter
workflow via SDK Manager. Review any SDK license prompt before installing the
required platform, then run:

```bash
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter build apk --debug --no-pub
./scripts/check-android-debug-apk.sh
```

The check requires Android Build Tools 36.0.0. It verifies the debug package ID,
ARM64 native libraries and APK signature. It does not replace testing on a
device or verifying a signed release build.

Run `./scripts/verify.sh` for the local suite. With a native device or emulator connected, run `flutter test integration_test/account_journey_test.dart -d DEVICE_ID`. That runner test uses controlled account and service responses. Real identity, audio, interruptions and notification delivery require a staging environment and devices. The build log records observed results in [harness/build-log.md](harness/build-log.md). Run `python3 scripts/check_release.py` for the release audit.


### Authenticated staging smoke test

Build and install from the same commit on a physical Android phone and iPhone.
Use the approved staging Auth0 native client and service origins in an untracked
config file. Use two disposable staging accounts and an authorized non-production
Firebase/APNs setup for push. Do not substitute production accounts or origins.

- Sign in with each account. Create a test room, join muted, verify both audio
  directions, then minimize, return and leave. Check interruption recovery and
  that reconnect never unmutes by itself.
- Open a profile and use the system share sheet. Cancel it, then use Copy link
  and confirm it contains only the public profile link. Exercise both connection
  lists and large type with TalkBack and VoiceOver.
- Save Voice feedback and Activities preferences. Verify only foreground host
  cues, select a ready-made pack, and check the same activity on both devices. Reopen a quiz and confirm new question IDs for the same account; check a flag clue with TalkBack/VoiceOver.
- Send and accept a DM request, then send text and a voice note. With push
  explicitly enabled, check each phone in the foreground and from a cold start.
  Confirm the tap goes to the correct account and conversation. Send a room invitation, close the room or change access from another client, and confirm Join disappears without reopening the thread.
- Record the commit, OS/device versions, exact failures and staging evidence.
  A simulator build or fixture test does not count as an authenticated device pass.
