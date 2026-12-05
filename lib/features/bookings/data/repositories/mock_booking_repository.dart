import 'package:hive_flutter/hive_flutter.dart';
import 'package:serveeasy_ios/features/bookings/domain/entities/booking.dart';
import 'package:serveeasy_ios/core/logging/app_logger.dart';

class MockBookingRepository {
  static const _boxName = 'bookings_cache';
  final List<Booking> _items = [
    Booking(
        id: 'b1',
        serviceId: 's1',
        serviceName: 'Premium Home Cleaning',
        date: DateTime.now().add(const Duration(days: 2)),
        time: '10:30',
        status: BookingStatus.confirmed),
    Booking(
        id: 'b2',
        serviceId: 's2',
        serviceName: 'Expert Plumbing Repair',
        date: DateTime.now().subtract(const Duration(days: 4)),
        time: '09:00',
        status: BookingStatus.completed),
  ];

  Future<List<Booking>> getBookings() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    try {
      final box = await Hive.openBox<String>(_boxName);
      await box.put(
          'bookings',
          _items
              .map((b) =>
                  '${b.id}|${b.serviceName}|${b.status.name}|${b.date.toIso8601String()}|${b.time}')
              .join('\n'));
    } catch (error) {
      const AppLogger('BookingRepository')
          .e('Local booking cache unavailable', error);
    }
    return List.unmodifiable(_items);
  }

  Booking getById(String id) => _items.firstWhere((b) => b.id == id);

  Future<Booking> createBooking(
      String serviceId, String serviceName, DateTime date, String time) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (time == '13:00' &&
        date.day == DateTime.now().add(const Duration(days: 1)).day) {
      throw StateError('409: Slot already taken');
    }
    final booking = Booking(
        id: 'b${_items.length + 1}',
        serviceId: serviceId,
        serviceName: serviceName,
        date: date,
        time: time,
        status: BookingStatus.pending);
    _items.insert(0, booking);
    return booking;
  }

  Future<Booking> cancelBooking(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final index = _items.indexWhere((b) => b.id == id);
    if (index < 0) throw StateError('Booking not found');
    final booking = _items[index];
    if (!booking.canCancel) throw StateError('Invalid status transition');
    final cancelled = booking.copyWith(status: BookingStatus.cancelled);
    _items[index] = cancelled;
    return cancelled;
  }
}
