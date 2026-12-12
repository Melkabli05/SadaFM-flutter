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

For a separate local preview with sample rooms, messages and achievements, run `flutter run -t lib/main_preview.dart`. The preview uses in-memory data. Private messages are confined to this preview because the available services expose no private-messaging contract.

## Verification

Run `./scripts/verify.sh` for the local suite. With a native device or emulator connected, run `flutter test integration_test/account_journey_test.dart -d DEVICE_ID`. That runner test uses controlled account and service responses. Real identity, audio, interruptions and notification delivery require a staging environment and devices. The build log records observed results in [harness/build-log.md](harness/build-log.md). Run `python3 scripts/check_release.py` for the release audit.
