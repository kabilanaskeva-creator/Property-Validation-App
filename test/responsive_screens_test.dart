import 'package:employee/app/routes/app_routes.dart';
import 'package:employee/app/theme/app_theme.dart';
import 'package:employee/providers/auth_provider.dart';
import 'package:employee/providers/employee_provider.dart';
import 'package:employee/screens/alerts/alerts_screen.dart';
import 'package:employee/screens/auth/forgot_password_screen.dart';
import 'package:employee/screens/auth/login_screen.dart';
import 'package:employee/screens/dashboard/dashboard_screen.dart';
import 'package:employee/screens/employees/add_employee_screen.dart';
import 'package:employee/screens/employees/employee_detail_screen.dart';
import 'package:employee/screens/expenses/expense_screen.dart';
import 'package:employee/screens/history/history_screen.dart';
import 'package:employee/screens/profile/profile_screen.dart';
import 'package:employee/screens/splash/splash_screen.dart';
import 'package:employee/screens/tasks/tasks_screen.dart';
import 'package:employee/widgets/wave_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const testSizes = <Size>[
    Size(320, 568),
    Size(360, 800),
    Size(375, 812),
    Size(390, 844),
    Size(412, 915),
    Size(480, 960),
  ];

  Future<void> pumpResponsiveWidget(
    WidgetTester tester, {
    required Size size,
    required Widget child,
    EdgeInsets viewPadding = EdgeInsets.zero,
    EdgeInsets viewInsets = EdgeInsets.zero,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = FakeViewPadding(
      top: viewPadding.top,
      bottom: viewPadding.bottom,
      left: viewPadding.left,
      right: viewPadding.right,
    );
    tester.view.viewInsets = FakeViewPadding(
      top: viewInsets.top,
      bottom: viewInsets.bottom,
      left: viewInsets.left,
      right: viewInsets.right,
    );
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
      tester.view.resetViewInsets();
    });

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, _) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            routes: {
              AppRoutes.dashboard: (_) => const SizedBox.shrink(),
              AppRoutes.login: (_) => const SizedBox.shrink(),
              AppRoutes.forgotPassword: (_) => const SizedBox.shrink(),
            },
            home: child,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
  }

  for (final size in testSizes) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('All core screens render without overflow at $label', (
      tester,
    ) async {
      final authProvider = AuthProvider();
      final employeeProvider = EmployeeProvider();
      addTearDown(() {
        authProvider.dispose();
        employeeProvider.dispose();
      });

      // 1. SplashScreen (with notch padding simulation)
      await pumpResponsiveWidget(
        tester,
        size: size,
        viewPadding: const EdgeInsets.only(top: 32, bottom: 16),
        child: const SplashScreen(),
      );
      expect(tester.takeException(), isNull);
      // Advance splash timer so no pending timer remains
      await tester.pump(const Duration(seconds: 3));

      // 2. LoginScreen (normal + simulated keyboard inset)
      await pumpResponsiveWidget(
        tester,
        size: size,
        viewPadding: const EdgeInsets.only(top: 32, bottom: 16),
        viewInsets: const EdgeInsets.only(bottom: 240),
        child: LoginScreen(authProvider: authProvider),
      );
      expect(tester.takeException(), isNull);

      // 3. ForgotPasswordScreen
      await pumpResponsiveWidget(
        tester,
        size: size,
        viewInsets: const EdgeInsets.only(bottom: 220),
        child: const ForgotPasswordScreen(),
      );
      expect(tester.takeException(), isNull);

      // 4. DashboardScreen (HomeView + Drawer)
      await pumpResponsiveWidget(
        tester,
        size: size,
        viewPadding: const EdgeInsets.only(top: 32, bottom: 16),
        child: DashboardScreen(
          authProvider: authProvider,
          employeeProvider: employeeProvider,
        ),
      );
      // Advance initial 4s demo push timer + 6s auto-dismiss so banner renders and cleans up
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 7));
      expect(tester.takeException(), isNull);

      // Open drawer
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);

      // Verify drawer engineer name sits cleanly below the WaveHeader (no overlap)
      final drawerFinder = find.byType(Drawer);
      final drawerWaveFinder = find.descendant(
        of: drawerFinder,
        matching: find.byType(WaveHeader),
      );
      final drawerNameFinder = find.descendant(
        of: drawerFinder,
        matching: find.text('Ravi Shankar'),
      );
      final waveBottom = tester.getBottomLeft(drawerWaveFinder).dy;
      final nameTop = tester.getTopLeft(drawerNameFinder).dy;
      expect(nameTop, greaterThanOrEqualTo(waveBottom));

      // Close drawer
      await tester.tap(find.byTooltip('Close Drawer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);

      // 5. TasksScreen
      await pumpResponsiveWidget(
        tester,
        size: size,
        child: Scaffold(body: TasksScreen(provider: employeeProvider)),
      );
      expect(tester.takeException(), isNull);

      // 6. ExpenseScreen + Expense Request modal + Bill Proof dialog
      await pumpResponsiveWidget(
        tester,
        size: size,
        child: Scaffold(body: ExpenseScreen(provider: employeeProvider)),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Expense Request'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Cancel'));
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // 7. HistoryScreen
      await pumpResponsiveWidget(
        tester,
        size: size,
        child: Scaffold(body: HistoryScreen(provider: employeeProvider)),
      );
      expect(tester.takeException(), isNull);

      // 8. AlertsScreen
      await pumpResponsiveWidget(
        tester,
        size: size,
        child: Scaffold(body: AlertsScreen(provider: employeeProvider)),
      );
      expect(tester.takeException(), isNull);
      // Verify 'Mark all read' aligns to the right edge of the content area (unless wrapped on narrow widths)
      final markReadRect = tester.getRect(find.widgetWithText(OutlinedButton, 'Mark all read'));
      final unreadRect = tester.getRect(find.text('Unread'));
      if (markReadRect.top < unreadRect.bottom) {
        expect(markReadRect.right, closeTo(size.width - 16.w, 1.5));
      }

      // 9. ProfileScreen
      await pumpResponsiveWidget(
        tester,
        size: size,
        child: Scaffold(body: ProfileScreen(authProvider: authProvider)),
      );
      expect(tester.takeException(), isNull);

      // 10. AddEmployeeScreen
      await pumpResponsiveWidget(
        tester,
        size: size,
        child: const AddEmployeeScreen(),
      );
      expect(tester.takeException(), isNull);

      // 11. EmployeeDetailScreen (Stage 3 inspection form)
      final inProgressTask = employeeProvider.allTasks.firstWhere(
        (t) => t.currentStage >= 3,
        orElse: () => employeeProvider.allTasks.first,
      );
      await pumpResponsiveWidget(
        tester,
        size: size,
        child: EmployeeDetailScreen(
          task: inProgressTask,
          provider: employeeProvider,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Screens adapt cleanly with 1.3x system font scale at 320x568', (
    tester,
  ) async {
    final authProvider = AuthProvider();
    final employeeProvider = EmployeeProvider();
    addTearDown(() {
      authProvider.dispose();
      employeeProvider.dispose();
    });

    await pumpResponsiveWidget(
      tester,
      size: const Size(320, 568),
      textScale: 1.3,
      child: DashboardScreen(
        authProvider: authProvider,
        employeeProvider: employeeProvider,
      ),
    );
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 7));
    expect(tester.takeException(), isNull);

    await pumpResponsiveWidget(
      tester,
      size: const Size(320, 568),
      textScale: 1.3,
      child: LoginScreen(authProvider: authProvider),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Boundary Details & Measurements table keeps single-line headers and unclipped cells',
    (tester) async {
      final employeeProvider = EmployeeProvider();
      addTearDown(employeeProvider.dispose);

      final task = employeeProvider.allTasks.first;
      employeeProvider.advanceTaskStage(task.id);
      employeeProvider.advanceTaskStage(task.id);
      final stage3Task = employeeProvider.allTasks.firstWhere(
        (t) => t.id == task.id,
      );

      await pumpResponsiveWidget(
        tester,
        size: const Size(320, 568),
        child: EmployeeDetailScreen(
          task: stage3Task,
          provider: employeeProvider,
        ),
      );

      final boundaryHeader = find.text('DIRECTION');
      await tester.ensureVisible(boundaryHeader);
      await tester.pump(const Duration(milliseconds: 500));

      expect(boundaryHeader, findsOneWidget);
      expect(find.text('MEASUREMENT (FT OR M)'), findsOneWidget);
      expect(find.text('BOUNDARIES / DETAILS'), findsOneWidget);

      // Verify DIRECTION header stays on a single line and North input isn't squeezed
      final directionSize = tester.getSize(boundaryHeader);
      expect(directionSize.height, lessThan(22.0));
      final northFieldSize = tester.getSize(
        find.ancestor(
          of: find.text('North'),
          matching: find.byType(TextField),
        ),
      );
      expect(northFieldSize.width, greaterThanOrEqualTo(80.0));
      expect(tester.takeException(), isNull);
    },
  );
}
