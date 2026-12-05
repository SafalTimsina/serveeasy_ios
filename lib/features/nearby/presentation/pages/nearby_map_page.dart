import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:serveeasy_ios/core/platform/native_channels.dart';
import 'package:serveeasy_ios/core/theme/app_theme.dart';
import 'package:serveeasy_ios/features/services/domain/entities/service_item.dart';
import 'package:serveeasy_ios/features/services/presentation/cubit/service_cubit.dart';
import 'package:serveeasy_ios/injection.dart';

class NearbyMapPage extends StatefulWidget {
  const NearbyMapPage({super.key});

  @override
  State<NearbyMapPage> createState() => _NearbyMapPageState();
}

class _NearbyMapPageState extends State<NearbyMapPage> {
  String? _selectedServiceId;
  bool _loadingServices = true;

  @override
  void initState() {
    super.initState();
    sl<NativeChannels>().requestLocationPermission();
    final serviceCubit = context.read<ServiceCubit>();
    if (serviceCubit.state.isNotEmpty) {
      _loadingServices = false;
    } else {
      Future<void>.microtask(() async {
        await serviceCubit.load();
        if (mounted) setState(() => _loadingServices = false);
      });
    }
  }

  @override
  void dispose() {
    sl<NativeChannels>().stopLocationUpdates();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby providers'),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ),
      body: BlocBuilder<ServiceCubit, List<ServiceItem>>(
        builder: (context, services) => Column(
          children: [
            SizedBox(
              height: 300,
              child: _buildMap(context, services),
            ),
            Expanded(child: _buildProviderList(context, services)),
          ],
        ),
      ),
    );
  }

  Widget _buildMap(BuildContext context, List<ServiceItem> services) {
    if (kIsWeb) {
      final colors = Theme.of(context).colorScheme;
      return FlutterMap(
        options: const MapOptions(
          initialCenter: LatLng(27.7172, 85.3240),
          initialZoom: 13,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.serveeasy.serveeasy_ios',
          ),
          MarkerLayer(
            markers: services.map(
              (service) {
                final selected = service.id == _selectedServiceId;
                return Marker(
                  point: LatLng(service.latitude, service.longitude),
                  width: 48,
                  height: 52,
                  child: Tooltip(
                    message: service.name,
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _selectedServiceId = service.id),
                      child: Icon(
                        Icons.location_on,
                        color: selected
                            ? colors.primary
                            : AppTheme.categoryColor(service.category),
                        size: selected ? 48 : 40,
                      ),
                    ),
                  ),
                );
              },
            ).toList(),
          ),
          const SimpleAttributionWidget(
            source: Text('OpenStreetMap contributors'),
          ),
        ],
      );
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return const UiKitView(
        viewType: 'serveeasy/map',
        layoutDirection: TextDirection.ltr,
      );
    }

    return const Center(child: Text('Map is available on iOS and web.'));
  }

  Widget _buildProviderList(
    BuildContext context,
    List<ServiceItem> services,
  ) {
    if (_loadingServices) {
      return const Center(child: CircularProgressIndicator());
    }
    if (services.isEmpty) {
      return const Center(child: Text('No nearby providers found.'));
    }

    final colors = Theme.of(context).colorScheme;
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: services.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final service = services[index];
        final selected = service.id == _selectedServiceId;
        final categoryColor = AppTheme.categoryColor(service.category);
        return Card(
          color: selected ? colors.primaryContainer : colors.surface,
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            selected: selected,
            leading: CircleAvatar(
              backgroundColor: categoryColor.withValues(alpha: 0.15),
              child: Icon(
                AppTheme.categoryIcon(service.category),
                color: categoryColor,
              ),
            ),
            title: Text(
              service.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${service.category} · ${service.duration} min · '
              '\$${service.price.toStringAsFixed(0)}',
            ),
            trailing: Icon(
              selected ? Icons.check_circle : Icons.chevron_right,
              color: selected ? colors.primary : categoryColor,
            ),
            onTap: () => setState(() => _selectedServiceId = service.id),
          ),
        );
      },
    );
  }
}
