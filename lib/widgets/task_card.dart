import 'dart:async';

import 'package:flutter/material.dart';

import '../app/theme/ant_design_theme.dart';
import '../app/theme/app_colors.dart';
import '../models/employee_model.dart';

class TaskCard extends StatefulWidget {
  final EmployeeModel task;
  final VoidCallback? onTap;

  const TaskCard({super.key, required this.task, this.onTap});

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard> {
  Timer? _editTimer;

  @override
  void initState() {
    super.initState();
    _syncEditTimer();
  }

  @override
  void didUpdateWidget(covariant TaskCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.task.completedAt != widget.task.completedAt ||
        oldWidget.task.status != widget.task.status ||
        oldWidget.task.currentStage != widget.task.currentStage) {
      _syncEditTimer();
    }
  }

  void _syncEditTimer() {
    _editTimer?.cancel();
    _editTimer = null;
    if (widget.task.isEditWindowActive) {
      _editTimer = Timer.periodic(const Duration(seconds: 20), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() {});
        if (!widget.task.isEditWindowActive) {
          timer.cancel();
        }
      });
    }
  }

  @override
  void dispose() {
    _editTimer?.cancel();
    super.dispose();
  }

  Widget _buildEditStatusTag(bool isDark) {
    final isEditable = widget.task.isEditWindowActive;
    final bgColor = isEditable
        ? (isDark
              ? const Color(0xFF78350F).withValues(alpha: 0.3)
              : const Color(0xFFFFFBEB))
        : (isDark
              ? const Color(0xFF334155).withValues(alpha: 0.55)
              : const Color(0xFFF1F5F9));
    final borderColor = isEditable
        ? (isDark
              ? const Color(0xFFF59E0B).withValues(alpha: 0.5)
              : const Color(0xFFFCD34D))
        : (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1));
    final fgColor = isEditable
        ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309))
        : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isEditable ? Icons.edit_outlined : Icons.lock_outline_rounded,
            size: 11.5,
            color: fgColor,
          ),
          const SizedBox(width: 4),
          Text(
            isEditable
                ? 'Editable · ${widget.task.remainingEditShortLabel}'
                : 'Non-Editable',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }

  String _formatSubmissionTime(BuildContext context, DateTime completedAt) {
    final localTime = completedAt.toLocal();
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatMediumDate(localTime);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(localTime),
    );
    return 'Submitted · $date at $time';
  }

  Color _getStatusTextColor(String status) {
    switch (status) {
      case 'New':
        return AppColors.newBlue;
      case 'Accepted':
        return AppColors.acceptedTeal;
      case 'In Progress':
        return AppColors.inProgressOrange;
      case 'Rework':
        return AppColors.reworkRed;
      case 'Completed':
        return AppColors.completedGreen;
      default:
        return AppColors.textSecondary;
    }
  }

  Color _getStatusBgColor(String status) {
    switch (status) {
      case 'New':
        return AppColors.newBlueBg;
      case 'Accepted':
        return AppColors.acceptedTealBg;
      case 'In Progress':
        return AppColors.inProgressOrangeBg;
      case 'Rework':
        return AppColors.reworkRedBg;
      case 'Completed':
        return AppColors.completedGreenBg;
      default:
        return AppColors.divider;
    }
  }

  Color _getStatusBorderColor(String status) {
    switch (status) {
      case 'New':
        return AppColors.newBlueBorder;
      case 'Accepted':
        return AppColors.acceptedTealBorder;
      case 'In Progress':
        return AppColors.inProgressOrangeBorder;
      case 'Rework':
        return AppColors.reworkRedBorder;
      case 'Completed':
        return AppColors.completedGreenBorder;
      default:
        return Colors.transparent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = _getStatusTextColor(task.status);
    final statusBg = _getStatusBgColor(task.status);
    final statusBorder = _getStatusBorderColor(task.status);

    // Extract Day and Month for the left date badge (matching reference image)
    String day = '02';
    String month = 'Nov';
    final parts = task.date.trim().split(' ');
    if (parts.length >= 2) {
      day = parts[0];
      month = parts[1];
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18.0),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Date Badge (Matching Reference Image "22 May")
                Container(
                  width: 48,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        day,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        month,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.grey[400]
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Middle Content: Title, Status Chip, Metadata
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              task.propertyName,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: statusBorder,
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (task.status == 'In Progress') ...[
                                  const AntPulseDot(
                                    size: 5,
                                    color: AntColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  task.status,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Customer & Bank Row
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: isDark
                                ? Colors.grey[400]
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              task.customerName,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? Colors.grey[300]
                                    : const Color(0xFF475569),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.account_balance_outlined,
                            size: 14,
                            color: isDark
                                ? Colors.grey[400]
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              task.bankName,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? Colors.grey[300]
                                    : const Color(0xFF475569),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Location & File No Row
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: isDark
                                ? Colors.grey[400]
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              task.location,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isDark
                                    ? Colors.grey[400]
                                    : const Color(0xFF64748B),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              task.fileNo,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.grey[300]
                                    : const Color(0xFF475569),
                              ),
                            ),
                          ),
                          if (task.isOverdue) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.overdueRedBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Overdue',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.overdueRed,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (task.isCompletedTask && task.completedAt != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 12,
                              color: isDark
                                  ? Colors.grey[400]
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                _formatSubmissionTime(
                                  context,
                                  task.completedAt!,
                                ),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: isDark
                                      ? Colors.grey[400]
                                      : const Color(0xFF64748B),
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (task.isCompletedTask) ...[
                        const SizedBox(height: 8),
                        _buildEditStatusTag(isDark),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                // Forward arrow chevron
                Padding(
                  padding: const EdgeInsets.only(top: 14.0),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: isDark ? Colors.grey[500] : const Color(0xFF94A3B8),
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
