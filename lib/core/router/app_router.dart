import 'package:go_router/go_router.dart';
import 'package:serveeasy_ios/core/presentation/main_shell.dart';
import 'package:serveeasy_ios/features/auth/presentation/pages/auth_pages.dart';
import 'package:serveeasy_ios/features/services/presentation/pages/service_pages.dart';
import 'package:serveeasy_ios/features/bookings/presentation/pages/booking_pages.dart';
import 'package:serveeasy_ios/features/services/domain/entities/service_item.dart';

class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const services = '/services';
  static const nearby = '/nearby';
  static const bookings = '/bookings';
  static const profile = '/profile';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashPage()),
    GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginPage()),
    GoRoute(path: AppRoutes.register, builder: (_, __) => const RegisterPage()),
    GoRoute(
        path: AppRoutes.services,
        builder: (_, __) => const MainShell(initialIndex: 0)),
    GoRoute(
        path: AppRoutes.nearby,
        builder: (_, __) => const MainShell(initialIndex: 1)),
    GoRoute(
        path: AppRoutes.bookings,
        builder: (_, __) => const MainShell(initialIndex: 2)),
    GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const MainShell(initialIndex: 3)),
    GoRoute(
        path: '/services/:id',
        builder: (_, state) =>
            ServiceDetailPage(id: state.pathParameters['id']!)),
    GoRoute(
        path: '/bookings/create',
        builder: (_, state) {
          final extra = state.extra;
          final service = extra is ServiceItem
              ? extra
              : const ServiceItem(
                  id: 's1',
                  name: 'Premium Home Cleaning',
                  category: 'Cleaning',
                  description: 'Complete cleaning for apartments and homes.',
                  price: 89,
                  duration: 120,
                  latitude: -33.8688,
                  longitude: 151.2093);
          return BookingCreatePage(service: service);
        }),
    GoRoute(
        path: '/bookings/:id',
        builder: (_, state) =>
            BookingDetailPage(id: state.pathParameters['id']!)),
  ],
);
