import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../app/theme/ant_design_theme.dart';

/// Shared circular user avatar that renders a picked local photo when present,
/// falling back cleanly to the engineer's initials gradient, with an optional `+`
/// edit badge on the bottom-right corner.
class ProfileAvatar extends StatelessWidget {
  final double size;
  final String initials;
  final String? imagePath;
  final bool showAddBadge;
  final Color borderColor;
  final double borderWidth;
  final VoidCallback? onTap;

  const ProfileAvatar({
    super.key,
    this.size = 64,
    this.initials = 'RS',
    this.imagePath,
    this.showAddBadge = false,
    this.borderColor = Colors.white,
    this.borderWidth = 3.0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = imagePath != null &&
        imagePath!.isNotEmpty &&
        File(imagePath!).existsSync();

    final innerSize = (size - (borderWidth * 2)).clamp(16.0, size);
    final badgeSize = (size * 0.34).clamp(18.0, 26.0);

    Widget initialsFallback() {
      return Container(
        width: innerSize,
        height: innerSize,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF18E2FF),
              Color(0xFF1677FF),
              Color(0xFF0040C1),
            ],
          ),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            initials,
            style: TextStyle(
              color: Colors.white,
              fontSize: (size * 0.34).clamp(11.0, 28.0),
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
      );
    }

    Widget avatar = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: borderColor,
              width: borderWidth,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.16),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: ClipOval(
              child: hasFile
                  ? Image.file(
                      File(imagePath!),
                      width: innerSize,
                      height: innerSize,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, error, stack) => initialsFallback(),
                    )
                  : initialsFallback(),
            ),
          ),
        ),
        if (showAddBadge)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                color: AntColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.0),
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, 0.22),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: (badgeSize * 0.65).clamp(12.0, 18.0),
                ),
              ),
            ),
          ),
      ],
    );

    if (onTap != null) {
      return AntTapFeedback(
        onTap: onTap,
        child: avatar,
      );
    }
    return avatar;
  }
}

/// Opens an Ant Design bottom sheet allowing the user to pick a new profile photo
/// from Camera or Gallery, or clear an existing custom photo.
Future<void> showProfileImagePickerSheet({
  required BuildContext context,
  required String? currentImagePath,
  required ValueChanged<String?> onImageChanged,
}) async {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final picker = ImagePicker();

  Future<void> pickFrom(ImageSource source, BuildContext sheetCtx) async {
    Navigator.of(sheetCtx).pop();
    try {
      final XFile? file = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (file != null) {
        onImageChanged(file.path);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile photo updated successfully'),
              backgroundColor: AntColors.primary,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } on PlatformException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to access photo: ${e.message ?? e.code}'),
            backgroundColor: AntColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to select photo from device.'),
            backgroundColor: AntColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  final hasExisting = currentImagePath != null &&
      currentImagePath.isNotEmpty &&
      File(currentImagePath).existsSync();

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[700] : const Color(0xFFD9D9D9),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Update Profile Photo',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AntColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose a photo to display across your profile and header',
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? Colors.grey[400] : AntColors.textTertiary,
                ),
              ),
              const SizedBox(height: 16),
              _PickerOptionTile(
                icon: Icons.camera_alt_rounded,
                iconColor: AntColors.primary,
                iconBg: AntColors.primaryBg,
                title: 'Take Photo',
                subtitle: 'Capture a new photo with your camera',
                isDark: isDark,
                onTap: () => pickFrom(ImageSource.camera, sheetCtx),
              ),
              const SizedBox(height: 10),
              _PickerOptionTile(
                icon: Icons.photo_library_rounded,
                iconColor: AntColors.success,
                iconBg: AntColors.successBg,
                title: 'Choose from Gallery',
                subtitle: 'Select an image from your device photos',
                isDark: isDark,
                onTap: () => pickFrom(ImageSource.gallery, sheetCtx),
              ),
              if (hasExisting) ...[
                const SizedBox(height: 10),
                _PickerOptionTile(
                  icon: Icons.delete_outline_rounded,
                  iconColor: AntColors.error,
                  iconBg: AntColors.errorBg,
                  title: 'Remove Current Photo',
                  subtitle: 'Revert back to your initials avatar',
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    onImageChanged(null);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Profile photo removed'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _PickerOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final bool isDark;
  final VoidCallback onTap;

  const _PickerOptionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AntTapFeedback(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFFAFAFA),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : AntColors.borderSecondary,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AntColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[400] : AntColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: isDark ? Colors.grey[500] : AntColors.textQuaternary,
            ),
          ],
        ),
      ),
    );
  }
}
