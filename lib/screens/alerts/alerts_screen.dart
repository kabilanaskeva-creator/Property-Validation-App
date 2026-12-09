import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../providers/employee_provider.dart';
import '../employees/employee_detail_screen.dart';

class AlertsScreen extends StatefulWidget {
  final EmployeeProvider provider;
  final Function(int)? onNavigateTab;
  final void Function(String title, String desc, String? fileNo)? onTriggerPush;

  const AlertsScreen({
    super.key,
    required this.provider,
    this.onNavigateTab,
    this.onTriggerPush,
  });

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  void _triggerTestPushNotification() {
    if (widget.onTriggerPush != null) {
      widget.onTriggerPush!(
        'New site assignment',
        'VAL/2026/0105 — Green Meadows Villa, OMR. Visit on 05 Nov.',
        'VAL/2026/0103',
      );
    } else {
      widget.provider.triggerPushNotification(
        title: 'New site assignment',
        description: 'VAL/2026/0105 — Green Meadows Villa, OMR. Visit on 05 Nov.',
        fileNo: 'VAL/2026/0103',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeFilter = widget.provider.alertFilter;
    final alerts = widget.provider.filteredAlerts;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title: Alerts
          Text(
            'Alerts',
            style: AppTextStyles.screenTitle.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          // Row with Filter Pills and Mark all read button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Filter pills: All, Unread
              Row(
                children: [
                  GestureDetector(
                    onTap: () => widget.provider.setAlertFilter('All'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: activeFilter == 'All'
                            ? (isDark ? AppColors.darkCard : Colors.white)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: activeFilter == 'All'
                              ? (isDark ? AppColors.accent : const Color(0xFFD1D5DB))
                              : Colors.transparent,
                        ),
                        boxShadow: activeFilter == 'All' && !isDark
                            ? const [
                                BoxShadow(
                                  color: Color.fromRGBO(0, 0, 0, 0.04),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                )
                              ]
                            : [],
                      ),
                      child: Text(
                        'All',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: activeFilter == 'All' ? FontWeight.w700 : FontWeight.w500,
                          color: activeFilter == 'All'
                              ? (isDark ? Colors.white : AppColors.textPrimary)
                              : (isDark ? Colors.grey[400] : AppColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => widget.provider.setAlertFilter('Unread'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: activeFilter == 'Unread'
                            ? (isDark ? AppColors.darkCard : Colors.white)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: activeFilter == 'Unread'
                              ? (isDark ? AppColors.accent : const Color(0xFFD1D5DB))
                              : Colors.transparent,
                        ),
                        boxShadow: activeFilter == 'Unread' && !isDark
                            ? const [
                                BoxShadow(
                                  color: Color.fromRGBO(0, 0, 0, 0.04),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                )
                              ]
                            : [],
                      ),
                      child: Text(
                        'Unread',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: activeFilter == 'Unread' ? FontWeight.w700 : FontWeight.w500,
                          color: activeFilter == 'Unread'
                              ? (isDark ? Colors.white : AppColors.textPrimary)
                              : (isDark ? Colors.grey[400] : AppColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Action button: Mark all read
              OutlinedButton(
                onPressed: () {
                  widget.provider.markAllAlertsRead();
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: isDark ? AppColors.darkCard : Colors.white,
                  side: BorderSide(
                    color: isDark ? const Color.fromRGBO(255, 255, 255, 0.1) : const Color(0xFFD1D5DB),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                child: Text(
                  'Mark all read',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Push Notification Simulation Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color.fromRGBO(13, 71, 161, 0.3) : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color.fromRGBO(37, 99, 235, 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.podcasts_outlined, color: AppColors.newBlue, size: 20),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Push Notifications Active',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.newBlue,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _triggerTestPushNotification,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    '+ Trigger Push',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.newBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Notification Cards List
          if (alerts.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40.0),
                child: Text(
                  'No alerts available',
                  style: TextStyle(
                    color: isDark ? Colors.grey[400] : AppColors.textMuted,
                  ),
                ),
              ),
            )
          else
            ...alerts.map((alert) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12.0),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(16.0),
                  border: Border.all(
                    color: isDark ? const Color.fromRGBO(255, 255, 255, 0.08) : const Color(0xFFEDF2F7),
                  ),
                  boxShadow: isDark
                      ? []
                      : const [
                          BoxShadow(
                            color: Color.fromRGBO(0, 0, 0, 0.02),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row: unread dot + Title + Time ago
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (!alert.isRead) ...[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.newBlue,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Text(
                            alert.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          alert.timeAgo,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.grey[400] : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Description text
                    Text(
                      alert.description,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.grey[300] : AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Action link: Open record ->
                    GestureDetector(
                      onTap: () {
                        widget.provider.markAlertRead(alert.id);
                        if (alert.relatedFileNo != null) {
                          final match = widget.provider.allTasks.firstWhere(
                            (t) => t.fileNo == alert.relatedFileNo,
                            orElse: () => widget.provider.allTasks.first,
                          );
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EmployeeDetailScreen(task: match),
                            ),
                          );
                        } else {
                          widget.onNavigateTab?.call(1);
                        }
                      },
                      child: const Text(
                        'Open record →',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.newBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
