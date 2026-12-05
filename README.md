# ServeEasy iOS

## Setup

1. Install Flutter 3.x stable and Xcode 15 or newer.
2. Run `flutter pub get`.
3. From this folder run `flutter run -d iPhone` (mock API by default).
4. For iPad: `flutter run -d iPad`.

Mock login: `demo@serveeasy.app` / `password1`.

Real API:
`flutter run --dart-define=USE_MOCK=false --dart-define=BASE_URL=https://api.example.com --dart-define=WS_URL=wss://api.example.com/ws/bookings`

## Architecture

The app uses presentation, domain/state and data folders. Cubit is used for auth, service and booking state because it is concise for feature state, supports independent streams and scales with a repository per feature. The mock repositories provide realistic latency and in-memory sample data; Hive boxes cache service and booking summaries for offline reads. Live bookings use `WebSocketChannel` with exponential reconnect backoff.

Native iOS modules use MethodChannel/EventChannel. Keychain stores the JWT. Core Location provides permission, one-shot location and streamed updates. iOS uses a MapKit `UiKitView`; web uses an interactive OpenStreetMap view centered in Kathmandu with service markers and a simple attribution label. Push events are forwarded through the AppDelegate and an EventChannel.

## Git history

Initialize and create progress commits with:

```sh
git init
git add .
git commit -m "feat: add ServeEasy architecture and mock API"
git commit -am "feat: add booking, map, push, and native iOS channels"
git commit -am "test: add unit and widget coverage"
```

## Push and deep-link testing

Simulator command:

`xcrun simctl push booted com.serveeasy.serveeasy_ios mock_api/booking-confirmed.apns`

Open a booking:

`xcrun simctl openurl booted serveeasy://bookings/b1`

Safari can open the same custom URL. Notification permission is requested after the first booking action. Location permission is requested by the nearby screen.

## Tests

`flutter test`
`flutter analyze`
