import 'package:flutter/material.dart';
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
            backgroundColor: isDark ? AppColors.darkCard : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E40AF).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.calendar_month_rounded,
                        color: Color(0xFF1E40AF),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Select Date Range',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20, color: Colors.grey),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick Presets',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.grey[400] : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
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
                const SizedBox(height: 18),
                Text(
                  'Custom Range',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.grey[400] : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    // Start Date
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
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
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Start Date', style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                              const SizedBox(height: 2),
                              Text(
                                DateFormatter.format(selectedStart),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.grey),
                    ),
                    // End Date
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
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
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('End Date', style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                              const SizedBox(height: 2),
                              Text(
                                DateFormatter.format(selectedEnd),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : AppColors.textPrimary,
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AntColors.primary
              : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected
                ? AntColors.primary
                : (isDark ? const Color(0xFF475569) : AntColors.border),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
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
          borderRadius: BorderRadius.circular(18.0),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 14.0),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(18.0),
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
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: bgColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                      child: Icon(icon, size: 16, color: color),
                    ),
                    // Animated Count
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: count.toDouble()),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      builder: (context, val, child) {
                        return Text(
                          val.toInt().toString(),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: color,
                            letterSpacing: -0.8,
                            height: 1.1,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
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
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _getTimeGreeting(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xD9FFFFFF),
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Hi, Ravi Shankar',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                  // On-Duty Status Pill on Header with AntPulseDot
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AntPulseDot(size: 6, color: Color(0xFF34D399)),
                        SizedBox(width: 6),
                        Text(
                          'On Duty',
                          style: TextStyle(
                            fontSize: 11,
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
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // -------------------------------------------------------------
                // Floating Top Card: Ant Design Date Range Filter
                // -------------------------------------------------------------
                Transform.translate(
                  offset: const Offset(0, -18),
                  child: AntTapFeedback(
                    onTap: () => _showDateRangePopup(context),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOutCubic,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(10),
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
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: activeRange != null
                                  ? AntColors.primaryBg
                                  : (isDark
                                      ? const Color(0xFF334155)
                                      : const Color(0xFFF5F7FA)),
                              borderRadius: BorderRadius.circular(8),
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
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Date Range',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: isDark ? Colors.grey[400] : AntColors.textTertiary,
                                      ),
                                    ),
                                    if (activeRange != null) ...[
                                      const SizedBox(width: 6),
                                      AntTag.processing(text: 'Active', showDot: true),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  activeRange != null
                                      ? '${DateFormatter.format(activeRange.start)}  →  ${DateFormatter.format(activeRange.end)}'
                                      : 'All scheduled dates',
                                  style: TextStyle(
                                    fontSize: 13,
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
                                padding: const EdgeInsets.all(6),
                                margin: const EdgeInsets.only(right: 6),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF334155) : AntColors.bgMuted,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isDark ? const Color(0xFF475569) : AntColors.border,
                                  ),
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 14,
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
                            padding: const EdgeInsets.symmetric(horizontal: 10),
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
                    const SizedBox(width: 10),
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
                    const SizedBox(width: 10),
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
                const SizedBox(height: 10),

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
                    const SizedBox(width: 10),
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
                    const SizedBox(width: 10),
                    const Expanded(child: SizedBox()),
                  ],
                ),
                const SizedBox(height: 24),

                // -------------------------------------------------------------
                // Section Title: Upcoming Site Visits
                // -------------------------------------------------------------
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 18,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E40AF),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Upcoming site visits',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    AntTag.processing(
                      text: '${visits.length} ${visits.length == 1 ? 'visit' : 'visits'}',
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // -------------------------------------------------------------
                // List of Site Visit Cards matching Reference Style
                // -------------------------------------------------------------
                if (visits.isEmpty)
                  Center(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 36.0, horizontal: 20),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(16),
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
                            size: 38,
                            color: isDark ? Colors.grey[600] : Colors.grey[400],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            activeRange != null
                                ? 'No site visits found for selected date range'
                                : 'No upcoming site visits scheduled',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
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
                const SizedBox(height: 28),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
