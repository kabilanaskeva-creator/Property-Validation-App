import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onDarkModeToggle;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onProfileTap;
  final VoidCallback? onMenuTap;
  final int unreadNotificationCount;
  final bool isDarkMode;
  final bool showShadow;
  final String title;
  final String subtitle;
  final String initials;
  final String? profileImagePath;

  const AppHeader({
    super.key,
    this.onDarkModeToggle,
    this.onNotificationTap,
    this.onProfileTap,
    this.onMenuTap,
    this.unreadNotificationCount = 1,
    this.isDarkMode = false,
    this.showShadow = true,
    this.title = 'YA Valuation & Reports',
    this.subtitle = 'Site Engineer · Ravi Shankar',
    this.initials = 'RS',
    this.profileImagePath,
  });

  @override
  Size get preferredSize => Size.fromHeight(66.h.clamp(64.0, 78.0));

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1E3A8A), // Deep Royal Navy at top
            Color(0xFF1E40AF), // Matches top of WaveHeader seamlessly
          ],
        ),
        boxShadow: showShadow
            ? const [
                BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.12),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
          child: Row(
            children: [
              // Hamburger Menu Button (opens Drawer)
              Builder(
                builder: (ctx) => Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(10.r),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10.r),
                    onTap: () {
                      if (onMenuTap != null) {
                        onMenuTap!();
                      } else {
                        Scaffold.of(ctx).openDrawer();
                      }
                    },
                    child: Padding(
                      padding: EdgeInsets.all(7.r),
                      child: Icon(
                        Icons.menu_rounded,
                        color: Colors.white,
                        size: 24.sp,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 4.w),

              // YA Valuation & Reports Brand Logo Badge
              const YaBrandLogo(size: 38),
              SizedBox(width: 10.w),

              // Title and Role Subtitle (Handles long engineer names & large text scales)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.headerTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 1.h),
                      Text(
                        subtitle,
                        style: AppTextStyles.headerSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),

              // Action Buttons: Theme Toggle, Notifications, Profile Avatar
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dark/Light Theme Toggle
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20.r),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20.r),
                      onTap: onDarkModeToggle,
                      child: Padding(
                        padding: EdgeInsets.all(7.r),
                        child: Icon(
                          isDarkMode
                              ? Icons.wb_sunny_rounded
                              : Icons.nightlight_round_outlined,
                          color: Colors.white,
                          size: 20.sp,
                        ),
                      ),
                    ),
                  ),

                  // Notification Bell with Badge
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(20.r),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20.r),
                          onTap: onNotificationTap,
                          child: Padding(
                            padding: EdgeInsets.all(7.r),
                            child: Icon(
                              Icons.notifications_none_rounded,
                              color: Colors.white,
                              size: 22.sp,
                            ),
                          ),
                        ),
                      ),
                      if (unreadNotificationCount > 0)
                        Positioned(
                          right: 4.w,
                          top: 4.h,
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444), // Vivid Red
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFF1E40AF),
                                width: 1.5,
                              ),
                            ),
                            constraints: BoxConstraints(
                              minWidth: 17.r,
                              minHeight: 17.r,
                            ),
                            child: Center(
                              child: Text(
                                unreadNotificationCount > 9 ? '9+' : '$unreadNotificationCount',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5.sp,
                                  fontWeight: FontWeight.w800,
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(width: 4.w),

                  // Profile Avatar Circle
                  GestureDetector(
                    onTap: onProfileTap,
                    child: Container(
                      width: 34.r,
                      height: 34.r,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color.fromRGBO(255, 255, 255, 0.55),
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color.fromRGBO(0, 0, 0, 0.15),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: (profileImagePath != null &&
                              profileImagePath!.isNotEmpty &&
                              File(profileImagePath!).existsSync())
                          ? ClipOval(
                              child: Image.file(
                                File(profileImagePath!),
                                width: 32.r,
                                height: 32.r,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Center(
                              child: Text(
                                initials,
                                style: TextStyle(
                                  color: const Color(0xFF1E40AF),
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom YA Valuation & Reports Brand Logo using the exact brand asset
class YaBrandLogo extends StatelessWidget {
  final double size;

  const YaBrandLogo({super.key, this.size = 38});

  @override
  Widget build(BuildContext context) {
    final responsiveSize = size.r;
    return Container(
      width: responsiveSize,
      height: responsiveSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(responsiveSize * 0.22),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.18),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(responsiveSize * 0.22),
        child: Image.asset(
          'assets/images/ya_logo.png',
          width: responsiveSize,
          height: responsiveSize,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
