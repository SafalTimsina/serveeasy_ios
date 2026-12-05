import 'package:equatable/equatable.dart';

class ServiceItem extends Equatable {
  const ServiceItem({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.price,
    required this.duration,
    required this.latitude,
    required this.longitude,
    this.active = true,
  });
  final String id;
  final String name;
  final String category;
  final String description;
  final double price;
  final int duration;
  final double latitude;
  final double longitude;
  final bool active;

  factory ServiceItem.fromJson(Map<String, dynamic> json) => ServiceItem(
        id: json['id'].toString(),
        name: json['name'] as String,
        category: json['category'] as String,
        description: json['description'] as String,
        price: (json['price'] as num).toDouble(),
        duration: json['duration'] as int,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        active: json['active'] as bool? ?? true,
      );

  @override
  List<Object?> get props => [id, name, category, price, active];
}
