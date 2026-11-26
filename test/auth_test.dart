import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/app/router.dart';
import 'package:hapag_plan/app/routes.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/features/auth/application/auth_provider.dart';
import 'package:hapag_plan/features/auth/data/auth_repository.dart';
import 'package:hapag_plan/features/auth/presentation/sign_in_screen.dart';
import 'package:hapag_plan/features/onboarding/presentation/splash_screen.dart';
import 'package:hapag_plan/features/recipes/application/recipe_browser_provider.dart';
import 'package:hapag_plan/main.dart';

const _ana = AppUser(id: 'u1', email: 'ana@example.com', name: 'Ana Santos');

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.currentUser});

  final _changes = StreamController<AppUser?>.broadcast();

  /// Thrown by the next sign-in instead of signing in.
  SignInError? nextError;
  int signOuts = 0;

  @override
  AppUser? currentUser;

  @override
  bool get canSignIn => true;

  @override
  Stream<AppUser?> get changes => _changes.stream;

  @override
  Future<void> signInWithGoogle() async {
    if (nextError case final error?) {
      nextError = null;
      throw SignInException(error);
    }
    currentUser = _ana;
    _changes.add(_ana);
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    currentUser = null;
    _changes.add(null);
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<ProviderContainer> pumpApp(
    WidgetTester tester,
    FakeAuthRepository auth,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: const HapagPlanApp(),
      ),
    );
    await tester.pump(SplashScreen.firstFrameFallback);
    await tester.pump(SplashScreen.duration);
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(HapagPlanApp)));
  }

  testWidgets('signed out: sign in, then onboarding with the Google name', (
    tester,
  ) async {
    await pumpApp(tester, FakeAuthRepository());
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Welcome to HapagPlan'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Ana'), findsOneWidget);
  });

  testWidgets('a cancelled or offline sign-in explains and stays put', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await pumpApp(tester, auth);

    auth.nextError = SignInError.cancelled;
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(
      find.text(SignInScreen.messageFor(SignInError.cancelled)),
      findsOneWidget,
    );

    auth.nextError = SignInError.offline;
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Can’t reach the internet'), findsOneWidget);
    expect(find.byType(SignInScreen), findsOneWidget);

    // Trying again works and clears the message.
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsNothing);
  });

  testWidgets('signed-out users can’t open other screens', (tester) async {
    final container = await pumpApp(tester, FakeAuthRepository());
    container.read(routerProvider).go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('signed in and onboarded: the splash opens Home', (tester) async {
    final auth = FakeAuthRepository(currentUser: _ana);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
    );
    addTearDown(container.dispose);
    container
        .read(savedProfileProvider.notifier)
        .save(const UserProfile(name: 'Ana', householdSize: 4));

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HapagPlanApp(),
      ),
    );
    await tester.pump(SplashScreen.firstFrameFallback);
    await tester.pump(SplashScreen.duration);
    await tester.pumpAndSettle();
    expect(find.text('Hello, Ana 👋'), findsOneWidget);
  });

  testWidgets('settings shows the account and signs out', (tester) async {
    final auth = FakeAuthRepository(currentUser: _ana);
    final container = await pumpApp(tester, auth);
    container
        .read(savedProfileProvider.notifier)
        .save(const UserProfile(name: 'Ana', householdSize: 4));
    container.read(favoriteRecipesProvider.notifier).toggle('pinakbet');
    container.read(routerProvider).go(AppRoutes.settings);
    await tester.pumpAndSettle();

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Ana Santos'), findsOneWidget);
    expect(find.text('ana@example.com'), findsOneWidget);

    // Cancelling keeps you signed in.
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(auth.signOuts, 0);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(auth.signOuts, 1);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(container.read(savedProfileProvider), isNull);
    expect(container.read(favoriteRecipesProvider), isEmpty);
  });

  test('builds without Supabase have no sign-in', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(authRepositoryProvider).canSignIn, isFalse);
    expect(container.read(authUserProvider), isNotNull);
  });

  test('first name from the Google name', () {
    expect(_ana.firstName, 'Ana');
    expect(const AppUser(id: 'x').firstName, '');
    expect(const AppUser(id: 'x', name: '  Bea  Cruz ').firstName, 'Bea');
  });
}
