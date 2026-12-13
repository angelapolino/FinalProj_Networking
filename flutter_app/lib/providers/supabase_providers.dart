import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/supabase_config.dart';
import '../core/services/supabase_auth_service.dart';
import '../core/services/supabase_database_service.dart';
import '../core/services/supabase_storage_service.dart';
import '../data/models/user_profile.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/profile_repository.dart';

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  if (!SupabaseConfig.isConfigured) {
    throw StateError(
      'Supabase is not configured. Provide SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY via --dart-define.',
    );
  }
  return Supabase.instance.client;
});

final supabaseAuthServiceProvider = Provider<SupabaseAuthService>((ref) {
  return SupabaseAuthService(ref.watch(supabaseClientProvider));
});

final supabaseDatabaseServiceProvider = Provider<SupabaseDatabaseService>((ref) {
  return SupabaseDatabaseService(ref.watch(supabaseClientProvider));
});

final supabaseStorageServiceProvider = Provider<SupabaseStorageService>((ref) {
  return SupabaseStorageService(ref.watch(supabaseClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    authService: ref.watch(supabaseAuthServiceProvider),
    dbService: ref.watch(supabaseDatabaseServiceProvider),
    storageService: ref.watch(supabaseStorageServiceProvider),
  );
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(
    dbService: ref.watch(supabaseDatabaseServiceProvider),
    storageService: ref.watch(supabaseStorageServiceProvider),
  );
});

final authStateChangesProvider = StreamProvider<AuthState>((ref) {
  if (!SupabaseConfig.isConfigured) {
    return const Stream.empty();
  }
  return ref.watch(authRepositoryProvider).authStateChanges;
});

class CurrentProfileNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    if (!SupabaseConfig.isConfigured) return null;
    ref.watch(authStateChangesProvider);
    return ref.read(authRepositoryProvider).getCurrentUserProfile();
  }

  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    final repo = ref.read(authRepositoryProvider);
    try {
      final profile = await repo.signInAndFetchProfile(
        email: email,
        password: password,
      );
      state = AsyncValue.data(profile);
      return profile;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<bool> registerStudent({
    required String email,
    required String password,
    required String fullName,
    required String studentNumber,
    required String course,
    required String yearLevel,
    String section = 'A',
  }) async {
    state = const AsyncValue.loading();
    final repo = ref.read(authRepositoryProvider);
    try {
      final result = await repo.registerStudent(
        email: email,
        password: password,
        fullName: fullName,
        studentNumber: studentNumber,
        course: course,
        yearLevel: yearLevel,
        section: section,
      );
      state = AsyncValue.data(result.profile);
      return result.emailConfirmationRequired;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> uploadOrReplaceAvatar({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = await ref.read(profileRepositoryProvider).uploadOrReplaceAvatar(
          currentProfile: current,
          fileName: fileName,
          bytes: bytes,
        );
    state = AsyncValue.data(updated);
  }

  Future<void> removeAvatar() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = await ref.read(profileRepositoryProvider).removeAvatar(
          currentProfile: current,
        );
    state = AsyncValue.data(updated);
  }

  Future<void> refreshProfile() async {
    final repo = ref.read(authRepositoryProvider);
    state = AsyncValue.data(await repo.getCurrentUserProfile());
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncValue.data(null);
  }
}

final currentUserProfileProvider =
    AsyncNotifierProvider<CurrentProfileNotifier, UserProfile?>(
  CurrentProfileNotifier.new,
);
