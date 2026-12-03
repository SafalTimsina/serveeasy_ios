import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:serveeasy_ios/features/auth/data/mock_auth_repository.dart';
import 'package:serveeasy_ios/features/auth/domain/entities.dart';
import 'package:serveeasy_ios/features/services/data/mock_repository.dart';
import 'package:serveeasy_ios/features/services/domain/service.dart';
import 'package:serveeasy_ios/features/bookings/data/mock_repository.dart';
import 'package:serveeasy_ios/features/bookings/domain/booking.dart';
import 'package:serveeasy_ios/core/platform/native_channels.dart';
import 'package:serveeasy_ios/core/network/live_updates.dart';
import 'dart:async';

class AuthCubit extends Cubit<User?> {
  AuthCubit(this.repository, {NativeChannels? nativeChannels})
      : nativeChannels = nativeChannels,
        super(null);
  final MockAuthRepository repository;
  final NativeChannels? nativeChannels;

  Future<bool> login(String email, String password) async {
    try {
      emit(await repository.login(email, password));
      if (repository.token != null) {
        await nativeChannels?.saveToken(repository.token!);
      }
      return true;
    } catch (_) {
      emit(null);
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    try {
      emit(await repository.register(name, email, password));
      if (repository.token != null) {
        await nativeChannels?.saveToken(repository.token!);
      }
      return true;
    } catch (_) {
      emit(null);
      return false;
    }
  }

  Future<void> logout() async {
    await repository.logout();
    await nativeChannels?.deleteToken();
    emit(null);
  }

  Future<bool> restoreSession() async {
    final token = await nativeChannels?.readToken();
    if (token == null || token.isEmpty) {
      emit(null);
      return false;
    }
    final user = await repository.restoreUser();
    emit(user);
    return user != null;
  }
}

class ServiceCubit extends Cubit<List<ServiceItem>> {
  ServiceCubit(this.repository) : super(const []);
  final MockServiceRepository repository;
  String query = '';
  String category = '';
  double? maxPrice;

  Future<void> load() async {
    emit(await repository.getServices(
        query: query, category: category, maxPrice: maxPrice));
  }

  void setFilters({String? query, String? category, double? maxPrice}) {
    this.query = query ?? this.query;
    this.category = category ?? this.category;
    this.maxPrice = maxPrice;
  }
}

class BookingCubit extends Cubit<List<Booking>> {
  BookingCubit(this.repository, {LiveUpdates? liveUpdates})
      : liveUpdates = liveUpdates,
        super(const []);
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
      String serviceId, String serviceName, DateTime date, String time) async {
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
    emit(state
        .map((booking) =>
            booking.id == id ? booking.copyWith(status: status) : booking)
        .toList());
  }

  @override
  Future<void> close() async {
    await _liveSubscription?.cancel();
    await liveUpdates?.dispose();
    await super.close();
  }
}
