import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/supabase_providers.dart';
import '../services/supabase_storage_service.dart';
import '../theme/app_colors.dart';

/// Displays a circular profile photo from a signed Supabase Storage URL,
/// falling back gracefully to initials on null or load error.
class ProfileAvatar extends StatelessWidget {
  final String? imageUrl;
  final String initials;
  final double radius;
  final bool showEditBadge;
  final VoidCallback? onTap;

  const ProfileAvatar({
    super.key,
    required this.initials,
    this.imageUrl,
    this.radius = 22,
    this.showEditBadge = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      padding: EdgeInsets.all(radius >= 32 ? 3.5 : 1.5),
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.primarySoft,
        backgroundImage: (imageUrl != null && imageUrl!.isNotEmpty)
            ? NetworkImage(imageUrl!)
            : null,
        onBackgroundImageError: (imageUrl != null && imageUrl!.isNotEmpty)
            ? (_, __) {}
            : null,
        child: (imageUrl == null || imageUrl!.isEmpty)
            ? Text(
                initials,
                style: TextStyle(
                  fontSize: radius * 0.56,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              )
            : null,
      ),
    );

    if (onTap == null && !showEditBadge) return avatar;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          if (showEditBadge)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> showProfileImageManagerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ProfileImageManagerSheet(),
  );
}

class _ProfileImageManagerSheet extends ConsumerStatefulWidget {
  const _ProfileImageManagerSheet();

  @override
  ConsumerState<_ProfileImageManagerSheet> createState() =>
      _ProfileImageManagerSheetState();
}

class _ProfileImageManagerSheetState
    extends ConsumerState<_ProfileImageManagerSheet> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _previewBytes;
  String? _previewFileName;
  bool _isBusy = false;
  String? _errorMessage;

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _errorMessage = null);
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      ProfileImageValidator.validate(fileName: file.name, bytes: bytes);

      if (!mounted) return;
      setState(() {
        _previewBytes = bytes;
        _previewFileName = file.name;
      });
    } on ProfileImageValidationException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not read image: $e');
      }
    }
  }

  Future<void> _confirmUpload() async {
    if (_previewBytes == null || _previewFileName == null) return;
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    try {
      await ref.read(currentUserProfileProvider.notifier).uploadOrReplaceAvatar(
            fileName: _previewFileName!,
            bytes: _previewBytes!,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile photo updated successfully.')),
      );
    } on ProfileImageValidationException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Upload failed: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _removePhoto() async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    try {
      await ref.read(currentUserProfileProvider.notifier).removeAvatar();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile photo removed.')),
      );
    } on ProfileImageValidationException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Remove failed: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final hasExisting = profile?.avatarPath != null && profile!.avatarPath!.isNotEmpty;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD1D5DB),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Profile Photo',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Allowed: JPG, JPEG, PNG, WebP · Max 5 MB',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: 18),

          // Preview Circle
          if (_previewBytes != null)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: CircleAvatar(
                radius: 54,
                backgroundImage: MemoryImage(_previewBytes!),
              ),
            )
          else
            ProfileAvatar(
              imageUrl: profile?.avatarSignedUrl,
              initials: profile?.initials ?? 'DS',
              radius: 54,
            ),

          if (_previewFileName != null) ...[
            const SizedBox(height: 8),
            Text(
              'Ready to upload: $_previewFileName (${(_previewBytes!.length / 1024).toStringAsFixed(0)} KB)',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
              textAlign: TextAlign.center,
            ),
          ],

          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isBusy ? null : () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 19),
                  label: const Text('Gallery'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: const BorderSide(color: AppColors.borderSubtle),
                    foregroundColor: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isBusy ? null : () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 19),
                  label: const Text('Camera'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: const BorderSide(color: AppColors.borderSubtle),
                    foregroundColor: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),

          if (_previewBytes != null) ...[
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isBusy ? null : _confirmUpload,
              child: _isBusy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(hasExisting ? 'Replace Profile Photo' : 'Upload Profile Photo'),
            ),
          ],

          if (hasExisting && _previewBytes == null) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _isBusy ? null : _removePhoto,
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 19),
              label: const Text(
                'Remove Current Photo',
                style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
