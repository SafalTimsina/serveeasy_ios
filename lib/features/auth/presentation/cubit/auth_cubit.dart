import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:serveeasy_ios/core/platform/native_channels.dart';
import 'package:serveeasy_ios/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:serveeasy_ios/features/auth/domain/entities/user.dart';

class AuthCubit extends Cubit<User?> {
  AuthCubit(this.repository, {this.nativeChannels}) : super(null);

  final MockAuthRepository repository;
  final NativeChannels? nativeChannels;

  Future<bool> login(String email, String password) async {
    try {
      emit(await repository.login(email, password));
      if (repository.token != null) {
        await nativeChannels?.saveToken(repository.token!);
      }
      return true;
    } catch (_) {
      emit(null);
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    try {
      emit(await repository.register(name, email, password));
      if (repository.token != null) {
        await nativeChannels?.saveToken(repository.token!);
      }
      return true;
    } catch (_) {
      emit(null);
      return false;
    }
  }

  Future<void> logout() async {
    await repository.logout();
    await nativeChannels?.deleteToken();
    emit(null);
  }

  Future<bool> restoreSession() async {
    final token = await nativeChannels?.readToken();
    if (token == null || token.isEmpty) {
      emit(null);
      return false;
    }
    final user = await repository.restoreUser();
    emit(user);
    return user != null;
  }
}
