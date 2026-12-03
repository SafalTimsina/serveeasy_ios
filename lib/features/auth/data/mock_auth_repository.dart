import 'dart:async';
import 'package:serveeasy_ios/features/auth/domain/entities.dart';

class MockAuthRepository {
  User? _user;
  String? token;

  Future<User> register(String name, String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!email.contains('@')) throw ArgumentError('Invalid email');
    if (password.length < 8) throw ArgumentError('Password too short');
    _user = User(id: 'u1', name: name, email: email);
    token = 'mock-jwt-token';
    return _user!;
  }

  Future<User> login(String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (email != 'demo@serveeasy.app' || password != 'password1') {
      throw ArgumentError('Invalid credentials');
    }
    _user = const User(
        id: 'u1', name: 'Demo Customer', email: 'demo@serveeasy.app');
    token = 'mock-jwt-token';
    return _user!;
  }

  Future<void> logout() async {
    token = null;
    _user = null;
  }

  Future<User?> restoreUser() async {
    if (token == null) token = 'restored-jwt';
    _user ??= const User(
        id: 'u1', name: 'Demo Customer', email: 'demo@serveeasy.app');
    return _user;
  }
}
