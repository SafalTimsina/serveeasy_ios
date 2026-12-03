import 'package:get_it/get_it.dart';

final sl = GetIt.instance;

Future<void> configureDependencies() async {
  // core: logger, dio, connectivity, ws client, hive boxes, channel wrappers
  // features: datasources -> repositories -> usecases -> blocs
  // Choose mock vs real repository using AppConfig.useMockApi.
}
