import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_reset.dart';
import '../../../core/config/env.dart';
import '../data/auth_repository.dart';

/// Supabase when `config/supabase.json` was passed to the build (main()
/// has then initialised it), else the local no-sign-in repository.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (!Env.hasSupabase) return const LocalAuthRepository();
  return SupabaseAuthRepository(
    Supabase.instance.client.auth,
    googleWebClientId: Env.googleWebClientId,
  );
});

/// The signed-in user, or null when signed out.
final authUserProvider = NotifierProvider<AuthUserNotifier, AppUser?>(
  AuthUserNotifier.new,
);

class AuthUserNotifier extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    final repository = ref.watch(authRepositoryProvider);
    final subscription = repository.changes.listen((user) => state = user);
    ref.onDispose(subscription.cancel);
    return repository.currentUser;
  }

  /// Throws [SignInException].
  Future<void> signInWithGoogle() async {
    final repository = ref.read(authRepositoryProvider);
    await repository.signInWithGoogle();
    // Don't wait for the change stream: the router redirects on this.
    state = repository.currentUser;
  }

  /// Signs out and clears this phone's copy of the user's data.
  Future<void> signOut() async {
    final repository = ref.read(authRepositoryProvider);
    await repository.signOut();
    resetAppData(ref.invalidate);
    state = repository.currentUser;
  }
}
