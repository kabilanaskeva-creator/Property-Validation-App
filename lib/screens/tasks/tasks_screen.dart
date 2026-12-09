import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../providers/employee_provider.dart';
import '../../widgets/task_card.dart';
import '../employees/employee_detail_screen.dart';

class TasksScreen extends StatefulWidget {
  final EmployeeProvider provider;

  const TasksScreen({
    super.key,
    required this.provider,
  });

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _pillScrollController = ScrollController();

  final List<String> _filters = [
    'New',
    'Accepted',
    'In Progress',
    'Completed',
    'Rework',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _pillScrollController.dispose();
    super.dispose();
  }

  int _getCountForFilter(String filter) {
    switch (filter) {
      case 'New':
        return widget.provider.newCount;
      case 'Accepted':
        return widget.provider.acceptedCount;
      case 'In Progress':
        return widget.provider.inProgressCount;
      case 'Completed':
        return widget.provider.completedCount;
      case 'Rework':
        return widget.provider.reworkCount;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeFilter = widget.provider.taskFilter;
    final filteredTasks = widget.provider.filteredTasks;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Screen Title
          Text(
            'My Tasks',
            style: AppTextStyles.screenTitle.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          // Horizontal Filter Pills
          SizedBox(
            height: 38,
            child: ListView.separated(
              controller: _pillScrollController,
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final count = _getCountForFilter(filter);
                final isSelected = activeFilter.toLowerCase() == filter.toLowerCase();

                return GestureDetector(
                  onTap: () {
                    widget.provider.setTaskFilter(filter);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark ? AppColors.darkCard : Colors.white)
                          : (isDark ? Colors.grey[850] : Colors.transparent),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? (isDark ? AppColors.accent : const Color(0xFFD1D5DB))
                            : Colors.transparent,
                        width: 1.2,
                      ),
                      boxShadow: isSelected && !isDark
                          ? const [
                              BoxShadow(
                                color: Color.fromRGBO(0, 0, 0, 0.04),
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              )
                            ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        '$filter ($count)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? (isDark ? Colors.white : AppColors.textPrimary)
                              : (isDark ? Colors.grey[400] : AppColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // Search Field
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? const Color.fromRGBO(255, 255, 255, 0.1) : const Color(0xFFE5E7EB),
              ),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => widget.provider.setTaskSearch(val),
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Search file no / property',
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.grey[500] : const Color(0xFF9CA3AF),
                ),
                prefixIcon: Icon(
                  Icons.search,
                  size: 20,
                  color: isDark ? Colors.grey[400] : const Color(0xFF9CA3AF),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Filtered Task Cards
          if (filteredTasks.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40.0),
                child: Column(
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      size: 48,
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No tasks found for "$activeFilter"',
                      style: TextStyle(
                        color: isDark ? Colors.grey[400] : AppColors.textMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...filteredTasks.map((task) => TaskCard(
                  task: task,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EmployeeDetailScreen(
                          task: task,
                          provider: widget.provider,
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
