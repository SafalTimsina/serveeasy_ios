import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:serveeasy_ios/features/services/data/repositories/mock_service_repository.dart';
import 'package:serveeasy_ios/features/services/domain/entities/service_item.dart';

class ServiceCubit extends Cubit<List<ServiceItem>> {
  ServiceCubit(this.repository) : super(const []);

  final MockServiceRepository repository;
  String query = '';
  String category = '';
  double? maxPrice;

  Future<void> load() async {
    emit(await repository.getServices(
      query: query,
      category: category,
      maxPrice: maxPrice,
    ));
  }

  void setFilters({String? query, String? category, double? maxPrice}) {
    this.query = query ?? this.query;
    this.category = category ?? this.category;
    this.maxPrice = maxPrice;
  }
}
