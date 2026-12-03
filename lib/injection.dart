import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:serveeasy_ios/features/services/data/mock_repository.dart';
import 'package:serveeasy_ios/features/bookings/data/mock_repository.dart';
import 'package:serveeasy_ios/features/auth/data/mock_auth_repository.dart';
import 'package:serveeasy_ios/core/platform/native_channels.dart';
import 'package:serveeasy_ios/core/network/mock_api.dart';
import 'package:serveeasy_ios/core/network/live_updates.dart';
import 'package:serveeasy_ios/core/network/api_client.dart';

final sl = GetIt.instance;

Future<void> configureDependencies() async {
  await Hive.initFlutter();
  sl.registerLazySingleton<NativeChannels>(() => NativeChannels());
  sl.registerLazySingleton<LiveUpdates>(() => LiveUpdates());
  sl.registerLazySingleton<ApiClient>(() => ApiClient(
        nativeTokenReader: () => sl<NativeChannels>().readToken(),
      ));
  sl.registerLazySingleton<MockApiRouter>(() => MockApiRouter());
  sl.registerLazySingleton<MockAuthRepository>(() => MockAuthRepository());
  sl.registerLazySingleton<MockServiceRepository>(
      () => MockServiceRepository());
  sl.registerLazySingleton<MockBookingRepository>(
      () => MockBookingRepository());
}
