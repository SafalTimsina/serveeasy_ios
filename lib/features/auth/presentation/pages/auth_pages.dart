import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:serveeasy_ios/core/insets.dart';
import 'package:serveeasy_ios/features/auth/presentation/cubit/auth_cubit.dart';
import 'dart:async';
import 'package:go_router/go_router.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _sessionTimer;

  @override
  void initState() {
    super.initState();
    _sessionTimer = Timer(const Duration(milliseconds: 500), () async {
      if (!mounted) return;
      final authenticated = await context.read<AuthCubit>().restoreSession();
      if (!mounted) return;
      context.go(authenticated ? '/services' : '/login');
    });
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colors.primary, colors.tertiary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(
              radius: 54,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              child: const Icon(
                Icons.handyman_rounded,
                size: 58,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'ServeEasy',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Local help, made easy',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
            ),
          ]),
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(text: 'demo@serveeasy.app');
  final _password = TextEditingController(text: 'password1');
  bool _loading = false;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: Center(
          child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
            padding: AppInsets.page,
            child: Form(
              key: _form,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Welcome back',
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.bold)),
                    Text(
                      'Sign in to discover trusted local services.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                        key: const Key('emailField'),
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder()),
                        validator: (value) =>
                            value != null && value.contains('@')
                                ? null
                                : 'Enter a valid email'),
                    const SizedBox(height: 16),
                    TextFormField(
                        key: const Key('passwordField'),
                        controller: _password,
                        obscureText: true,
                        decoration: const InputDecoration(
                            labelText: 'Password',
                            prefixIcon: Icon(Icons.lock_outline),
                            border: OutlineInputBorder()),
                        validator: (value) => value != null && value.length >= 8
                            ? null
                            : 'Password must be at least 8 characters'),
                    const SizedBox(height: 24),
                    FilledButton(
                        onPressed: _loading
                            ? null
                            : () async {
                                if (!_form.currentState!.validate()) return;
                                setState(() => _loading = true);
                                final ok = await context
                                    .read<AuthCubit>()
                                    .login(_email.text.trim(), _password.text);
                                if (!mounted) return;
                                setState(() => _loading = false);
                                if (ok) {
                                  if (context.mounted) context.go('/services');
                                } else {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text('Sign-in failed')));
                                  }
                                }
                              },
                        child: _loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Sign in')),
                    TextButton(
                        onPressed: () => context.push('/register'),
                        child: const Text('Create an account')),
                  ]),
            )),
      )),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Create account')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _form,
              child: ListView(
                padding: AppInsets.page,
                children: [
                  Icon(
                    Icons.person_add_alt_1,
                    size: 48,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Join ServeEasy',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Name')),
                  const SizedBox(height: 16),
                  TextFormField(
                      controller: _email,
                      decoration: const InputDecoration(labelText: 'Email')),
                  const SizedBox(height: 16),
                  TextFormField(
                      controller: _password,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password')),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () async {
                      if (_name.text.isEmpty ||
                          !_email.text.contains('@') ||
                          _password.text.length < 8) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Check all fields')));
                        return;
                      }
                      final ok = await context
                          .read<AuthCubit>()
                          .register(_name.text, _email.text, _password.text);
                      if (ok && context.mounted) context.go('/services');
                    },
                    child: const Text('Register'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: AppInsets.page,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colors.primaryContainer, colors.tertiaryContainer],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  child: const Icon(Icons.person, size: 40),
                ),
                const SizedBox(height: 16),
                Text(
                  user?.name ?? 'Demo Customer',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  user?.email ?? 'demo@serveeasy.app',
                  style: TextStyle(color: colors.onPrimaryContainer),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          ListTile(
              tileColor: colors.secondaryContainer,
              shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14))),
              leading:
                  Icon(Icons.notifications_outlined, color: colors.secondary),
              title: const Text('Notifications'),
              subtitle: const Text('Booking updates enabled')),
          const SizedBox(height: 8),
          ListTile(
              tileColor: colors.tertiaryContainer,
              shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14))),
              leading: Icon(Icons.palette_outlined, color: colors.tertiary),
              title: const Text('Appearance'),
              subtitle: const Text('System theme')),
          const Divider(),
          OutlinedButton.icon(
            onPressed: () async {
              await context.read<AuthCubit>().logout();
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
