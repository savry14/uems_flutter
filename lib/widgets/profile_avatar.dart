import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/app_colors.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_picture_provider.dart';
import '../services/api_config.dart';
import '../services/profile_picture_service.dart';

/// Displays the authenticated user's profile picture or initials fallback.
///
/// Uses [Image.network] for uploaded profile pictures across Web, Android, and
/// iOS, and falls back to [UserModel.initials] if no picture is set or if the
/// image fails to load.
class UserAvatar extends ConsumerWidget {
  const UserAvatar({
    super.key,
    required this.user,
    this.radius = 42,
    this.showEditButton = false,
    this.onEditTap,
  });

  final UserModel user;
  final double radius;
  final bool showEditButton;
  final VoidCallback? onEditTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authProvider).value;
    final providerUrl = ref.watch(profilePictureProvider).value;
    final rawUrl = (authUser != null && authUser.id == user.id)
        ? (providerUrl ?? user.profilePicture)
        : user.profilePicture;
    final imageUrl = ApiConfig.resolveMediaUrl(rawUrl);
    final hasImage = imageUrl.isNotEmpty;

    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    final diameter = radius * 2;

    Widget avatarContent;
    if (hasImage) {
      avatarContent = ClipOval(
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: Image.network(
            imageUrl,
            key: ValueKey(imageUrl),
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return _InitialsAvatar(user: user, radius: radius);
            },
            errorBuilder: (context, error, stackTrace) {
              return _InitialsAvatar(user: user, radius: radius);
            },
          ),
        ),
      );
    } else {
      avatarContent = _InitialsAvatar(user: user, radius: radius);
    }

    final framedAvatar = Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: hasImage
              ? accentColor.withValues(alpha: 0.28)
              : scheme.outline,
          width: hasImage ? 2 : 1,
        ),
      ),
      child: ClipOval(child: avatarContent),
    );

    if (!showEditButton) {
      if (onEditTap == null) return framedAvatar;
      return GestureDetector(onTap: onEditTap, child: framedAvatar);
    }

    final badgeSize = (radius * 0.72).clamp(26.0, 34.0);
    return Tooltip(
      message: 'Edit profile photo',
      child: Semantics(
        button: true,
        label: 'Edit profile photo',
        excludeSemantics: true,
        child: GestureDetector(
          onTap:
              onEditTap ??
              () => showProfilePictureSheet(context: context, ref: ref),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              framedAvatar,
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: badgeSize,
                  height: badgeSize,
                  decoration: BoxDecoration(
                    color: AppColors.royalBlue,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.surface, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.edit_rounded,
                    size: badgeSize * 0.52,
                    color: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({required this.user, required this.radius});

  final UserModel user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fontSize = (radius * 0.52).clamp(13.0, 24.0);

    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.primaryContainer,
      child: Text(
        user.initials,
        style: theme.textTheme.headlineSmall?.copyWith(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

enum _ProfilePhotoAction { gallery, remove }

/// Opens the profile photo bottom sheet, previews picked images with
/// [Image.memory], uploads them to Laravel, and updates [profilePictureProvider].
Future<void> showProfilePictureSheet({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final controller = ref.read(profilePictureProvider.notifier);
  final currentUrl = ref.read(profilePictureProvider).value;
  final hasPhoto = currentUrl != null && currentUrl.trim().isNotEmpty;

  final action = await showModalBottomSheet<_ProfilePhotoAction>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return _ProfilePhotoOptionsSheet(hasPhoto: hasPhoto);
    },
  );

  if (action == null || !context.mounted) return;

  try {
    if (action == _ProfilePhotoAction.remove) {
      _showFeedback(context, 'Removing profile picture...');
      await controller.removeProfilePicture();
      if (!context.mounted) return;
      _showFeedback(context, 'Profile picture removed.');
      return;
    }

    final pickedImage = await controller.pickImage();
    if (pickedImage == null || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _ProfilePicturePreviewDialog(image: pickedImage),
    );

    if (confirmed != true || !context.mounted) return;

    _showFeedback(context, 'Uploading profile picture...');
    await controller.applyProfilePicture(pickedImage);
    if (!context.mounted) return;
    _showFeedback(
      context,
      'Profile picture updated.',
      backgroundColor: AppColors.success,
    );
  } catch (error) {
    if (!context.mounted) return;
    _showFeedback(
      context,
      error.toString(),
      backgroundColor: Theme.of(context).colorScheme.error,
    );
  }
}

void _showFeedback(
  BuildContext context,
  String message, {
  Color? backgroundColor,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(
    SnackBar(
      backgroundColor: backgroundColor,
      content: Text(message),
    ),
  );
}

class _ProfilePhotoOptionsSheet extends StatelessWidget {
  const _ProfilePhotoOptionsSheet({required this.hasPhoto});

  final bool hasPhoto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    final dangerColor = scheme.error;

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Profile photo', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Update how your avatar appears across NUM Events.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            _SheetActionTile(
              icon: Icons.photo_library_outlined,
              title: 'Choose from Gallery',
              iconColor: accentColor,
              iconBackground: scheme.primaryContainer,
              onTap: () => Navigator.pop(context, _ProfilePhotoAction.gallery),
            ),
            if (hasPhoto) ...[
              const SizedBox(height: 8),
              _SheetActionTile(
                icon: Icons.delete_outline_rounded,
                title: 'Remove Profile Picture',
                iconColor: dangerColor,
                iconBackground: dangerColor.withValues(alpha: 0.12),
                titleColor: dangerColor,
                onTap: () => Navigator.pop(context, _ProfilePhotoAction.remove),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SheetActionTile extends StatelessWidget {
  const _SheetActionTile({
    required this.icon,
    required this.title,
    required this.iconColor,
    required this.iconBackground,
    this.subtitle,
    this.titleColor,
    this.enabled = true,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color iconColor;
  final Color iconBackground;
  final Color? titleColor;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.outline),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: titleColor ?? scheme.onSurface,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
              if (enabled)
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.secondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfilePicturePreviewDialog extends StatefulWidget {
  const _ProfilePicturePreviewDialog({required this.image});

  final PickedProfileImage image;

  @override
  State<_ProfilePicturePreviewDialog> createState() =>
      _ProfilePicturePreviewDialogState();
}

class _ProfilePicturePreviewDialogState
    extends State<_ProfilePicturePreviewDialog> {
  bool _imageLoadFailed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    final hasBytes = widget.image.bytes.isNotEmpty;

    return AlertDialog(
      scrollable: true,
      title: const Text('Preview profile photo'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 156,
            height: 156,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primaryContainer,
              border: Border.all(color: accentColor, width: 3),
            ),
            child: ClipOval(
              child: hasBytes && !_imageLoadFailed
                  ? Image.memory(
                      widget.image.bytes,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        if (!_imageLoadFailed) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) {
                              setState(() => _imageLoadFailed = true);
                            }
                          });
                        }
                        return Icon(
                          Icons.broken_image_outlined,
                          size: 44,
                          color: scheme.error,
                        );
                      },
                    )
                  : Icon(
                      Icons.broken_image_outlined,
                      size: 44,
                      color: scheme.error,
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _imageLoadFailed || !hasBytes
                ? 'This image could not be loaded. Please select another photo.'
                : 'Your new avatar will be saved to your NUM Events profile.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(120, 44),
          ),
          onPressed: (!hasBytes || _imageLoadFailed)
              ? null
              : () => Navigator.pop(context, true),
          child: const Text('Apply photo'),
        ),
      ],
    );
  }
}
