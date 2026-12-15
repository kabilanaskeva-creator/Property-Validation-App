import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../app/theme/ant_design_theme.dart';
import '../../app/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../providers/employee_provider.dart';
import '../../widgets/task_card.dart';
import '../../widgets/wave_header.dart';
import '../employees/employee_detail_screen.dart';

class HomeView extends StatelessWidget {
  final EmployeeProvider provider;
  final Function(int)? onNavigateTab;

  const HomeView({
    super.key,
    required this.provider,
    this.onNavigateTab,
  });

  String _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning,';
    } else if (hour < 17) {
      return 'Good afternoon,';
    } else {
      return 'Good evening,';
    }
  }

  void _showDateRangePopup(BuildContext context) {
    DateTime selectedStart = provider.dateRange?.start ?? DateTime(2026, 11, 1);
    DateTime selectedEnd = provider.dateRange?.end ?? DateTime(2026, 11, 30);
    String activePreset = '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          void applyPreset(String preset, DateTime start, DateTime end) {
            setDialogState(() {
              activePreset = preset;
              selectedStart = start;
              selectedEnd = end;
            });
          }

          return AlertDialog(
            insetPadding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 20.h),
            backgroundColor: isDark ? AppColors.darkCard : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
            contentPadding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(7.r),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E40AF).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          Icons.calendar_month_rounded,
                          color: const Color(0xFF1E40AF),
                          size: 20.sp,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Flexible(
                        child: Text(
                          'Select Date Range',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: isDark ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, size: 20.sp, color: Colors.grey),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Presets',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.grey[400] : AppColors.textMuted,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 6.h,
                      children: [
                        _presetChip(
                          label: 'All Dates',
                          isSelected: activePreset == 'all' ||
                              (provider.dateRange == null && activePreset.isEmpty),
                          isDark: isDark,
                          onTap: () {
                            provider.clearDateRange();
                            Navigator.of(ctx).pop();
                          },
                        ),
                        _presetChip(
                          label: 'Nov 2026',
                          isSelected: activePreset == 'nov',
                          isDark: isDark,
                          onTap: () => applyPreset('nov', DateTime(2026, 11, 1), DateTime(2026, 11, 30)),
                        ),
                        _presetChip(
                          label: 'Oct 2026',
                          isSelected: activePreset == 'oct',
                          isDark: isDark,
                          onTap: () => applyPreset('oct', DateTime(2026, 10, 1), DateTime(2026, 10, 31)),
                        ),
                        _presetChip(
                          label: 'This Week',
                          isSelected: activePreset == 'week',
                          isDark: isDark,
                          onTap: () => applyPreset('week', DateTime(2026, 11, 1), DateTime(2026, 11, 7)),
                        ),
                      ],
                    ),
                    SizedBox(height: 18.h),
                    Text(
                      'Custom Range',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.grey[400] : AppColors.textMuted,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        // Start Date
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10.r),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: selectedStart,
                                firstDate: DateTime(2025, 1, 1),
                                lastDate: DateTime(2027, 12, 31),
                              );
                              if (picked != null) {
                                setDialogState(() {
                                  selectedStart = picked;
                                  activePreset = 'custom';
                                  if (selectedEnd.isBefore(selectedStart)) {
                                    selectedEnd = selectedStart;
                                  }
                                });
                              }
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10.r),
                                border: Border.all(
                                  color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Start Date', style: TextStyle(fontSize: 10.sp, color: Colors.grey[500])),
                                  SizedBox(height: 2.h),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      DateFormatter.format(selectedStart),
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8.w),
                          child: Icon(Icons.arrow_forward_rounded, size: 16.sp, color: Colors.grey),
                        ),
                        // End Date
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10.r),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: selectedEnd,
                                firstDate: selectedStart,
                                lastDate: DateTime(2027, 12, 31),
                              );
                              if (picked != null) {
                                setDialogState(() {
                                  selectedEnd = picked;
                                  activePreset = 'custom';
                                });
                              }
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10.r),
                                border: Border.all(
                                  color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('End Date', style: TextStyle(fontSize: 10.sp, color: Colors.grey[500])),
                                  SizedBox(height: 2.h),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      DateFormatter.format(selectedEnd),
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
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
            actions: [
              AntButton.defaultBtn(
                text: 'Reset',
                onPressed: () {
                  provider.clearDateRange();
                  Navigator.of(ctx).pop();
                },
                height: 36,
              ),
              AntButton.primary(
                text: 'Apply Filter',
                icon: Icons.check_rounded,
                onPressed: () {
                  provider.setDateRange(DateTimeRange(start: selectedStart, end: selectedEnd));
                  Navigator.of(ctx).pop();
                },
                height: 36,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _presetChip({
    required String label,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return AntTapFeedback(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isSelected
              ? AntColors.primary
              : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(6.r),
          border: Border.all(
            color: isSelected
                ? AntColors.primary
                : (isDark ? const Color(0xFF475569) : AntColors.border),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.sp,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF475569)),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Metric Card with Smooth Count Animation & Soft Tint Circle Icon
  // ---------------------------------------------------------------------------
  Widget _buildMetricCard(
    BuildContext context, {
    required int count,
    required String label,
    required Color color,
    required Color bgColor,
    required Color borderColor,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18.r),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 13.h),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: isDark
                    ? const Color.fromRGBO(255, 255, 255, 0.08)
                    : const Color(0xFFE2E8F0),
                width: 1.0,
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
                // Icon circle and large count
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: EdgeInsets.all(7.r),
                      decoration: BoxDecoration(
                        color: bgColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                      child: Icon(icon, size: 16.sp, color: color),
                    ),
                    SizedBox(width: 4.w),
                    // Animated Count
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: count.toDouble()),
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          builder: (context, val, child) {
                            return Text(
                              val.toInt().toString(),
                              style: TextStyle(
                                fontSize: 24.sp,
                                fontWeight: FontWeight.w800,
                                color: color,
                                letterSpacing: -0.8,
                                height: 1.1,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visits = provider.upcomingSiteVisits;
    final activeRange = provider.dateRange;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // -------------------------------------------------------------------
          // Hero Organic Wave Banner matching Center Screen in Reference
          // -------------------------------------------------------------------
          WaveHeader(
            height: 110,
            child: Padding(
              padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 26.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _getTimeGreeting(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xD9FFFFFF),
                            letterSpacing: 0.2,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'Hi, Ravi Shankar',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 22.sp,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  // On-Duty Status Pill on Header with AntPulseDot
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AntPulseDot(size: 6, color: Color(0xFF34D399)),
                        SizedBox(width: 6.w),
                        Text(
                          'On Duty',
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // -------------------------------------------------------------
                // Floating Top Card: Ant Design Date Range Filter
                // -------------------------------------------------------------
                Transform.translate(
                  offset: Offset(0, -18.h),
                  child: AntTapFeedback(
                    onTap: () => _showDateRangePopup(context),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOutCubic,
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: activeRange != null
                              ? AntColors.primaryBorder
                              : (isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFE5E7EB)),
                          width: activeRange != null ? 1.2 : 1.0,
                        ),
                        boxShadow: isDark
                            ? []
                            : [
                                BoxShadow(
                                  color: activeRange != null
                                      ? AntColors.primary.withValues(alpha: 0.08)
                                      : const Color.fromRGBO(15, 23, 42, 0.05),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36.r,
                            height: 36.r,
                            decoration: BoxDecoration(
                              color: activeRange != null
                                  ? AntColors.primaryBg
                                  : (isDark
                                      ? const Color(0xFF334155)
                                      : const Color(0xFFF5F7FA)),
                              borderRadius: BorderRadius.circular(8.r),
                              border: Border.all(
                                color: activeRange != null
                                    ? AntColors.primaryBorder
                                    : (isDark
                                        ? const Color(0xFF475569)
                                        : AntColors.borderSecondary),
                              ),
                            ),
                            child: Icon(
                              Icons.date_range_rounded,
                              color: activeRange != null
                                  ? AntColors.primary
                                  : (isDark ? Colors.grey[300] : AntColors.textSecondary),
                              size: 18.sp,
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Date Range',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          fontWeight: FontWeight.w500,
                                          color: isDark ? Colors.grey[400] : AntColors.textTertiary,
                                        ),
                                      ),
                                    ),
                                    if (activeRange != null) ...[
                                      SizedBox(width: 6.w),
                                      AntTag.processing(text: 'Active', showDot: true),
                                    ],
                                  ],
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  activeRange != null
                                      ? '${DateFormatter.format(activeRange.start)}  →  ${DateFormatter.format(activeRange.end)}'
                                      : 'All scheduled dates',
                                  style: TextStyle(
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white : AntColors.textPrimary,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (activeRange != null) ...[
                            AntTapFeedback(
                              onTap: () => provider.clearDateRange(),
                              child: Container(
                                padding: EdgeInsets.all(6.r),
                                margin: EdgeInsets.only(right: 6.w),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF334155) : AntColors.bgMuted,
                                  borderRadius: BorderRadius.circular(6.r),
                                  border: Border.all(
                                    color: isDark ? const Color(0xFF475569) : AntColors.border,
                                  ),
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 14.sp,
                                  color: isDark ? Colors.grey[300] : AntColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                          AntButton(
                            text: activeRange != null ? 'Change' : 'Set Range',
                            icon: Icons.tune_rounded,
                            isPrimary: activeRange == null,
                            height: 32,
                            fontSize: 12,
                            padding: EdgeInsets.symmetric(horizontal: 10.w),
                            onPressed: () => _showDateRangePopup(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // -------------------------------------------------------------
                // 2x2 + 1 Metric Grid (New, Accepted, In Progress, Rework, Completed)
                // -------------------------------------------------------------
                Row(
                  children: [
                    _buildMetricCard(
                      context,
                      count: provider.newCount,
                      label: 'New',
                      color: AppColors.newBlue,
                      bgColor: AppColors.newBlueBg,
                      borderColor: AppColors.newBlueBorder,
                      icon: Icons.fiber_new_rounded,
                      onTap: () {
                        provider.setTaskFilter('New');
                        onNavigateTab?.call(1);
                      },
                    ),
                    SizedBox(width: 10.w),
                    _buildMetricCard(
                      context,
                      count: provider.acceptedCount,
                      label: 'Accepted',
                      color: AppColors.acceptedTeal,
                      bgColor: AppColors.acceptedTealBg,
                      borderColor: AppColors.acceptedTealBorder,
                      icon: Icons.check_circle_outline_rounded,
                      onTap: () {
                        provider.setTaskFilter('Accepted');
                        onNavigateTab?.call(1);
                      },
                    ),
                    SizedBox(width: 10.w),
                    _buildMetricCard(
                      context,
                      count: provider.inProgressCount,
                      label: 'In Progress',
                      color: AppColors.inProgressOrange,
                      bgColor: AppColors.inProgressOrangeBg,
                      borderColor: AppColors.inProgressOrangeBorder,
                      icon: Icons.pending_actions_rounded,
                      onTap: () {
                        provider.setTaskFilter('In Progress');
                        onNavigateTab?.call(1);
                      },
                    ),
                  ],
                ),
                SizedBox(height: 10.h),

                Row(
                  children: [
                    _buildMetricCard(
                      context,
                      count: provider.reworkCount,
                      label: 'Rework',
                      color: AppColors.reworkRed,
                      bgColor: AppColors.reworkRedBg,
                      borderColor: AppColors.reworkRedBorder,
                      icon: Icons.replay_rounded,
                      onTap: () {
                        provider.setTaskFilter('Rework');
                        onNavigateTab?.call(1);
                      },
                    ),
                    SizedBox(width: 10.w),
                    _buildMetricCard(
                      context,
                      count: provider.completedCount,
                      label: 'Completed',
                      color: AppColors.completedGreen,
                      bgColor: AppColors.completedGreenBg,
                      borderColor: AppColors.completedGreenBorder,
                      icon: Icons.task_alt_rounded,
                      onTap: () {
                        onNavigateTab?.call(3); // History
                      },
                    ),
                    SizedBox(width: 10.w),
                    const Expanded(child: SizedBox()),
                  ],
                ),
                SizedBox(height: 24.h),

                // -------------------------------------------------------------
                // Section Title: Upcoming Site Visits
                // -------------------------------------------------------------
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 4.w,
                            height: 18.h,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E40AF),
                              borderRadius: BorderRadius.circular(2.r),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              'Upcoming site visits',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17.sp,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    AntTag.processing(
                      text: '${visits.length} ${visits.length == 1 ? 'visit' : 'visits'}',
                    ),
                  ],
                ),
                SizedBox(height: 12.h),

                // -------------------------------------------------------------
                // List of Site Visit Cards matching Reference Style
                // -------------------------------------------------------------
                if (visits.isEmpty)
                  Center(
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 36.h, horizontal: 20.w),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(
                          color: isDark
                              ? const Color.fromRGBO(255, 255, 255, 0.08)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.event_busy_rounded,
                            size: 38.sp,
                            color: isDark ? Colors.grey[600] : Colors.grey[400],
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            activeRange != null
                                ? 'No site visits found for selected date range'
                                : 'No upcoming site visits scheduled',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w500,
                              color: isDark ? Colors.grey[400] : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...visits.map((task) => TaskCard(
                        task: task,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EmployeeDetailScreen(
                                task: task,
                                provider: provider,
                              ),
                            ),
                          );
                        },
                      )),
                SizedBox(height: 28.h),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
