import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/ant_design_theme.dart';
import '../../app/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/employee_provider.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/wave_header.dart';

class ProfileScreen extends StatelessWidget {
  final AuthProvider authProvider;
  final EmployeeProvider? employeeProvider;
  final VoidCallback? onDarkModeToggle;

  const ProfileScreen({
    super.key,
    required this.authProvider,
    this.employeeProvider,
    this.onDarkModeToggle,
  });

  void _showChangePasswordDialog(BuildContext context) {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    String? validationError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18.r),
          ),
          title: Text(
            'Change Password',
            style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentCtrl,
                  obscureText: obscureCurrent,
                  decoration: InputDecoration(
                    labelText: 'Current password',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureCurrent
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () => setDialogState(
                        () => obscureCurrent = !obscureCurrent,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: newCtrl,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'New password (min 8 chars)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureNew
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () =>
                          setDialogState(() => obscureNew = !obscureNew),
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: confirmCtrl,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'Confirm new password',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),
                if (validationError != null) ...[
                  SizedBox(height: 10.h),
                  Text(
                    validationError!,
                    style: TextStyle(
                      color: AppColors.reworkRed,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel', style: TextStyle(fontSize: 13.sp)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E40AF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              onPressed: () async {
                final cur = currentCtrl.text;
                final next = newCtrl.text;
                final conf = confirmCtrl.text;
                if (cur.isEmpty) {
                  setDialogState(
                    () => validationError = 'Enter your current password',
                  );
                  return;
                }
                if (next.length < 8) {
                  setDialogState(
                    () => validationError =
                        'New password needs at least 8 characters',
                  );
                  return;
                }
                if (next != conf) {
                  setDialogState(
                    () => validationError = 'New passwords do not match',
                  );
                  return;
                }

                if (!authProvider.hasLiveSession) {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Sign in to change password on server.'),
                    ),
                  );
                  return;
                }

                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(ctx);
                final ok = await authProvider.changePassword(
                  currentPassword: cur,
                  newPassword: next,
                );
                if (ok) {
                  navigator.pop();
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Password changed successfully.'),
                      backgroundColor: AppColors.completedGreen,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } else {
                  setDialogState(
                    () => validationError =
                        authProvider.errorMessage ?? 'Password change failed',
                  );
                }
              },
              child: Text('Update', style: TextStyle(fontSize: 13.sp)),
            ),
          ],
        ),
      ),
    );
  }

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
            'Are you sure you want to log out of YA Valuation & Reports? Unsaved field drafts may need to be re-synchronized.',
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

    return SingleChildScrollView(
      child: Column(
        children: [
          // -------------------------------------------------------------------
          // Compact Wave Header with Profile directly on the Blue Wave
          // -------------------------------------------------------------------
          WaveHeader(
            height: 152,
            child: Padding(
              padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 28.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Engineer Profile',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xE6FFFFFF),
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AntPulseDot(size: 5, color: Color(0xFF34D399)),
                            SizedBox(width: 5.w),
                            Text(
                              'Verified Staff',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  // Profile Avatar with + icon & Name positioned up on the blue wave
                  Row(
                    children: [
                      ProfileAvatar(
                        size: 66,
                        initials: user?.initials ?? 'RS',
                        imagePath: user?.profileImagePath,
                        showAddBadge: true,
                        borderColor: Colors.white.withValues(alpha: 0.9),
                        borderWidth: 3,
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              user?.name ?? 'Ravi Shankar',
                              style: TextStyle(
                                fontSize: 20.sp,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.4,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              user?.role ?? 'Site Engineer',
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xD9FFFFFF),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Transform.translate(
            offset: Offset(0, -10.h),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // -------------------------------------------------------------
                  // Quick Performance Stats Cards
                  // -------------------------------------------------------------
                  Row(
                    children: [
                      _buildStatCard(
                        label: 'Completed',
                        value:
                            '${employeeProvider != null ? employeeProvider!.completedCount : (user?.completedTasks ?? 5)}',
                        color: AppColors.completedGreen,
                        icon: Icons.task_alt_rounded,
                        isDark: isDark,
                      ),
                      SizedBox(width: 10.w),
                      _buildStatCard(
                        label: 'In Progress',
                        value:
                            '${employeeProvider != null ? (employeeProvider!.newCount + employeeProvider!.acceptedCount + employeeProvider!.inProgressCount + employeeProvider!.reworkCount) : (user?.openTasks ?? 2)}',
                        color: AppColors.newBlue,
                        icon: Icons.pending_actions_rounded,
                        isDark: isDark,
                      ),
                      SizedBox(width: 10.w),
                      _buildStatCard(
                        label: 'Claims Paid',
                        value:
                            '₹ ${employeeProvider != null ? employeeProvider!.approvedClaimedAmount : 1200}',
                        color: AppColors.acceptedTeal,
                        icon: Icons.payments_outlined,
                        isDark: isDark,
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),

                  // -------------------------------------------------------------
                  // Engineer Credentials Card
                  // -------------------------------------------------------------
                  Container(
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(
                        color: isDark ? const Color.fromRGBO(255, 255, 255, 0.08) : const Color(0xFFE2E8F0),
                      ),
                      boxShadow: isDark
                          ? []
                          : const [
                              BoxShadow(
                                color: Color.fromRGBO(15, 23, 42, 0.03),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.badge_outlined, color: const Color(0xFF1E40AF), size: 20.sp),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                'Engineering Credentials',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 14.h),
                        _buildInfoRow('Employee ID :', 'ENG-4091', isDark),
                        SizedBox(height: 10.h),
                        _buildInfoRow('Branch Office :', 'Tiruppur Regional Office', isDark),
                        SizedBox(height: 10.h),
                        _buildInfoRow('Email Address :', user?.email ?? 'engineer@valupro.in', isDark),
                        SizedBox(height: 10.h),
                        _buildInfoRow('Phone Number :', user?.phone ?? '9840011003', isDark),
                        SizedBox(height: 10.h),
                        _buildInfoRow('Specialization :', 'Land, Residential & Commercial Survey', isDark),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),

                  // -------------------------------------------------------------
                  // Preferences & Settings Card
                  // -------------------------------------------------------------
                  Container(
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(
                        color: isDark ? const Color.fromRGBO(255, 255, 255, 0.08) : const Color(0xFFE2E8F0),
                      ),
                      boxShadow: isDark
                          ? []
                          : const [
                              BoxShadow(
                                color: Color.fromRGBO(15, 23, 42, 0.03),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.settings_outlined, color: const Color(0xFF1E40AF), size: 20.sp),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                'Preferences & Settings',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Icon(
                                    isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                                    size: 20.sp,
                                    color: isDark ? const Color(0xFFF59E0B) : const Color(0xFF1E40AF),
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: Text(
                                      isDark ? 'Dark Theme' : 'Light Theme',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: isDark,
                              activeThumbColor: const Color(0xFF1E40AF),
                              onChanged: (val) => onDarkModeToggle?.call(),
                            ),
                          ],
                        ),
                        Divider(height: 20.h),
                        _buildSettingsTile(
                          icon: Icons.lock_outline_rounded,
                          title: 'Change Password',
                          onTap: () => _showChangePasswordDialog(context),
                        ),
                        _buildSettingsTile(
                          icon: Icons.policy_outlined,
                          title: 'Valuation Standards & Policy',
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Valuation compliance handbook v2026.1')),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),

                  // -------------------------------------------------------------
                  // Sign Out Button (Ant Design Danger Button)
                  // -------------------------------------------------------------
                  AntButton.danger(
                    text: 'Sign Out of Account',
                    icon: Icons.logout_rounded,
                    isFullWidth: true,
                    height: 46,
                    onPressed: () => _showLogoutDialog(context),
                  ),
                  SizedBox(height: 24.h),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
    required bool isDark,
  }) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 10.w),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isDark ? const Color.fromRGBO(255, 255, 255, 0.08) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20.sp, color: color),
            SizedBox(height: 6.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.sp,
                color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 114.w,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.sp,
              color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
            ),
          ),
        ),
        SizedBox(width: 6.w),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(icon, size: 18.sp, color: const Color(0xFF64748B)),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13.sp),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18.sp, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
