import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'tracking_manager.dart';
import 'tracking_models.dart';

class TrackingStatusBanner extends StatelessWidget {
  final String inspectionId;
  final TrackingManager? manager;

  const TrackingStatusBanner({
    super.key,
    required this.inspectionId,
    this.manager,
  });

  @override
  Widget build(BuildContext context) {
    if (!TrackingFeatureConfig.enabled) return const SizedBox.shrink();
    final mgr = manager ?? TrackingManager.instance;
    return AnimatedBuilder(
      animation: mgr,
      builder: (context, _) {
        final isThisActive =
            mgr.isTrackingActive && mgr.activeInspectionId == inspectionId;
        final pending = mgr.pendingSyncCount;
        if (!isThisActive && pending == 0 && mgr.lastNotice == null) {
          return const SizedBox.shrink();
        }

        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bg = isThisActive
            ? (isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5))
            : (isDark ? const Color(0xFF78350F) : const Color(0xFFFFFBEB));
        final border = isThisActive
            ? const Color(0xFF10B981)
            : const Color(0xFFF59E0B);
        final textColor = isThisActive
            ? (isDark ? const Color(0xFFA7F3D0) : const Color(0xFF065F46))
            : (isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E));

        final label = isThisActive
            ? (pending > 0
                  ? 'Live GPS Tracking Active · $pending offline point(s) queued'
                  : 'Live GPS Tracking Active (every ~30s)')
            : (mgr.lastNotice ??
                  '$pending offline GPS point(s) waiting to sync');

        return Container(
          width: double.infinity,
          margin: EdgeInsets.only(bottom: 10.h),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: border.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Icon(
                isThisActive
                    ? Icons.my_location_rounded
                    : Icons.sync_problem_rounded,
                size: 16.sp,
                color: border,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
              if (pending > 0)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: mgr.flushOfflineQueues,
                  child: Text(
                    'Sync',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
