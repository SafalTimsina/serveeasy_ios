import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:serveeasy_ios/core/insets.dart';
import 'package:serveeasy_ios/core/theme/app_theme.dart';
import 'package:serveeasy_ios/features/bookings/presentation/cubit/booking_cubit.dart';
import 'package:serveeasy_ios/features/bookings/domain/entities/booking.dart';
import 'package:serveeasy_ios/features/services/domain/entities/service_item.dart';
import 'package:serveeasy_ios/core/platform/native_channels.dart';
import 'package:serveeasy_ios/injection.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:serveeasy_ios/core/network/live_updates.dart';
import 'package:go_router/go_router.dart';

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
  Widget build(BuildContext context) {
    final serviceColor = AppTheme.categoryColor(widget.service.category);
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a time')),
      body: ListView(padding: AppInsets.page, children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                serviceColor,
                Theme.of(context).colorScheme.primary,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                foregroundColor: Colors.white,
                child: Icon(AppTheme.categoryIcon(widget.service.category)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.service.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      '\$${widget.service.price.toStringAsFixed(0)} · '
                      '${widget.service.duration} min',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
              final booking = await context
                  .read<BookingCubit>()
                  .create(widget.service.id, widget.service.name, _date, _time);
              if (booking != null && context.mounted) {
                await sl<NativeChannels>().requestNotificationPermission();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Booking created')));
                context.go('/bookings/${booking.id}');
              }
            },
            child: const Text('Confirm booking')),
      ]),
    );
  }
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
    final cubit = context.read<BookingCubit>();
    Future<void>.microtask(cubit.load);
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
            if (filtered.isEmpty) {
              return const Center(child: Text('No bookings in this category'));
            }
            return RefreshIndicator(
                onRefresh: () => context.read<BookingCubit>().load(),
                child: ListView.separated(
                  padding: AppInsets.page,
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (_, index) {
                    final booking = filtered[index];
                    final color = _bookingStatusColor(booking.status);
                    return Card(
                      child: ListTile(
                        key: ValueKey(booking.id),
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.14),
                          foregroundColor: color,
                          child: const Icon(Icons.event),
                        ),
                        title: Text(
                          booking.serviceName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${booking.time} · ${booking.status.name}',
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: color,
                        ),
                        onTap: () => context.push('/bookings/${booking.id}'),
                      ),
                    );
                  },
                ));
          })),
        ]),
      );
}

enum BookingStatusFilter { upcoming, completed, cancelled }

Color _bookingStatusColor(BookingStatus status) => switch (status) {
      BookingStatus.pending => Colors.amber.shade800,
      BookingStatus.confirmed => Colors.blue,
      BookingStatus.inProgress => Colors.deepPurple,
      BookingStatus.completed => Colors.teal,
      BookingStatus.cancelled => Colors.red,
    };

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
      final statusColor = _bookingStatusColor(booking.status);
      return Scaffold(
          appBar: AppBar(
            title: const Text('Booking details'),
            leading: IconButton(
              tooltip: 'Back to bookings',
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go('/bookings'),
            ),
          ),
          body: ListView(padding: AppInsets.page, children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: statusColor,
                    foregroundColor: Colors.white,
                    child: const Icon(Icons.event_available),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      booking.serviceName,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
                'Date: ${booking.date.day}/${booking.date.month}/${booking.date.year} at ${booking.time}'),
            const SizedBox(height: 24),
            ...BookingStatus.values.map((status) => ListTile(
                  leading: Icon(
                      status.index <= booking.status.index
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                      color: status.index <= booking.status.index
                          ? _bookingStatusColor(status)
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
