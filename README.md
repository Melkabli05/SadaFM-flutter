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

Register a native Auth0 application with the API audience and refresh-token grant configured. For this build, add the following URLs to both Allowed Callback URLs and Allowed Logout URLs, replacing the domain with your tenant domain.

```text
com.sadafm.mobile://YOUR_TENANT_DOMAIN/android/com.sadafm.mobile/callback
com.sadafm.mobile://YOUR_TENANT_DOMAIN/ios/com.sadafm.mobile/callback
```

```sh
flutter run --dart-define-from-file=config.local.json
```

The service origins must be HTTPS origins. The frontend’s relative API path relies on its web proxy. Credentials are managed by the Auth0 native SDK. When configuration is missing, the default entry explains that sign-in is unavailable.

For a separate local preview with sample rooms, messages and achievements, run `flutter run -t lib/main_preview.dart`. The preview uses in-memory data. Private messages are confined to this preview because the available services expose no private-messaging contract.

## Verification

Run `./scripts/verify.sh` for the local suite. With a native device or emulator connected, run `flutter test integration_test/account_journey_test.dart -d DEVICE_ID`. That runner test uses controlled account and service responses. Real identity, audio, interruptions and notification delivery require a staging environment and devices. The build log records observed results in [harness/build-log.md](harness/build-log.md). Run `python3 scripts/check_release.py` for the release audit.
