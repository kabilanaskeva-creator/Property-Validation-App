import 'package:flutter/material.dart';
import '../../models/employee_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/employee_provider.dart';
import '../../screens/splash/splash_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/forgot_password_screen.dart';
import '../../screens/dashboard/dashboard_screen.dart';
import '../../screens/employees/employee_list_screen.dart';
import '../../screens/employees/employee_detail_screen.dart';
import '../../screens/employees/add_employee_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/expenses/expense_screen.dart';
import '../../screens/history/history_screen.dart';
import '../../screens/alerts/alerts_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';
  static const String dashboard = '/dashboard';
  static const String employees = '/employees';
  static const String employeeDetail = '/employee-detail';
  static const String addEmployee = '/add-employee';
  static const String profile = '/profile';
  static const String expenses = '/expenses';
  static const String history = '/history';
  static const String alerts = '/alerts';

  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    required AuthProvider authProvider,
    required EmployeeProvider employeeProvider,
  }) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(
          builder: (_) => SplashScreen(
            authProvider: authProvider,
            employeeProvider: employeeProvider,
          ),
        );
      case login:
        return MaterialPageRoute(
          builder: (_) => LoginScreen(
            authProvider: authProvider,
            employeeProvider: employeeProvider,
          ),
        );
      case forgotPassword:
        return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());
      case dashboard:
        return MaterialPageRoute(
          builder: (_) => DashboardScreen(
            authProvider: authProvider,
            employeeProvider: employeeProvider,
          ),
        );
      case employees:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('My Tasks')),
            body: EmployeeListScreen(provider: employeeProvider),
          ),
        );
      case employeeDetail:
        final task = settings.arguments as EmployeeModel? ?? employeeProvider.allTasks.first;
        return MaterialPageRoute(
          builder: (_) => EmployeeDetailScreen(
            task: task,
            provider: employeeProvider,
          ),
        );
      case addEmployee:
        return MaterialPageRoute(
          builder: (_) => AddEmployeeScreen(
            onAdd: (task) => employeeProvider.addTask(task),
          ),
        );
      case profile:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: ProfileScreen(
              authProvider: authProvider,
              employeeProvider: employeeProvider,
            ),
          ),
        );
      case expenses:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Expense & Claims')),
            body: ExpenseScreen(provider: employeeProvider),
          ),
        );
      case history:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Task History')),
            body: HistoryScreen(provider: employeeProvider),
          ),
        );
      case alerts:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Alerts')),
            body: AlertsScreen(provider: employeeProvider),
          ),
        );
      default:
        return MaterialPageRoute(
          builder: (_) => DashboardScreen(
            authProvider: authProvider,
            employeeProvider: employeeProvider,
          ),
        );
    }
  }
}
