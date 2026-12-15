import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../app/routes/app_routes.dart';
import '../app/theme/app_colors.dart';
import '../core/widgets/app_header.dart';
import '../providers/auth_provider.dart';
import '../providers/employee_provider.dart';
import 'profile_avatar.dart';
import 'wave_header.dart';

class AppDrawer extends StatelessWidget {
  final int currentIndex;
  final Function(int) onSelectTab;
  final AuthProvider authProvider;
  final EmployeeProvider employeeProvider;

  const AppDrawer({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
    required this.authProvider,
    required this.employeeProvider,
  });

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        title: Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.reworkRed, size: 24.sp),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                'Sign Out',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18.sp),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            'Are you sure you want to log out of YA Valuation & Reports? Unsaved field inspection drafts may need to be re-synchronized.',
            style: TextStyle(fontSize: 13.5.sp, height: 1.4),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: Colors.grey, fontSize: 13.sp)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.reworkRed,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
            ),
            onPressed: () {
              final navigator = Navigator.of(context, rootNavigator: true);
              Navigator.of(ctx).pop();
              Navigator.of(context).pop(); // Close drawer
              authProvider.logout();
              navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
            },
            child: Text(
              'Sign Out',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.sp),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = authProvider.isDarkMode;
    final user = authProvider.currentUser;
    final drawerWidth = (0.85.sw).clamp(260.0, 360.0);
    final headerHeight = (162.h + MediaQuery.of(context).padding.top * 0.35).clamp(145.0, 210.0);

    return Drawer(
      width: drawerWidth,
      backgroundColor: isDark ? AppColors.darkCard : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(32.r),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Wave Header with Floating Avatar
          SizedBox(
            height: headerHeight + 42.r,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Organic Wave Header
                WaveHeader(
                  height: headerHeight,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const YaBrandLogo(size: 36),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: Text(
                                    'YA Valuation & Reports',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),
                          // Close button '<'
                          Container(
                            width: 38.r,
                            height: 38.r,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 17.sp,
                              ),
                              tooltip: 'Close Drawer',
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Floating Circular Avatar & Profile Info
                Positioned(
                  left: 20.w,
                  right: 16.w,
                  bottom: 0,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      ProfileAvatar(
                        size: 80,
                        initials: user?.initials ?? 'RS',
                        imagePath: user?.profileImagePath,
                        showAddBadge: true,
                        borderColor: isDark ? AppColors.darkCard : Colors.white,
                        borderWidth: 3.5,
                        onTap: () => showProfileImagePickerSheet(
                          context: context,
                          currentImagePath: user?.profileImagePath,
                          onImageChanged: (newPath) {
                            authProvider.updateProfileImage(newPath);
                          },
                        ),
                      ),
                      SizedBox(width: 14.w),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 6.h),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                user?.name ?? 'Ravi Shankar',
                                style: TextStyle(
                                  fontSize: 19.sp,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? Colors.white : AppColors.textPrimary,
                                  letterSpacing: -0.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                user?.email ?? 'engineer@valupro.in',
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  color: isDark ? Colors.grey[400] : AppColors.textMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),

          // Drawer Navigation Items (Matching the Reference Image Layout)
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 14.w),
              children: [
                _buildDrawerItem(
                  context,
                  index: 0,
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard_rounded,
                  title: 'Home',
                  isDark: isDark,
                ),
                SizedBox(height: 4.h),
                _buildDrawerItem(
                  context,
                  index: 1,
                  icon: Icons.assignment_outlined,
                  activeIcon: Icons.assignment_rounded,
                  title: 'Tasks',
                  isDark: isDark,
                  badgeText: '${employeeProvider.allTasks.length}',
                ),
                SizedBox(height: 4.h),
                _buildDrawerItem(
                  context,
                  index: 2,
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long_rounded,
                  title: 'Expense & Claims',
                  isDark: isDark,
                  badgeText: '${employeeProvider.allClaims.length}',
                ),
                SizedBox(height: 4.h),
                _buildDrawerItem(
                  context,
                  index: 3,
                  icon: Icons.history_rounded,
                  activeIcon: Icons.history_rounded,
                  title: 'History',
                  isDark: isDark,
                  badgeText: '${employeeProvider.completedTasks.length}',
                ),

                Padding(
                  padding: EdgeInsets.symmetric(vertical: 10.h),
                  child: const Divider(),
                ),

                // Theme Mode Switch in Drawer
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16.r),
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                        color: isDark ? const Color(0xFFF59E0B) : const Color(0xFF1E40AF),
                        size: 22.sp,
                      ),
                      SizedBox(width: 14.w),
                      Expanded(
                        child: Text(
                          isDark ? 'Dark Theme' : 'Light Theme',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark ? Colors.white : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14.5.sp,
                          ),
                        ),
                      ),
                      Switch(
                        value: isDark,
                        activeThumbColor: const Color(0xFF1E40AF),
                        onChanged: (val) {
                          authProvider.toggleDarkMode();
                        },
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 10.h),

                // Sign Out Button matching the bottom of reference drawer
                ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 2.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
                  leading: Icon(
                    Icons.logout_rounded,
                    color: AppColors.reworkRed,
                    size: 24.sp,
                  ),
                  title: Text(
                    'Sign Out',
                    style: TextStyle(
                      color: AppColors.reworkRed,
                      fontWeight: FontWeight.w700,
                      fontSize: 15.sp,
                    ),
                  ),
                  onTap: () => _showLogoutDialog(context),
                ),
              ],
            ),
          ),

          // Drawer Bottom Version
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: Text(
                'YA Valuation & Reports v1.0.0',
                style: TextStyle(
                  fontSize: 11.sp,
                  color: isDark ? Colors.grey[500] : AppColors.textLight,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(
    BuildContext context, {
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String title,
    required bool isDark,
    String? badgeText,
  }) {
    final isSelected = currentIndex == index;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14.r),
        onTap: () {
          Navigator.of(context).pop(); // Close drawer
          onSelectTab(index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 13.h),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark
                    ? const Color(0xFF1E40AF).withValues(alpha: 0.25)
                    : const Color(0xFFEFF6FF))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16.r),
            border: isSelected
                ? Border.all(
                    color: isDark
                        ? const Color(0xFF1E40AF).withValues(alpha: 0.5)
                        : const Color(0xFFBFDBFE),
                  )
                : null,
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                size: 24.sp,
                color: isSelected
                    ? const Color(0xFF1E40AF)
                    : (isDark ? Colors.grey[400] : const Color(0xFF64748B)),
              ),
              SizedBox(width: 15.w),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5.sp,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? const Color(0xFF1E40AF)
                        : (isDark ? Colors.white : AppColors.textPrimary),
                  ),
                ),
              ),
              if (badgeText != null) ...[
                SizedBox(width: 6.w),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF1E40AF)
                        : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? Colors.grey[300] : const Color(0xFF475569)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
