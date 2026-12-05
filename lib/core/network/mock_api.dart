import 'package:serveeasy_ios/features/auth/domain/entities/user.dart';

class MockApiError implements Exception {
  const MockApiError(this.statusCode, this.message);
  final int statusCode;
  final String message;

  @override
  String toString() => '$statusCode $message';
}

class MockApiRouter {
  final Map<String, Map<String, dynamic>> _services = {
    's1': {
      'id': 's1',
      'name': 'Premium Home Cleaning',
      'category': 'Cleaning',
      'description': 'Complete cleaning for apartments and homes.',
      'price': 89,
      'duration': 120,
      'latitude': -33.8688,
      'longitude': 151.2093,
      'active': true,
    },
    's2': {
      'id': 's2',
      'name': 'Expert Plumbing Repair',
      'category': 'Plumbing',
      'description': 'Leak fixes, taps, drains and general plumbing.',
      'price': 65,
      'duration': 60,
      'latitude': -33.8731,
      'longitude': 151.2074,
      'active': true,
    },
  };

  final Map<String, Map<String, dynamic>> _bookings = {};
  final Set<String> _takenSlots = {};

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final normalized = path.split('?').first;

    if (normalized == '/auth/register' && method == 'POST') {
      final email = body?['email']?.toString() ?? '';
      final password = body?['password']?.toString() ?? '';
      if (!email.contains('@') || password.length < 8) {
        throw const MockApiError(400, 'Validation failed');
      }
      return _authResult(email);
    }
    if (normalized == '/auth/login' && method == 'POST') {
      final email = body?['email']?.toString() ?? '';
      final password = body?['password']?.toString() ?? '';
      if (email == 'expired@serveeasy.app') {
        throw const MockApiError(401, 'Expired token');
      }
      if (email != 'demo@serveeasy.app' || password != 'password1') {
        throw const MockApiError(400, 'Invalid credentials');
      }
      return _authResult(email);
    }
    if (normalized == '/services' && method == 'GET') {
      final q = (query?['q'] ?? '').toString().toLowerCase();
      final category = (query?['category'] ?? '').toString();
      var items = _services.values.where((service) {
        final matchesName =
            service['name'].toString().toLowerCase().contains(q);
        final matchesCategory =
            category.isEmpty || service['category'] == category;
        return service['active'] == true && matchesName && matchesCategory;
      }).toList();
      final page = int.tryParse('${query?['page']}') ?? 1;
      final size = int.tryParse('${query?['size']}') ?? 20;
      final start = (page - 1) * size;
      if (start >= items.length) items = [];
      return {'items': items, 'page': page, 'size': size};
    }
    if (normalized.startsWith('/services/') &&
        normalized.endsWith('/slots') &&
        method == 'GET') {
      final id = normalized.split('/')[2];
      if (!_services.containsKey(id)) {
        throw const MockApiError(404, 'Service not found');
      }
      return {
        'date': query?['date'],
        'slots': ['09:00', '10:30', '13:00', '15:30', '17:00'],
      };
    }
    if (normalized.startsWith('/services/') && method == 'GET') {
      final id = normalized.split('/').last;
      final service = _services[id];
      if (service == null) {
        throw const MockApiError(404, 'Service not found');
      }
      return service;
    }
    if (normalized == '/bookings' && method == 'POST') {
      final slot = '${body?['service_id']}|${body?['date']}|${body?['time']}';
      if (_takenSlots.contains(slot)) {
        throw const MockApiError(409, 'Slot already taken');
      }
      if (body?['service_id'] == null ||
          body?['date'] == null ||
          body?['time'] == null) {
        throw const MockApiError(400, 'Validation failed');
      }
      _takenSlots.add(slot);
      final id = 'b${_bookings.length + 1}';
      final booking = <String, dynamic>{
        'id': id,
        'service_id': body!['service_id'],
        'service_name':
            _services[body['service_id']]?['name'] ?? 'Selected service',
        'date': body['date'],
        'time': body['time'],
        'status': 'PENDING',
      };
      _bookings[id] = booking;
      return booking;
    }
    if (normalized == '/bookings/me' && method == 'GET') {
      final status = query?['status'];
      final values = _bookings.values
          .where((booking) =>
              status == null ||
              status.toString().isEmpty ||
              booking['status'] == status.toString().toUpperCase())
          .toList();
      return {'items': values, 'page': query?['page'] ?? 1};
    }
    if (normalized.startsWith('/bookings/') &&
        normalized.endsWith('/cancel') &&
        method == 'POST') {
      final id = normalized.split('/')[2];
      final booking = _bookings[id];
      if (booking == null) {
        throw const MockApiError(404, 'Booking not found');
      }
      if (booking['status'] != 'PENDING' && booking['status'] != 'CONFIRMED') {
        throw const MockApiError(409, 'Invalid status transition');
      }
      booking['status'] = 'CANCELLED';
      return booking;
    }
    if (normalized.startsWith('/bookings/') && method == 'GET') {
      final id = normalized.split('/').last;
      final booking = _bookings[id];
      if (booking == null) {
        throw const MockApiError(404, 'Booking not found');
      }
      return booking;
    }
    if (normalized == '/devices' && method == 'POST') {
      if (body?['push_token'] == null) {
        throw const MockApiError(400, 'Push token is required');
      }
      return {'registered': true};
    }
    throw const MockApiError(500, 'Unexpected mock server error');
  }

  Map<String, dynamic> _authResult(String email) => {
        'access_token': 'mock-jwt-token',
        'expires_in': 3600,
        'user': const User(
          id: 'u1',
          name: 'Demo Customer',
          email: 'demo@serveeasy.app',
        ).toJson(),
      };
}
