import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:serveeasy_ios/core/insets.dart';
import 'package:serveeasy_ios/core/theme/app_theme.dart';
import 'package:serveeasy_ios/features/services/presentation/cubit/service_cubit.dart';
import 'package:serveeasy_ios/features/services/domain/entities/service_item.dart';
import 'package:serveeasy_ios/features/services/data/repositories/mock_service_repository.dart';
import 'package:serveeasy_ios/injection.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import 'package:go_router/go_router.dart';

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
    final cubit = context.read<ServiceCubit>();
    Future<void>.microtask(() async {
      await cubit.load();
      if (!mounted) return;
      setState(() => _loading = false);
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
                      if (services.isEmpty) {
                        return const Center(
                            child: Text('No services match your filters'));
                      }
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
  Widget build(BuildContext context) {
    final categoryColor = AppTheme.categoryColor(service.category);
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: categoryColor.withValues(alpha: 0.08),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          onTap: () => context.push('/services/${service.id}'),
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: categoryColor.withValues(alpha: 0.18),
                      foregroundColor: categoryColor,
                      child: Icon(AppTheme.categoryIcon(service.category)),
                    ),
                    const SizedBox(height: 12),
                    Text(service.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Row(
                      children: [
                        Chip(
                          avatar: Icon(
                            AppTheme.categoryIcon(service.category),
                            size: 16,
                            color: categoryColor,
                          ),
                          label: Text(service.category),
                          visualDensity: VisualDensity.compact,
                        ),
                        const Spacer(),
                        Icon(
                          Icons.payments_outlined,
                          size: 17,
                          color: colors.tertiary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '\$${service.price.toStringAsFixed(0)}',
                          style: TextStyle(
                            color: colors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${service.duration} min',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ]))),
    );
  }
}

class ServiceDetailPage extends StatelessWidget {
  const ServiceDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final service = sl<MockServiceRepository>().getById(id);
    final categoryColor = AppTheme.categoryColor(service.category);
    return Scaffold(
        appBar: AppBar(title: Text(service.name)),
        body: ListView(padding: AppInsets.page, children: [
          Container(
              height: 180,
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      categoryColor,
                      Theme.of(context).colorScheme.primary,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16)),
              child: Icon(
                AppTheme.categoryIcon(service.category),
                size: 64,
                color: Colors.white,
              )),
          const SizedBox(height: 20),
          Text(service.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Chip(
            avatar: Icon(
              AppTheme.categoryIcon(service.category),
              size: 18,
              color: categoryColor,
            ),
            label: Text(service.category),
            visualDensity: VisualDensity.compact,
          ),
          Text(
              '\$${service.price.toStringAsFixed(0)} · ${service.duration} minutes'),
          const SizedBox(height: 16),
          Text(service.description),
          const SizedBox(height: 24),
          FilledButton(
              onPressed: () => context.push('/bookings/create', extra: service),
              child: const Text('Book this service')),
        ]));
  }
}
