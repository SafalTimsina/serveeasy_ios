import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serveeasy_ios/features/bookings/presentation/cubit/booking_cubit.dart';
import 'package:serveeasy_ios/features/bookings/presentation/pages/booking_pages.dart';
import 'package:serveeasy_ios/features/bookings/data/repositories/mock_booking_repository.dart';
import 'package:hive/hive.dart';

void main() {
  setUpAll(() {
    Hive.init('test_hive');
  });

  testWidgets('booking list shows empty state', (tester) async {
    final cubit = BookingCubit(MockBookingRepository());
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(home: BookingsPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Upcoming'), findsOneWidget);
  });

  testWidgets('booking list filter changes state', (tester) async {
    final cubit = BookingCubit(MockBookingRepository());
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(home: BookingsPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Completed'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Completed'), findsWidgets);
  });
}
