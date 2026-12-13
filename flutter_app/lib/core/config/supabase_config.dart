/// Runtime Supabase configuration injected via `--dart-define` or
/// `--dart-define-from-file=.env`.
///
/// Never embed Supabase `service_role` or secret keys in the Flutter client.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  static const String profileImagesBucket = 'profile-images';
  static const int maxProfileImageBytes = 5 * 1024 * 1024; // 5 MB

  static bool get isConfigured =>
      url.trim().isNotEmpty &&
      publishableKey.trim().isNotEmpty &&
      !url.contains('YOUR_PROJECT_REF');
}
