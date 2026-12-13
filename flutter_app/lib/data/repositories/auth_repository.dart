import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/supabase_auth_service.dart';
import '../../core/services/supabase_database_service.dart';
import '../../core/services/supabase_storage_service.dart';
import '../models/user_profile.dart';

class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);

  @override
  String toString() => message;
}

class AuthRepository {
  final SupabaseAuthService _authService;
  final SupabaseDatabaseService _dbService;
  final SupabaseStorageService _storageService;

  AuthRepository({
    required SupabaseAuthService authService,
    required SupabaseDatabaseService dbService,
    required SupabaseStorageService storageService,
  })  : _authService = authService,
        _dbService = dbService,
        _storageService = storageService;

  Stream<AuthState> get authStateChanges => _authService.authStateChanges;
  User? get currentAuthUser => _authService.currentUser;

  Future<UserProfile> signInAndFetchProfile({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _authService.signInWithPassword(
        email: email,
        password: password,
      );
      final user = res.user;
      if (user == null) {
        throw const AuthFailure('Sign-in failed. No active session returned.');
      }

      final profile = await _hydrateProfile(user.id);
      if (profile == null) {
        await _authService.signOut();
        throw const AuthFailure(
          'Your account profile record was not found. Contact DORSU ICT.',
        );
      }

      if (profile.accountStatus != 'active') {
        await _authService.signOut();
        throw AuthFailure(
          'Account status is "${profile.accountStatus}". Access denied.',
        );
      }

      return profile;
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } on PostgrestException catch (e) {
      throw AuthFailure('Database verification failed: ${e.message}');
    }
  }

  Future<({UserProfile? profile, bool emailConfirmationRequired})> registerStudent({
    required String email,
    required String password,
    required String fullName,
    required String studentNumber,
    required String course,
    required String yearLevel,
    String section = 'A',
  }) async {
    try {
      final res = await _authService.registerStudent(
        email: email,
        password: password,
        fullName: fullName,
        studentNumber: studentNumber,
        course: course,
        yearLevel: yearLevel,
        section: section,
      );

      if (res.session == null || res.user == null) {
        return (profile: null, emailConfirmationRequired: true);
      }

      final profile = await _hydrateProfile(res.user!.id);
      return (profile: profile, emailConfirmationRequired: false);
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } on PostgrestException catch (e) {
      throw AuthFailure('Unable to initialize student record: ${e.message}');
    }
  }

  Future<UserProfile?> getCurrentUserProfile() async {
    final user = _authService.currentUser;
    if (user == null) return null;
    return _hydrateProfile(user.id);
  }

  Future<void> resetPassword(String email) async {
    try {
      await _authService.sendPasswordResetEmail(email);
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    }
  }

  Future<void> signOut() => _authService.signOut();

  Future<UserProfile?> _hydrateProfile(String userId) async {
    final profile = await _dbService.fetchUserProfile(userId);
    if (profile == null) return null;

    final signedUrl = await _storageService.createSignedAvatarUrl(profile.avatarPath);
    return profile.copyWith(avatarSignedUrl: signedUrl);
  }
}
