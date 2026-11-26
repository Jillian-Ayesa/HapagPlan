import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The signed-in person, as far as the app needs to know.
@immutable
class AppUser {
  const AppUser({
    required this.id,
    this.email = '',
    this.name = '',
    this.photoUrl,
  });

  final String id;
  final String email;

  /// Full name from the Google account. May be empty.
  final String name;
  final String? photoUrl;

  /// "Ana" from "Ana Santos", for pre-filling onboarding.
  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  @override
  bool operator ==(Object other) =>
      other is AppUser &&
      other.id == id &&
      other.email == email &&
      other.name == name &&
      other.photoUrl == photoUrl;

  @override
  int get hashCode => Object.hash(id, email, name, photoUrl);
}

/// Why signing in didn't work.
enum SignInError {
  /// The user closed the Google account picker.
  cancelled,

  /// No connection, or Supabase couldn't be reached.
  offline,

  /// Google or Supabase isn't set up for this build.
  notConfigured,

  /// Anything else.
  failed,
}

class SignInException implements Exception {
  const SignInException(this.error, [this.detail]);

  final SignInError error;

  /// For logs only. Never shown to the user.
  final Object? detail;

  @override
  String toString() => 'SignInException(${error.name}, $detail)';
}

abstract interface class AuthRepository {
  /// False for builds without Supabase, which have no sign-in.
  bool get canSignIn;

  AppUser? get currentUser;

  /// Emits whenever someone signs in or out.
  Stream<AppUser?> get changes;

  /// Throws [SignInException].
  Future<void> signInWithGoogle();

  /// Signs out on this phone. Works offline.
  Future<void> signOut();
}

/// Builds without `config/supabase.json` (and the tests): always "signed
/// in" as a local user, so the app runs on its sample data.
class LocalAuthRepository implements AuthRepository {
  const LocalAuthRepository();

  static const user = AppUser(id: 'local');

  @override
  bool get canSignIn => false;

  @override
  AppUser? get currentUser => user;

  @override
  Stream<AppUser?> get changes => const Stream.empty();

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signOut() async {}
}

/// Native Google sign-in, then a Supabase session from Google's ID token.
/// Supabase keeps the session on the phone, so the user stays signed in
/// offline.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(
    this._auth, {
    required String googleWebClientId,
    GoogleSignIn? google,
  }) : _webClientId = googleWebClientId,
       _google = google ?? GoogleSignIn.instance;

  final GoTrueClient _auth;
  final String _webClientId;
  final GoogleSignIn _google;

  @override
  bool get canSignIn => true;

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Stream<AppUser?> get changes =>
      _auth.onAuthStateChange.map((s) => _toAppUser(s.session?.user));

  @override
  Future<void> signInWithGoogle() async {
    if (_webClientId.isEmpty) {
      throw const SignInException(
        SignInError.notConfigured,
        'No Web client ID',
      );
    }

    // Google puts the hashed nonce in the ID token; Supabase checks it
    // against the raw one, so a stolen token can't be replayed.
    final rawNonce = _randomNonce();
    final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

    final String idToken;
    try {
      await _google.initialize(
        serverClientId: _webClientId,
        nonce: hashedNonce,
      );
      final account = await _google.authenticate();
      final token = account.authentication.idToken;
      if (token == null) {
        throw const SignInException(SignInError.failed, 'No ID token');
      }
      idToken = token;
    } on GoogleSignInException catch (e) {
      throw SignInException(switch (e.code) {
        GoogleSignInExceptionCode.canceled => SignInError.cancelled,
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          SignInError.notConfigured,
        _ => SignInError.failed,
      }, e);
    }

    try {
      await _auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        nonce: rawNonce,
      );
    } on AuthRetryableFetchException catch (e) {
      throw SignInException(SignInError.offline, e);
    } on SocketException catch (e) {
      throw SignInException(SignInError.offline, e);
    } on AuthException catch (e) {
      throw SignInException(SignInError.failed, e);
    }
  }

  @override
  Future<void> signOut() async {
    // Supabase drops the local session first, then tells the server. The
    // server call fails offline, which is fine.
    try {
      await _auth.signOut();
    } on Exception catch (e) {
      debugPrint('Supabase sign-out: $e');
    }
    try {
      await _google.signOut();
    } on Exception catch (e) {
      debugPrint('Google sign-out: $e');
    }
  }

  static AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    final meta = user.userMetadata ?? const {};
    return AppUser(
      id: user.id,
      email: user.email ?? '',
      name: (meta['full_name'] ?? meta['name'] ?? '') as String,
      photoUrl: (meta['avatar_url'] ?? meta['picture']) as String?,
    );
  }

  static String _randomNonce() {
    final random = Random.secure();
    return base64Url.encode(List.generate(32, (_) => random.nextInt(256)));
  }
}
