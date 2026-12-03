class AppConfig {
  static const bool useMockApi =
      bool.fromEnvironment('USE_MOCK', defaultValue: true);
  static const String baseUrl =
      String.fromEnvironment('BASE_URL', defaultValue: 'http://localhost:3000');
  static const String wsUrl = String.fromEnvironment('WS_URL',
      defaultValue: 'ws://localhost:3000/ws/bookings');
}
