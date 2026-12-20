# bitplus-app

The BitPlus customer app (Flutter). Customers register, create a USD ⇄ USDT
exchange, pay manually and follow the status. The same code is built as an
Android APK and as a web app. All data comes from the [backend](../backend)
API (`/api/v1`).

## Web, with Docker

```bash
cp .env.example .env          # set API_URL
docker compose up -d --build  # http://localhost:8090
```

| Variable | Default | Meaning |
| --- | --- | --- |
| `API_URL` | `http://localhost:8080` | Backend address as seen from the customer's browser |
| `APP_PORT` | `8090` | Port the app is served on |

`API_URL` is compiled into the app, so rebuild after changing it. The first build
downloads Flutter and takes a while.

When the app is served over HTTPS, `API_URL` must be HTTPS too, or browsers block it.

## Android APK

Needs Flutter 3.50.3, JDK 17 and the Android SDK.

```bash
flutter build apk --release --dart-define=API_URL=https://your-server
```

The result is `build/app/outputs/flutter-apk/app-release.apk`. On a phone,
`localhost` means the phone itself: use the server's address.

Without `android/key.properties` the APK is signed with the debug key, which is fine
for testing but cannot be published. For a release, create that file (it is
git-ignored) with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`.

## Development

```bash
flutter pub get
flutter run -d chrome --dart-define=API_URL=http://localhost:8080
flutter test
```

Push notifications and opening the dialer work only on a phone.
