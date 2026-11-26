import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock/mock_providers.dart';
import '../features/auth/application/auth_provider.dart';
import 'routes.dart';

/// Where the app opens after the splash, and after signing in: sign-in
/// when signed out, onboarding until a profile is saved, else Home.
String startRouteFor({required bool signedIn, required bool onboarded}) {
  if (!signedIn) return AppRoutes.signIn;
  return onboarded ? AppRoutes.home : AppRoutes.onboardingProfile;
}

final startRouteProvider = Provider<String>(
  (ref) => startRouteFor(
    signedIn: ref.watch(authUserProvider) != null,
    onboarded: ref.watch(savedProfileProvider) != null,
  ),
);
