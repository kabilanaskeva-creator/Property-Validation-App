import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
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
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.h),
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
          SizedBox(height: 16.h),

          // Row with Filter Pills and Mark all read button (full-width Wrap preserves right alignment and prevents overflow)
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Filter pills: All, Unread
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => widget.provider.setAlertFilter('All'),
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                        decoration: BoxDecoration(
                          color: activeFilter == 'All'
                              ? (isDark ? AppColors.darkCard : Colors.white)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10.r),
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
                            fontSize: 14.sp,
                            fontWeight: activeFilter == 'All' ? FontWeight.w700 : FontWeight.w500,
                            color: activeFilter == 'All'
                                ? (isDark ? Colors.white : AppColors.textPrimary)
                                : (isDark ? Colors.grey[400] : AppColors.textMuted),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    GestureDetector(
                      onTap: () => widget.provider.setAlertFilter('Unread'),
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                        decoration: BoxDecoration(
                          color: activeFilter == 'Unread'
                              ? (isDark ? AppColors.darkCard : Colors.white)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10.r),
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
                            fontSize: 14.sp,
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
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                  ),
                  child: Text(
                    'Mark all read',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),

          // Push Notification Simulation Bar
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: isDark ? const Color.fromRGBO(13, 71, 161, 0.3) : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: const Color.fromRGBO(37, 99, 235, 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.podcasts_outlined, color: AppColors.newBlue, size: 20.sp),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    'Push Notifications Active',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.newBlue,
                    ),
                  ),
                ),
                SizedBox(width: 6.w),
                TextButton(
                  onPressed: _triggerTestPushNotification,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    '+ Trigger Push',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.newBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),

          // Notification Cards List
          if (alerts.isEmpty)
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40.h),
                child: Text(
                  'No alerts available',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: isDark ? Colors.grey[400] : AppColors.textMuted,
                  ),
                ),
              ),
            )
          else
            ...alerts.map((alert) {
              return Container(
                margin: EdgeInsets.only(bottom: 12.h),
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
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
                            width: 8.r,
                            height: 8.r,
                            decoration: const BoxDecoration(
                              color: AppColors.newBlue,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 8.w),
                        ],
                        Expanded(
                          child: Text(
                            alert.title,
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          alert.timeAgo,
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: isDark ? Colors.grey[400] : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),

                    // Description text
                    Text(
                      alert.description,
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: isDark ? Colors.grey[300] : AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: 10.h),

                    // Action link: Open record ->
                    GestureDetector(
                      onTap: () {
                        widget.provider.markAlertRead(alert.id);
                        if ((alert.assignmentId != null ||
                                alert.relatedFileNo != null) &&
                            widget.provider.allTasks.isNotEmpty) {
                          final match = widget.provider.allTasks.firstWhere(
                            (t) =>
                                (alert.assignmentId != null &&
                                    t.id == alert.assignmentId) ||
                                (alert.relatedFileNo != null &&
                                    t.fileNo == alert.relatedFileNo),
                            orElse: () => widget.provider.allTasks.first,
                          );
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EmployeeDetailScreen(
                                task: match,
                                provider: widget.provider,
                              ),
                            ),
                          );
                        } else {
                          widget.onNavigateTab?.call(1);
                        }
                      },
                      child: Text(
                        'Open record →',
                        style: TextStyle(
                          fontSize: 13.sp,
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
