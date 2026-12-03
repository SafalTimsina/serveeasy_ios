import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const services = '/services';
  static const nearby = '/nearby';
  static const bookings = '/bookings';
  static const profile = '/profile';
}

// TODO: add routes per feature, redirect on auth state, and handle
// the deep link serveeasy://bookings/{id}.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) =>
          const Scaffold(body: Center(child: Text('ServeEasy'))),
    ),
  ],
);
