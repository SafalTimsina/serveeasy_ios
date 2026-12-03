# ServeEasy iOS

Setup:
1. `flutter create . --org com.serveeasy --platforms ios` (generates `ios/`)
2. `flutter pub get`
3. `flutter run` (mock API by default)

Real API: `flutter run --dart-define=USE_MOCK=false --dart-define=BASE_URL=<url> --dart-define=WS_URL=<ws-url>`

Structure: `lib/core` (shared) and `lib/features/<name>/{data,domain,presentation}`.

TODO: architecture write-up, mock credentials, simctl push/openurl commands.
