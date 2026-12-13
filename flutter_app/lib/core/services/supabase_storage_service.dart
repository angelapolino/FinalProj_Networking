import 'dart:typed_data';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class ProfileImageValidationException implements Exception {
  final String message;
  const ProfileImageValidationException(this.message);

  @override
  String toString() => message;
}

class ProfileImageValidator {
  ProfileImageValidator._();

  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};
  static const Map<String, String> extensionToMime = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
  };

  /// Validates file extension, byte length (<= 5 MB), and magic header bytes.
  /// Returns normalized extension (`jpg`, `jpeg`, `png`, or `webp`).
  static String validate({
    required String fileName,
    required Uint8List bytes,
    int maxBytes = SupabaseConfig.maxProfileImageBytes,
  }) {
    if (bytes.isEmpty) {
      throw const ProfileImageValidationException('Selected image file is empty.');
    }

    if (bytes.length > maxBytes) {
      final mb = (maxBytes / (1024 * 1024)).toStringAsFixed(0);
      throw ProfileImageValidationException(
        'Image exceeds the $mb MB maximum upload limit.',
      );
    }

    final ext = p.extension(fileName).toLowerCase().replaceFirst('.', '');
    if (!allowedExtensions.contains(ext)) {
      throw const ProfileImageValidationException(
        'Unsupported format. Please select a JPG, JPEG, PNG, or WebP image.',
      );
    }

    final detectedMime = lookupMimeType(fileName, headerBytes: bytes);
    if (detectedMime == null || !extensionToMime.values.contains(detectedMime)) {
      throw const ProfileImageValidationException(
        'File content does not match a valid JPG, PNG, or WebP image.',
      );
    }

    return ext;
  }
}

class SupabaseStorageService {
  final SupabaseClient _client;

  SupabaseStorageService(this._client);

  /// Uploads or replaces the authenticated user's profile image inside
  /// `profile-images/<userId>/avatar_<timestamp>.<ext>`.
  /// Never trusts arbitrary user paths; always prefixes with `userId`.
  Future<String> uploadProfileImage({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    String? previousAvatarPath,
  }) async {
    final ext = ProfileImageValidator.validate(
      fileName: fileName,
      bytes: bytes,
    );

    final mimeType = ProfileImageValidator.extensionToMime[ext]!;
    final timestamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    final objectPath = '$userId/avatar_$timestamp.$ext';

    await _client.storage
        .from(SupabaseConfig.profileImagesBucket)
        .uploadBinary(
          objectPath,
          bytes,
          fileOptions: FileOptions(
            contentType: mimeType,
            upsert: false,
            cacheControl: '3600',
          ),
        );

    // Clean up previous user-owned object after successful upload
    if (previousAvatarPath != null &&
        previousAvatarPath.startsWith('$userId/') &&
        previousAvatarPath != objectPath) {
      try {
        await _client.storage
            .from(SupabaseConfig.profileImagesBucket)
            .remove([previousAvatarPath]);
      } catch (_) {
        // Non-fatal cleanup error; new avatar is already persisted
      }
    }

    return objectPath;
  }

  Future<void> deleteProfileImage({
    required String userId,
    required String avatarPath,
  }) async {
    if (!avatarPath.startsWith('$userId/')) {
      throw const ProfileImageValidationException(
        'You can only remove your own profile image.',
      );
    }
    await _client.storage
        .from(SupabaseConfig.profileImagesBucket)
        .remove([avatarPath]);
  }

  /// Generates a short-lived signed URL (1 hour) so private `profile-images`
  /// remain protected by RLS policies.
  Future<String?> createSignedAvatarUrl(String? avatarPath) async {
    if (avatarPath == null || avatarPath.trim().isEmpty) return null;
    try {
      return await _client.storage
          .from(SupabaseConfig.profileImagesBucket)
          .createSignedUrl(avatarPath, 3600);
    } catch (_) {
      return null;
    }
  }
}
