import 'package:flutter/material.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/ant_design_theme.dart';
import '../../app/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/wave_header.dart';

class ProfileScreen extends StatelessWidget {
  final AuthProvider authProvider;
  final VoidCallback? onDarkModeToggle;

  const ProfileScreen({
    super.key,
    required this.authProvider,
    this.onDarkModeToggle,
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
          'Are you sure you want to log out of YA Valuation & Reports? Unsaved field drafts may need to be re-synchronized.',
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

    return SingleChildScrollView(
      child: Column(
        children: [
          // -------------------------------------------------------------------
          // Compact Wave Header with Profile directly on the Blue Wave
          // -------------------------------------------------------------------
          WaveHeader(
            height: 152,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18.0, 6.0, 18.0, 28.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Engineer Profile',
                        style: TextStyle(
                          color: Color(0xE6FFFFFF),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AntPulseDot(size: 5, color: Color(0xFF34D399)),
                            SizedBox(width: 5),
                            Text(
                              'Verified Staff',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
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
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              user?.name ?? 'Ravi Shankar',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.4,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user?.role ?? 'Site Engineer',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Color(0xD9FFFFFF),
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
            offset: const Offset(0, -10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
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
                        value: '${user?.completedTasks ?? 5}',
                        color: AppColors.completedGreen,
                        icon: Icons.task_alt_rounded,
                        isDark: isDark,
                      ),
                      const SizedBox(width: 10),
                      _buildStatCard(
                        label: 'In Progress',
                        value: '${user?.openTasks ?? 2}',
                        color: AppColors.newBlue,
                        icon: Icons.pending_actions_rounded,
                        isDark: isDark,
                      ),
                      const SizedBox(width: 10),
                      _buildStatCard(
                        label: 'Claims Paid',
                        value: '₹ 1,200',
                        color: AppColors.acceptedTeal,
                        icon: Icons.payments_outlined,
                        isDark: isDark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                // -------------------------------------------------------------
                // Engineer Credentials Card
                // -------------------------------------------------------------
                Container(
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(18.0),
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
                      const Row(
                        children: [
                          Icon(Icons.badge_outlined, color: Color(0xFF1E40AF), size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Engineering Credentials',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildInfoRow('Employee ID :', 'ENG-4091', isDark),
                      const SizedBox(height: 10),
                      _buildInfoRow('Branch Office :', 'Tiruppur Regional Office', isDark),
                      const SizedBox(height: 10),
                      _buildInfoRow('Email Address :', user?.email ?? 'engineer@valupro.in', isDark),
                      const SizedBox(height: 10),
                      _buildInfoRow('Phone Number :', user?.phone ?? '9840011003', isDark),
                      const SizedBox(height: 10),
                      _buildInfoRow('Specialization :', 'Land, Residential & Commercial Survey', isDark),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // -------------------------------------------------------------
                // Preferences & Settings Card
                // -------------------------------------------------------------
                Container(
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(18.0),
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
                      const Row(
                        children: [
                          Icon(Icons.settings_outlined, color: Color(0xFF1E40AF), size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Preferences & Settings',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                                size: 20,
                                color: isDark ? const Color(0xFFF59E0B) : const Color(0xFF1E40AF),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                isDark ? 'Dark Theme' : 'Light Theme',
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          Switch(
                            value: isDark,
                            activeThumbColor: const Color(0xFF1E40AF),
                            onChanged: (val) => onDarkModeToggle?.call(),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      _buildSettingsTile(
                        icon: Icons.lock_outline_rounded,
                        title: 'Change Password',
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Password reset link sent to engineer email.')),
                          );
                        },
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
                const SizedBox(height: 16),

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
                  const SizedBox(height: 24),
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
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color.fromRGBO(255, 255, 255, 0.08) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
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
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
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
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: const Color(0xFF64748B)),
                const SizedBox(width: 10),
                Text(title, style: const TextStyle(fontSize: 13)),
              ],
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
