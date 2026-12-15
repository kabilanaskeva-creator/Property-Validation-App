import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isEditable ? Icons.edit_outlined : Icons.lock_outline_rounded,
            size: 11.5.sp,
            color: fgColor,
          ),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              isEditable
                  ? 'Editable · ${widget.task.remainingEditShortLabel}'
                  : 'Non-Editable',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w700,
                color: fgColor,
              ),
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
      margin: EdgeInsets.only(bottom: 12.h),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18.r),
          onTap: widget.onTap,
          child: Padding(
            padding: EdgeInsets.all(14.r),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Date Badge (Matching Reference Image "22 May")
                Container(
                  width: 48.w,
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        day,
                        style: TextStyle(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                          height: 1.1,
                        ),
                      ),
                      SizedBox(height: 1.h),
                      Text(
                        month,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.grey[400]
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 12.w),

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
                                fontSize: 15.sp,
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
                          SizedBox(width: 6.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(12.r),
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
                                  SizedBox(width: 4.w),
                                ],
                                Text(
                                  task.status,
                                  style: TextStyle(
                                    fontSize: 10.5.sp,
                                    fontWeight: FontWeight.w700,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6.h),

                      // Customer & Bank Row
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 14.sp,
                            color: isDark
                                ? Colors.grey[400]
                                : const Color(0xFF64748B),
                          ),
                          SizedBox(width: 4.w),
                          Expanded(
                            child: Text(
                              task.customerName,
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? Colors.grey[300]
                                    : const Color(0xFF475569),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Icon(
                            Icons.account_balance_outlined,
                            size: 14.sp,
                            color: isDark
                                ? Colors.grey[400]
                                : const Color(0xFF64748B),
                          ),
                          SizedBox(width: 4.w),
                          Expanded(
                            child: Text(
                              task.bankName,
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? Colors.grey[300]
                                    : const Color(0xFF475569),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6.h),

                      // Location & File No Row (Wrap prevents overflow on narrow screens / large text)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(top: 1.5.h),
                            child: Icon(
                              Icons.location_on_outlined,
                              size: 14.sp,
                              color: isDark
                                  ? Colors.grey[400]
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          SizedBox(width: 4.w),
                          Expanded(
                            child: Wrap(
                              spacing: 6.w,
                              runSpacing: 4.h,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  task.location,
                                  style: TextStyle(
                                    fontSize: 11.5.sp,
                                    color: isDark
                                        ? Colors.grey[400]
                                        : const Color(0xFF64748B),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6.w,
                                    vertical: 2.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(6.r),
                                  ),
                                  child: Text(
                                    task.fileNo,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.grey[300]
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                                if (task.isOverdue)
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6.w,
                                      vertical: 2.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.overdueRedBg,
                                      borderRadius: BorderRadius.circular(6.r),
                                    ),
                                    child: Text(
                                      'Overdue',
                                      style: TextStyle(
                                        fontSize: 9.5.sp,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.overdueRed,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (task.isCompletedTask && task.completedAt != null) ...[
                        SizedBox(height: 8.h),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 12.sp,
                              color: isDark
                                  ? Colors.grey[400]
                                  : const Color(0xFF64748B),
                            ),
                            SizedBox(width: 4.w),
                            Expanded(
                              child: Text(
                                _formatSubmissionTime(
                                  context,
                                  task.completedAt!,
                                ),
                                style: TextStyle(
                                  fontSize: 10.5.sp,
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
                        SizedBox(height: 8.h),
                        _buildEditStatusTag(isDark),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: 4.w),
                // Forward arrow chevron
                Padding(
                  padding: EdgeInsets.only(top: 14.h),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: isDark ? Colors.grey[500] : const Color(0xFF94A3B8),
                    size: 20.sp,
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
