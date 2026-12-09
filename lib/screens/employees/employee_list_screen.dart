import 'package:flutter/material.dart';
import '../../providers/employee_provider.dart';
import '../tasks/tasks_screen.dart';

class EmployeeListScreen extends StatelessWidget {
  final EmployeeProvider provider;

  const EmployeeListScreen({
    super.key,
    required this.provider,
  });

  @override
  Widget build(BuildContext context) {
    return TasksScreen(provider: provider);
  }
}
