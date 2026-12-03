import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:serveeasy_ios/features/app_pages.dart';
import 'package:serveeasy_ios/core/state/app_cubits.dart';
import 'package:serveeasy_ios/features/auth/data/mock_auth_repository.dart';

void main() {
  testWidgets('login form validates email and password', (tester) async {
    await tester.pumpWidget(BlocProvider(
      create: (_) => AuthCubit(MockAuthRepository()),
      child: const MaterialApp(home: LoginPage()),
    ));

    await tester.enterText(find.byKey(const Key('emailField')), 'invalid');
    await tester.enterText(find.byKey(const Key('passwordField')), 'short');
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Password must be at least 8 characters'), findsOneWidget);
  });
}
