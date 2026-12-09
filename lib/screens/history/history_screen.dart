import 'package:flutter/material.dart';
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
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 18.0),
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
          const SizedBox(height: 12),

          // Subtitle: Completed tasks (5)
          Text(
            'Completed tasks (${completedTasks.length})',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.grey[200] : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          // List of Completed Task Cards
          if (completedTasks.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40.0),
                child: Text(
                  'No completed tasks yet',
                  style: TextStyle(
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
