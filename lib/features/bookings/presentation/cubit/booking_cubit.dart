import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:serveeasy_ios/core/network/live_updates.dart';
import 'package:serveeasy_ios/features/bookings/data/repositories/mock_booking_repository.dart';
import 'package:serveeasy_ios/features/bookings/domain/entities/booking.dart';

class BookingCubit extends Cubit<List<Booking>> {
  BookingCubit(this.repository, {this.liveUpdates}) : super(const []);

  final MockBookingRepository repository;
  final LiveUpdates? liveUpdates;
  StreamSubscription<BookingStatusUpdate>? _liveSubscription;

  Future<void> load() async {
    emit(await repository.getBookings());
    _liveSubscription ??= liveUpdates?.connect().listen((update) {
      BookingStatus status;
      switch (update.status.toUpperCase()) {
        case 'CONFIRMED':
          status = BookingStatus.confirmed;
          break;
        case 'IN_PROGRESS':
          status = BookingStatus.inProgress;
          break;
        case 'COMPLETED':
          status = BookingStatus.completed;
          break;
        case 'CANCELLED':
          status = BookingStatus.cancelled;
          break;
        default:
          status = BookingStatus.pending;
      }
      updateStatus(update.bookingId, status);
    });
  }

  Future<Booking?> create(
    String serviceId,
    String serviceName,
    DateTime date,
    String time,
  ) async {
    final result =
        await repository.createBooking(serviceId, serviceName, date, time);
    await load();
    return result;
  }

  Future<bool> cancel(String id) async {
    try {
      await repository.cancelBooking(id);
      await load();
      return true;
    } catch (_) {
      return false;
    }
  }

  void updateStatus(String id, BookingStatus status) {
    emit(
      state
          .map(
            (booking) =>
                booking.id == id ? booking.copyWith(status: status) : booking,
          )
          .toList(),
    );
  }

  @override
  Future<void> close() async {
    await _liveSubscription?.cancel();
    await liveUpdates?.dispose();
    await super.close();
  }
}
