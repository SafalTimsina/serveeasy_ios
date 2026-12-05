import 'package:flutter_test/flutter_test.dart';
import 'package:serveeasy_ios/features/bookings/domain/entities/booking.dart';

void main() {
  test('only pending and confirmed bookings can be cancelled', () {
    Booking booking(BookingStatus status) => Booking(
          id: 'b1',
          serviceId: 's1',
          serviceName: 'Cleaning',
          date: DateTime(2026),
          time: '09:00',
          status: status,
        );

    expect(booking(BookingStatus.pending).canCancel, isTrue);
    expect(booking(BookingStatus.confirmed).canCancel, isTrue);
    expect(booking(BookingStatus.inProgress).canCancel, isFalse);
    expect(booking(BookingStatus.completed).canCancel, isFalse);
    expect(booking(BookingStatus.cancelled).canCancel, isFalse);
  });

  test('booking model parses status', () {
    final booking = Booking.fromJson(const {
      'id': 'b1',
      'service_id': 's1',
      'service_name': 'Cleaning',
      'date': '2026-12-04',
      'time': '10:30',
      'status': 'CONFIRMED',
    });
    expect(booking.id, 'b1');
    expect(booking.status, BookingStatus.confirmed);
  });
}
