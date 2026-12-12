import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kipsy/core/router/app_router.dart';
import 'package:kipsy/features/auth/presentation/login_screen.dart';
import 'package:kipsy/features/auth/presentation/profile_setup_screen.dart';
import 'package:kipsy/features/auth/presentation/register_screen.dart';
import 'package:kipsy/features/auth/presentation/welcome_screen.dart';
import 'package:kipsy/features/home/presentation/home_screen.dart';

void main() {
  testWidgets('welcome offers email, Google, and Facebook options', (
    tester,
  ) async {
    final router = _testRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Continue with email'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Facebook'), findsOneWidget);

    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'ada@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Make it yours.'), findsOneWidget);
  });

  testWidgets('signup collects profile details before opening home', (
    tester,
  ) async {
    final router = _testRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'ada@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Make it yours.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'ab');
    await tester.enterText(find.byType(TextFormField).at(1), 'Ada Lovelace');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(
      find.text('Use 3-20 lowercase letters, numbers, or underscores'),
      findsOneWidget,
    );
    expect(find.text('Make it yours.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Ada_123');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(
      find.text('Use 3-20 lowercase letters, numbers, or underscores'),
      findsOneWidget,
    );
    expect(find.text('Make it yours.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'ada_123');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome, Ada Lovelace!'), findsOneWidget);
    expect(find.text('@ada_123'), findsOneWidget);
  });
}

GoRouter _testRouter() {
  return GoRouter(
    initialLocation: AppRoutes.welcome,
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.profileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) {
          final extra = state.extra;
          final profile = extra is Map ? extra : const {};
          final displayName = profile['displayName'];
          final username = profile['username'];
          return HomeScreen(
            displayName: displayName is String ? displayName : null,
            username: username is String ? username : null,
          );
        },
      ),
    ],
  );
}
