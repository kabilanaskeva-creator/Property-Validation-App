import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../core/constants/app_constants.dart';
import '../providers/auth_provider.dart';
import '../providers/employee_provider.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

class EmployeeApp extends StatefulWidget {
  const EmployeeApp({super.key});

  @override
  State<EmployeeApp> createState() => _EmployeeAppState();
}

class _EmployeeAppState extends State<EmployeeApp> {
  late final AuthProvider _authProvider;
  late final EmployeeProvider _employeeProvider;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider();
    _employeeProvider = EmployeeProvider();

    _authProvider.addListener(_onStateChange);
    _employeeProvider.addListener(_onStateChange);
  }

  void _onStateChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _authProvider.removeListener(_onStateChange);
    _employeeProvider.removeListener(_onStateChange);
    _authProvider.dispose();
    _employeeProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 800),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: _authProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: (settings) => AppRoutes.onGenerateRoute(
          settings,
          authProvider: _authProvider,
          employeeProvider: _employeeProvider,
        ),
      ),
    );
  }
}
