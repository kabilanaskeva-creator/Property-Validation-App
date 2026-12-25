import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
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

    return RefreshIndicator(
      onRefresh: () => widget.provider.useLiveBackend
          ? widget.provider.syncAll()
          : Future<void>.value(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.h),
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
          SizedBox(height: 16.h),

          // Horizontal Filter Pills
          SizedBox(
            height: 38.h.clamp(34.0, 46.0),
            child: ListView.separated(
              controller: _pillScrollController,
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, _) => SizedBox(width: 8.w),
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final count = _getCountForFilter(filter);
                final isSelected = activeFilter.toLowerCase() == filter.toLowerCase();

                return GestureDetector(
                  onTap: () {
                    widget.provider.setTaskFilter(filter);
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark ? AppColors.darkCard : Colors.white)
                          : (isDark ? Colors.grey[850] : Colors.transparent),
                      borderRadius: BorderRadius.circular(10.r),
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
                          fontSize: 13.sp,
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
          SizedBox(height: 10.h),

          // Search Field
          Container(
            constraints: BoxConstraints(minHeight: 44.h),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(
                color: isDark ? const Color.fromRGBO(255, 255, 255, 0.1) : const Color(0xFFE5E7EB),
              ),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => widget.provider.setTaskSearch(val),
              style: TextStyle(
                fontSize: 14.sp,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Search file no / property',
                hintStyle: TextStyle(
                  fontSize: 14.sp,
                  color: isDark ? Colors.grey[500] : const Color(0xFF9CA3AF),
                ),
                prefixIcon: Icon(
                  Icons.search,
                  size: 20.sp,
                  color: isDark ? Colors.grey[400] : const Color(0xFF9CA3AF),
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 11.h, horizontal: 12.w),
              ),
            ),
          ),
          SizedBox(height: 16.h),

          // Filtered Task Cards
          if (filteredTasks.isEmpty)
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40.h),
                child: Column(
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      size: 48.sp,
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      'No tasks found for "$activeFilter"',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark ? Colors.grey[400] : AppColors.textMuted,
                        fontSize: 14.sp,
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
      ),
    );
  }
}
