import 'dart:async';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:serveeasy_ios/core/config/app_config.dart';

class BookingStatusUpdate {
  const BookingStatusUpdate(this.bookingId, this.status, this.updatedAt);
  final String bookingId;
  final String status;
  final String updatedAt;
}

class LiveUpdates {
  WebSocketChannel? _channel;
  StreamController<BookingStatusUpdate>? _controller;
  Timer? _reconnectTimer;
  int _attempt = 0;

  Stream<BookingStatusUpdate> connect() {
    _controller ??= StreamController<BookingStatusUpdate>.broadcast();
    _open();
    return _controller!.stream;
  }

  void simulateStatusChange(String bookingId, String status,
      [DateTime? updatedAt]) {
    _controller ??= StreamController<BookingStatusUpdate>.broadcast();
    _controller!.add(BookingStatusUpdate(
      bookingId,
      status,
      (updatedAt ?? DateTime.now()).toIso8601String(),
    ));
  }

  void _open() {
    try {
      _channel = WebSocketChannel.connect(Uri.parse(AppConfig.wsUrl));
      _attempt = 0;
      _channel!.stream.listen((event) {
        if (event is Map) {
          _controller?.add(BookingStatusUpdate(
            event['booking_id'].toString(),
            event['status'].toString(),
            event['updated_at'].toString(),
          ));
        }
      }, onError: (_) => _scheduleReconnect(), onDone: _scheduleReconnect);
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    final seconds = (_attempt < 5 ? 1 << _attempt : 30);
    _attempt++;
    _reconnectTimer = Timer(Duration(seconds: seconds), _open);
  }

  Future<void> dispose() async {
    _reconnectTimer?.cancel();
    await _channel?.sink.close();
    await _controller?.close();
  }
}
