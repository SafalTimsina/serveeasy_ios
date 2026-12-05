import 'package:hive_flutter/hive_flutter.dart';
import 'package:serveeasy_ios/features/services/domain/entities/service_item.dart';
import 'package:serveeasy_ios/core/logging/app_logger.dart';

class MockServiceRepository {
  static const _boxName = 'services_cache';
  final List<ServiceItem> _items = const [
    ServiceItem(
        id: 's1',
        name: 'Premium Home Cleaning',
        category: 'Cleaning',
        description: 'Complete cleaning for apartments and homes.',
        price: 89,
        duration: 120,
        latitude: 27.7172,
        longitude: 85.3240),
    ServiceItem(
        id: 's2',
        name: 'Expert Plumbing Repair',
        category: 'Plumbing',
        description: 'Leak fixes, taps, drains and general plumbing.',
        price: 65,
        duration: 60,
        latitude: 27.7215,
        longitude: 85.3188),
    ServiceItem(
        id: 's3',
        name: 'Mobile Hair Styling',
        category: 'Beauty',
        description: 'A professional hair styling session at your location.',
        price: 55,
        duration: 45,
        latitude: 27.7120,
        longitude: 85.3295),
  ];

  Future<List<ServiceItem>> getServices(
      {String query = '', String category = '', double? maxPrice}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    var result = _items
        .where((s) => s.active)
        .where((s) =>
            s.name.toLowerCase().contains(query.toLowerCase()) &&
            (category.isEmpty || s.category == category) &&
            (maxPrice == null || s.price <= maxPrice))
        .toList();
    try {
      final box = await Hive.openBox<String>(_boxName);
      await box.put(
          'services',
          result
              .map((s) =>
                  '${s.id}|${s.name}|${s.category}|${s.price}|${s.description}|${s.duration}|${s.latitude}|${s.longitude}')
              .join('\n'));
    } catch (error) {
      const AppLogger('ServiceRepository')
          .e('Local service cache unavailable', error);
    }
    return result;
  }

  ServiceItem getById(String id) => _items.firstWhere((s) => s.id == id);
  Future<List<String>> getSlots(String id, DateTime date) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return const ['09:00', '10:30', '13:00', '15:30', '17:00'];
  }
}
