/// Build-time settings, read from `config/supabase.json`:
///
///     flutter run --dart-define-from-file=config/supabase.json
///
/// Without that file the app runs on its built-in sample data, with no
/// sign-in (that's how the tests run). Only public values go here: the
/// Supabase URL, the publishable (anon) key and the Google Web client ID.
/// Never the service-role key or a client secret.
abstract final class Env {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// The OAuth client of type "Web application" that Supabase's Google
  /// provider uses. Android sign-in asks Google for an ID token for it.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
