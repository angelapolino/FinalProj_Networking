import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseAuthService {
  final SupabaseClient _client;

  SupabaseAuthService(this._client);

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  User? get currentUser => _client.auth.currentUser;

  Session? get currentSession => _client.auth.currentSession;

  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  /// Public registration ONLY accepts student fields.
  /// PostgreSQL trigger `handle_new_user()` forces `role = 'student'`
  /// regardless of any metadata passed by clients.
  Future<AuthResponse> registerStudent({
    required String email,
    required String password,
    required String fullName,
    required String studentNumber,
    required String course,
    required String yearLevel,
    String section = 'A',
  }) {
    return _client.auth.signUp(
      email: email.trim().toLowerCase(),
      password: password,
      data: {
        'full_name': fullName.trim(),
        'student_number': studentNumber.trim(),
        'course': course.trim(),
        'year_level': yearLevel.trim(),
        'section': section.trim(),
      },
    );
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _client.auth.resetPasswordForEmail(email.trim().toLowerCase());
  }

  Future<void> signOut() {
    return _client.auth.signOut();
  }
}
