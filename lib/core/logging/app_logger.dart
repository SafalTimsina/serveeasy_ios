import 'package:flutter/foundation.dart';

class AppLogger {
  const AppLogger(this.tag);
  final String tag;

  void d(String message) {
    if (kDebugMode) debugPrint('[$tag] $message');
  }

  /// Logs the error type only: never tokens, payloads or personal data.
  void e(String message, [Object? error]) {
    if (kDebugMode) {
      debugPrint(
          '[$tag] ERROR: $message${error != null ? ' (${error.runtimeType})' : ''}');
    }
  }
}
