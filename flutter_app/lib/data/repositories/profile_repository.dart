import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/supabase_database_service.dart';
import '../../core/services/supabase_storage_service.dart';
import '../models/user_profile.dart';

class ProfileRepository {
  final SupabaseDatabaseService _dbService;
  final SupabaseStorageService _storageService;

  ProfileRepository({
    required SupabaseDatabaseService dbService,
    required SupabaseStorageService storageService,
  })  : _dbService = dbService,
        _storageService = storageService;

  Future<UserProfile> uploadOrReplaceAvatar({
    required UserProfile currentProfile,
    required String fileName,
    required Uint8List bytes,
  }) async {
    try {
      final newPath = await _storageService.uploadProfileImage(
        userId: currentProfile.id,
        fileName: fileName,
        bytes: bytes,
        previousAvatarPath: currentProfile.avatarPath,
      );

      await _dbService.updateProfileAvatarPath(
        userId: currentProfile.id,
        avatarPath: newPath,
      );

      final signedUrl = await _storageService.createSignedAvatarUrl(newPath);
      return currentProfile.copyWith(
        avatarPath: newPath,
        avatarSignedUrl: signedUrl,
      );
    } on StorageException catch (e) {
      throw ProfileImageValidationException('Storage upload failed: ${e.message}');
    } on PostgrestException catch (e) {
      throw ProfileImageValidationException('Profile update failed: ${e.message}');
    }
  }

  Future<UserProfile> removeAvatar({
    required UserProfile currentProfile,
  }) async {
    try {
      final oldPath = currentProfile.avatarPath;
      if (oldPath != null && oldPath.isNotEmpty) {
        await _storageService.deleteProfileImage(
          userId: currentProfile.id,
          avatarPath: oldPath,
        );
      }

      await _dbService.updateProfileAvatarPath(
        userId: currentProfile.id,
        avatarPath: null,
      );

      return currentProfile.copyWith(clearAvatar: true);
    } on StorageException catch (e) {
      throw ProfileImageValidationException('Unable to delete image: ${e.message}');
    } on PostgrestException catch (e) {
      throw ProfileImageValidationException('Profile update failed: ${e.message}');
    }
  }

  Future<String?> resolveSignedAvatarUrl(String? avatarPath) {
    return _storageService.createSignedAvatarUrl(avatarPath);
  }
}
