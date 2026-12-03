import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:serveeasy_ios/core/insets.dart';
import 'package:serveeasy_ios/core/state/app_cubits.dart';
import 'package:serveeasy_ios/features/bookings/domain/booking.dart';
import 'package:serveeasy_ios/features/services/domain/service.dart';
import 'package:serveeasy_ios/core/platform/native_channels.dart';
import 'package:serveeasy_ios/injection.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:serveeasy_ios/core/network/live_updates.dart';

class BookingCreatePage extends StatefulWidget {
  const BookingCreatePage({super.key, required this.service});
  final ServiceItem service;
  @override
  State<BookingCreatePage> createState() => _BookingCreatePageState();
}

class _BookingCreatePageState extends State<BookingCreatePage> {
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String _time = '09:00';
  final _notes = TextEditingController();
  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Choose a time')),
        body: ListView(padding: AppInsets.page, children: [
          Text(widget.service.name,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 20),
          OutlinedButton.icon(
              onPressed: () async {
                final date = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 180)));
                if (date != null) setState(() => _date = date);
              },
              icon: const Icon(Icons.calendar_today),
              label: Text('${_date.day}/${_date.month}/${_date.year}')),
          const SizedBox(height: 16),
          Wrap(
              spacing: 8,
              children: ['09:00', '10:30', '13:00', '15:30', '17:00']
                  .map((time) => ChoiceChip(
                        label: Text(time),
                        selected: _time == time,
                        onSelected: (_) => setState(() => _time = time),
                      ))
                  .toList()),
          const SizedBox(height: 16),
          TextField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Notes', border: OutlineInputBorder())),
          const SizedBox(height: 24),
          FilledButton(
              onPressed: () async {
                final booking = await context.read<BookingCubit>().create(
                    widget.service.id, widget.service.name, _date, _time);
                if (booking != null && context.mounted) {
                  await sl<NativeChannels>().requestNotificationPermission();
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Booking created')));
                  Navigator.of(context)
                      .pushReplacementNamed('/bookings/${booking.id}');
                }
              },
              child: const Text('Confirm booking')),
        ]),
      );
}

class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key});
  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> {
  BookingStatusFilter _filter = BookingStatusFilter.upcoming;
  bool _offline = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() => context.read<BookingCubit>().load());
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) {
      final offline = results.isEmpty ||
          results.every((result) => result == ConnectivityResult.none);
      if (mounted) setState(() => _offline = offline);
    });
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My bookings')),
        body: Column(children: [
          if (_offline)
            const MaterialBanner(
              content: Text('Offline — booking changes are unavailable'),
              actions: [SizedBox.shrink()],
            ),
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SegmentedButton<BookingStatusFilter>(
                segments: const [
                  ButtonSegment(
                      value: BookingStatusFilter.upcoming,
                      label: Text('Upcoming')),
                  ButtonSegment(
                      value: BookingStatusFilter.completed,
                      label: Text('Completed')),
                  ButtonSegment(
                      value: BookingStatusFilter.cancelled,
                      label: Text('Cancelled')),
                ],
                selected: {_filter},
                onSelectionChanged: (values) =>
                    setState(() => _filter = values.first),
              )),
          Expanded(child:
              BlocBuilder<BookingCubit, List<Booking>>(builder: (_, bookings) {
            final filtered = bookings
                .where((booking) => switch (_filter) {
                      BookingStatusFilter.upcoming =>
                        booking.status != BookingStatus.completed &&
                            booking.status != BookingStatus.cancelled,
                      BookingStatusFilter.completed =>
                        booking.status == BookingStatus.completed,
                      BookingStatusFilter.cancelled =>
                        booking.status == BookingStatus.cancelled,
                    })
                .toList();
            if (filtered.isEmpty)
              return const Center(child: Text('No bookings in this category'));
            return RefreshIndicator(
                onRefresh: () => context.read<BookingCubit>().load(),
                child: ListView.separated(
                  padding: AppInsets.page,
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (_, index) => ListTile(
                    key: ValueKey(filtered[index].id),
                    leading: const CircleAvatar(child: Icon(Icons.event)),
                    title: Text(filtered[index].serviceName),
                    subtitle: Text(
                        '${filtered[index].time} · ${filtered[index].status.name}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context)
                        .pushNamed('/bookings/${filtered[index].id}'),
                  ),
                ));
          })),
        ]),
      );
}

enum BookingStatusFilter { upcoming, completed, cancelled }

class BookingDetailPage extends StatelessWidget {
  const BookingDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BookingCubit, List<Booking>>(builder: (_, bookings) {
      Booking booking;
      final matches = bookings.where((item) => item.id == id);
      if (matches.isNotEmpty) {
        booking = matches.first;
      } else {
        booking = context.read<BookingCubit>().repository.getById(id);
      }
      return Scaffold(
          appBar: AppBar(title: const Text('Booking details')),
          body: ListView(padding: AppInsets.page, children: [
            Text(booking.serviceName,
                style: Theme.of(context).textTheme.headlineSmall),
            Text(
                'Date: ${booking.date.day}/${booking.date.month}/${booking.date.year} at ${booking.time}'),
            const SizedBox(height: 24),
            ...BookingStatus.values.map((status) => ListTile(
                  leading: Icon(
                      status.index <= booking.status.index
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                      color: status.index <= booking.status.index
                          ? Theme.of(context).colorScheme.primary
                          : null),
                  title: Text(status.name.toUpperCase()),
                )),
            const SizedBox(height: 16),
            if (booking.canCancel)
              FilledButton(
                  onPressed: () => _confirmCancel(context, booking),
                  child: const Text('Cancel booking')),
            if (kDebugMode) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  sl<LiveUpdates>().simulateStatusChange(
                    booking.id,
                    'CONFIRMED',
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Simulated live status change')),
                  );
                },
                icon: const Icon(Icons.sync),
                label: const Text('Simulate live status change'),
              ),
            ],
          ]));
    });
  }

  Future<void> _confirmCancel(BuildContext context, Booking booking) async {
    final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
              title: const Text('Cancel booking?'),
              content: const Text(
                  'This booking can no longer be completed after cancellation.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Keep booking')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Cancel booking')),
              ],
            ));
    if (confirm == true && context.mounted) {
      await context.read<BookingCubit>().cancel(booking.id);
    }
  }
}
