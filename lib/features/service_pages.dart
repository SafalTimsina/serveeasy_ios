import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:serveeasy_ios/core/insets.dart';
import 'package:serveeasy_ios/core/state/app_cubits.dart';
import 'package:serveeasy_ios/features/services/domain/service.dart';
import 'package:serveeasy_ios/features/services/data/mock_repository.dart';
import 'package:serveeasy_ios/injection.dart';
import 'package:serveeasy_ios/features/app_pages.dart';
import 'package:serveeasy_ios/features/booking_pages.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:serveeasy_ios/core/platform/native_channels.dart';
import 'dart:async';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});
  final int initialIndex;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index;
  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final pages = const [
      ServiceListPage(),
      NearbyMapPage(),
      BookingsPage(),
      ProfilePage()
    ];
    if (MediaQuery.sizeOf(context).width >= 600) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (value) => setState(() => _index = value),
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  label: Text('Services')),
              NavigationRailDestination(
                  icon: Icon(Icons.map_outlined), label: Text('Nearby')),
              NavigationRailDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  label: Text('Bookings')),
              NavigationRailDestination(
                  icon: Icon(Icons.person_outline), label: Text('Profile')),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: pages[_index]),
        ]),
      );
    }
    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.grid_view_outlined), label: 'Services'),
          NavigationDestination(
              icon: Icon(Icons.map_outlined), label: 'Nearby'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined), label: 'Bookings'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}

class ServiceListPage extends StatefulWidget {
  const ServiceListPage({super.key});
  @override
  State<ServiceListPage> createState() => _ServiceListPageState();
}

class _ServiceListPageState extends State<ServiceListPage> {
  bool _loading = true;
  bool _offline = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  final _searchController = TextEditingController();
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() async {
      await context.read<ServiceCubit>().load();
      if (mounted) setState(() => _loading = false);
    });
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
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: const Text('Explore services'), actions: [
          IconButton(
              tooltip: 'Filter services',
              onPressed: _showFilter,
              icon: const Icon(Icons.tune)),
        ]),
        body: Column(children: [
          if (_offline)
            const MaterialBanner(
              content: Text('Offline — showing cached data'),
              actions: [SizedBox.shrink()],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchController,
              key: const Key('serviceSearch'),
              decoration: const InputDecoration(
                labelText: 'Search services',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                context.read<ServiceCubit>().setFilters(query: value);
                context.read<ServiceCubit>().load();
              },
            ),
          ),
          Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : BlocBuilder<ServiceCubit, List<ServiceItem>>(
                      builder: (_, services) {
                      if (services.isEmpty)
                        return const Center(
                            child: Text('No services match your filters'));
                      return RefreshIndicator(
                        onRefresh: () => context.read<ServiceCubit>().load(),
                        child: LayoutBuilder(builder: (context, constraints) {
                          final columns = constraints.maxWidth > 900
                              ? 3
                              : constraints.maxWidth > 600
                                  ? 2
                                  : 1;
                          return GridView.builder(
                            padding: AppInsets.page,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 1.15),
                            itemCount: services.length,
                            itemBuilder: (_, index) =>
                                _ServiceCard(service: services[index]),
                          );
                        }),
                      );
                    })),
        ]));
  }

  void _showFilter() {
    showModalBottomSheet<void>(
        context: context,
        builder: (_) => Padding(
            padding: AppInsets.page,
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Category',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Wrap(
                      spacing: 8,
                      children: ['Cleaning', 'Plumbing', 'Beauty']
                          .map((category) => ActionChip(
                              label: Text(category),
                              onPressed: () {
                                context
                                    .read<ServiceCubit>()
                                    .setFilters(category: category);
                                context.read<ServiceCubit>().load();
                                Navigator.pop(context);
                              }))
                          .toList()),
                  const SizedBox(height: 12),
                  OutlinedButton(
                      onPressed: () {
                        context.read<ServiceCubit>().setFilters(category: '');
                        context.read<ServiceCubit>().load();
                        Navigator.pop(context);
                      },
                      child: const Text('Clear filter')),
                ])));
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service});
  final ServiceItem service;
  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: () =>
                Navigator.of(context).pushNamed('/services/${service.id}'),
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(child: Icon(_iconFor(service.category))),
                      const SizedBox(height: 12),
                      Text(service.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text(service.category),
                      Text(
                          '\$${service.price.toStringAsFixed(0)} · ${service.duration} min',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ]))),
      );
  IconData _iconFor(String category) => switch (category) {
        'Cleaning' => Icons.cleaning_services,
        'Plumbing' => Icons.plumbing,
        _ => Icons.content_cut
      };
}

class ServiceDetailPage extends StatelessWidget {
  const ServiceDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final service = sl<MockServiceRepository>().getById(id);
    return Scaffold(
        appBar: AppBar(title: Text(service.name)),
        body: ListView(padding: AppInsets.page, children: [
          Container(
              height: 180,
              decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.handyman, size: 64)),
          const SizedBox(height: 20),
          Text(service.name, style: Theme.of(context).textTheme.headlineSmall),
          Text(
              '\$${service.price.toStringAsFixed(0)} · ${service.duration} minutes'),
          const SizedBox(height: 16),
          Text(service.description),
          const SizedBox(height: 24),
          FilledButton(
              onPressed: () => Navigator.of(context)
                  .pushNamed('/bookings/create', arguments: service),
              child: const Text('Book this service')),
        ]));
  }
}

class NearbyMapPage extends StatefulWidget {
  const NearbyMapPage({super.key});

  @override
  State<NearbyMapPage> createState() => _NearbyMapPageState();
}

class _NearbyMapPageState extends State<NearbyMapPage> {
  final List<String> _providers = const [
    'Premium Home Cleaning',
    'Expert Plumbing Repair',
    'Mobile Hair Styling',
  ];

  @override
  void initState() {
    super.initState();
    sl<NativeChannels>().requestLocationPermission();
  }

  @override
  void dispose() {
    sl<NativeChannels>().stopLocationUpdates();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nearby providers')),
      body: Column(children: [
        SizedBox(
            height: 300,
            child: defaultTargetPlatform == TargetPlatform.iOS
                ? const UiKitView(
                    viewType: 'serveeasy/map',
                    layoutDirection: TextDirection.ltr)
                : const Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.map, size: 64),
                    SizedBox(height: 8),
                    Text('Native MapKit platform view'),
                  ]))),
        Expanded(
            child: ListView(
          children: _providers
              .map((name) => ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.place)),
                  title: Text(name),
                  subtitle: const Text('Provider nearby')))
              .toList(),
        )),
      ]),
    );
  }
}
