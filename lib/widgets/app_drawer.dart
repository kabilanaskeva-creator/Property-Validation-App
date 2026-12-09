import 'package:flutter/material.dart';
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.reworkRed, size: 24),
            SizedBox(width: 10),
            Text('Sign Out', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: const Text(
          'Are you sure you want to log out of YA Valuation & Reports? Unsaved field inspection drafts may need to be re-synchronized.',
          style: TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.reworkRed,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final navigator = Navigator.of(context, rootNavigator: true);
              Navigator.of(ctx).pop();
              Navigator.of(context).pop(); // Close drawer
              authProvider.logout();
              navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
            },
            child: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = authProvider.isDarkMode;
    final user = authProvider.currentUser;
    final drawerWidth = (MediaQuery.of(context).size.width * 0.85).clamp(300.0, 360.0);

    return Drawer(
      width: drawerWidth,
      backgroundColor: isDark ? AppColors.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(32),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Wave Header with Floating Avatar
          SizedBox(
            height: 204,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Organic Wave Header
                WaveHeader(
                  height: 162,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Expanded(
                            child: Row(
                              children: [
                                YaBrandLogo(size: 36),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'YA Valuation & Reports',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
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
                          const SizedBox(width: 8),
                          // Close button '<'
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 17),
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
                  left: 20,
                  right: 16,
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
                      const SizedBox(width: 14),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 6.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                user?.name ?? 'Ravi Shankar',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? Colors.white : AppColors.textPrimary,
                                  letterSpacing: -0.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? 'engineer@valupro.in',
                                style: TextStyle(
                                  fontSize: 13,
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
          const SizedBox(height: 12),

          // Drawer Navigation Items (Matching the Reference Image Layout)
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
              children: [
                _buildDrawerItem(
                  context,
                  index: 0,
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard_rounded,
                  title: 'Home',
                  isDark: isDark,
                ),
                const SizedBox(height: 4),
                _buildDrawerItem(
                  context,
                  index: 1,
                  icon: Icons.assignment_outlined,
                  activeIcon: Icons.assignment_rounded,
                  title: 'Tasks',
                  isDark: isDark,
                  badgeText: '${employeeProvider.allTasks.length}',
                ),
                const SizedBox(height: 4),
                _buildDrawerItem(
                  context,
                  index: 2,
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long_rounded,
                  title: 'Expense & Claims',
                  isDark: isDark,
                  badgeText: '${employeeProvider.allClaims.length}',
                ),
                const SizedBox(height: 4),
                _buildDrawerItem(
                  context,
                  index: 3,
                  icon: Icons.history_rounded,
                  activeIcon: Icons.history_rounded,
                  title: 'History',
                  isDark: isDark,
                  badgeText: '${employeeProvider.completedTasks.length}',
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10.0),
                  child: Divider(),
                ),

                // Theme Mode Switch in Drawer
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                        color: isDark ? const Color(0xFFF59E0B) : const Color(0xFF1E40AF),
                        size: 22,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          isDark ? 'Dark Theme' : 'Light Theme',
                          style: TextStyle(
                            color: isDark ? Colors.white : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14.5,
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

                const SizedBox(height: 10),

                // Sign Out Button matching the bottom of reference drawer
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.reworkRed,
                    size: 24,
                  ),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(
                      color: AppColors.reworkRed,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  onTap: () => _showLogoutDialog(context),
                ),
              ],
            ),
          ),

          // Drawer Bottom Version
          Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Text(
              'YA Valuation & Reports v1.0.0',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.grey[500] : AppColors.textLight,
                fontWeight: FontWeight.w500,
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
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.of(context).pop(); // Close drawer
          onSelectTab(index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark
                    ? const Color(0xFF1E40AF).withValues(alpha: 0.25)
                    : const Color(0xFFEFF6FF))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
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
                size: 24,
                color: isSelected
                    ? const Color(0xFF1E40AF)
                    : (isDark ? Colors.grey[400] : const Color(0xFF64748B)),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? const Color(0xFF1E40AF)
                        : (isDark ? Colors.white : AppColors.textPrimary),
                  ),
                ),
              ),
              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF1E40AF)
                        : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? Colors.grey[300] : const Color(0xFF475569)),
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
