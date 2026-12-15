import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../providers/employee_provider.dart';
import '../../widgets/task_card.dart';
import '../employees/employee_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  final EmployeeProvider provider;

  const HistoryScreen({
    super.key,
    required this.provider,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final completedTasks = provider.completedTasks;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title: Task History
          Text(
            'Task History',
            style: AppTextStyles.screenTitle.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 12.h),

          // Subtitle: Completed tasks (5)
          Text(
            'Completed tasks (${completedTasks.length})',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.grey[200] : AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 16.h),

          // List of Completed Task Cards
          if (completedTasks.isEmpty)
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40.h),
                child: Text(
                  'No completed tasks yet',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: isDark ? Colors.grey[400] : AppColors.textMuted,
                  ),
                ),
              ),
            )
          else
            ...completedTasks.map((task) => TaskCard(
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
        ],
      ),
    );
  }
}
