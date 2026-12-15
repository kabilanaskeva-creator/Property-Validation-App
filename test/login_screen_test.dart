import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:employee/app/routes/app_routes.dart';
import 'package:employee/screens/auth/login_screen.dart';

void main() {
  testWidgets('LoginScreen matches reference UI elements and interactions', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.devicePixelRatio = 1.0;
    });

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) => MaterialApp(
          home: const LoginScreen(),
          routes: {
            AppRoutes.forgotPassword: (_) => const Scaffold(body: Text('Forgot')),
            AppRoutes.dashboard: (_) => const Scaffold(body: Text('Dashboard')),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Brand header and card text
    expect(find.text('YA Valuation & Reports'), findsOneWidget);
    expect(find.text('Sign in to access your field tasks'), findsOneWidget);
    expect(
      find.text('Enter your credentials to access your account.'),
      findsOneWidget,
    );
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Sign In'), findsNWidgets(2));
    expect(find.text('Need help? Contact support'), findsOneWidget);

    // Toggle password visibility
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    // Open support dialog
    await tester.tap(find.text('Need help? Contact support'));
    await tester.pumpAndSettle();
    expect(find.text('Contact Support'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Sign in navigates to dashboard
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsOneWidget);
  });
}
