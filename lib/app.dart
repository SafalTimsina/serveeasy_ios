import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/services/presentation/cubit/service_cubit.dart';
import 'features/bookings/presentation/cubit/booking_cubit.dart';
import 'features/auth/data/repositories/mock_auth_repository.dart';
import 'features/services/data/repositories/mock_service_repository.dart';
import 'features/bookings/data/repositories/mock_booking_repository.dart';
import 'core/platform/native_channels.dart';
import 'core/network/live_updates.dart';
import 'injection.dart';
import 'dart:async';

class ServeEasyApp extends StatefulWidget {
  const ServeEasyApp({super.key});

  @override
  State<ServeEasyApp> createState() => _ServeEasyAppState();
}

class _ServeEasyAppState extends State<ServeEasyApp> {
  StreamSubscription<String>? _deepLinkSubscription;
  StreamSubscription<Map<String, dynamic>>? _pushSubscription;

  @override
  void initState() {
    super.initState();
    if (sl.isRegistered<NativeChannels>()) {
      final channels = sl<NativeChannels>();
      _deepLinkSubscription = channels.deepLinks().listen(_openDeepLink);
      _pushSubscription = channels.pushNotifications().listen((payload) {
        final link = payload['deep_link']?.toString();
        if (link != null) _openDeepLink(link);
      });
    }
  }

  void _openDeepLink(String link) {
    final uri = Uri.tryParse(link);
    if (uri == null) return;
    if (uri.scheme == 'serveeasy' &&
        uri.host == 'bookings' &&
        uri.pathSegments.isNotEmpty) {
      appRouter.go('/bookings/${uri.pathSegments.first}');
    }
  }

  @override
  void dispose() {
    _deepLinkSubscription?.cancel();
    _pushSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
            create: (_) => AuthCubit(
                  MockAuthRepository(),
                  nativeChannels: sl.isRegistered<NativeChannels>()
                      ? sl<NativeChannels>()
                      : null,
                )),
        BlocProvider(create: (_) => ServiceCubit(MockServiceRepository())),
        BlocProvider(
            create: (_) => BookingCubit(
                  MockBookingRepository(),
                  liveUpdates:
                      sl.isRegistered<LiveUpdates>() ? sl<LiveUpdates>() : null,
                )),
      ],
      child: MaterialApp.router(
        title: 'ServeEasy',
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        routerConfig: appRouter,
      ),
    );
  }
}
