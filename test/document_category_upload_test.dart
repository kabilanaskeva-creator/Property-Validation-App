import 'package:employee/providers/employee_provider.dart';
import 'package:employee/screens/employees/employee_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpRoute(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets(
    'Property Documents and Supporting Documents upload independently and persist in draft',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;

      const mediaChannel = MethodChannel('com.example.employee/media_picker');
      int pickCallCount = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(mediaChannel, (call) async {
            if (call.method == 'pickFile') {
              pickCallCount += 1;
              if (pickCallCount == 1) {
                return <String, dynamic>{
                  'path': '/tmp/site_sale_deed_upload.pdf',
                  'name': 'site_sale_deed_upload.pdf',
                  'size': 524288,
                };
              }
              return <String, dynamic>{
                'path': '/tmp/owner_id_noc_upload.pdf',
                'name': 'owner_id_noc_upload.pdf',
                'size': 131072,
              };
            }
            return null;
          });

      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(mediaChannel, null);
        tester.view.resetPhysicalSize();
        tester.view.devicePixelRatio = 1.0;
      });

      final provider = EmployeeProvider();
      final task = provider.allTasks.first;
      provider.advanceTaskStage(task.id);
      provider.advanceTaskStage(task.id);
      final currentTask = provider.allTasks.firstWhere((t) => t.id == task.id);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, _) => MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EmployeeDetailScreen(
                            task: currentTask,
                            provider: provider,
                          ),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await pumpRoute(tester);

      // Verify both category cards render without overflow at 320x568
      final propTitle = find.text('Property Documents');
      final suppTitle = find.text('Supporting Documents');
      await tester.ensureVisible(propTitle);
      await pumpRoute(tester);
      expect(propTitle, findsOneWidget);
      expect(suppTitle, findsOneWidget);
      expect(find.text('Property Documents: 0'), findsOneWidget);
      expect(find.text('Supporting Documents: 0'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Upload into Property Documents
      await tester.tap(propTitle);
      await pumpRoute(tester);
      expect(find.text('Upload Property Documents'), findsOneWidget);
      await tester.tap(find.text('Choose PDF, Word or File'));
      await pumpRoute(tester);

      expect(find.text('Property Documents: 1'), findsOneWidget);
      expect(find.text('Supporting Documents: 0'), findsOneWidget);
      expect(find.text('Evidence: 1 / min 1 (any type)'), findsOneWidget);
      expect(
        find.textContaining('site_sale_deed_upload.pdf (512.0 KB) ·'),
        findsOneWidget,
      );

      // Upload into Supporting Documents
      await tester.ensureVisible(suppTitle);
      await pumpRoute(tester);
      await tester.tap(suppTitle);
      await pumpRoute(tester);
      expect(find.text('Upload Supporting Documents'), findsOneWidget);
      await tester.tap(find.text('Choose PDF, Word or File'));
      await pumpRoute(tester);

      expect(find.text('Property Documents: 1'), findsOneWidget);
      expect(find.text('Supporting Documents: 1'), findsOneWidget);
      expect(find.text('Evidence: 2 / min 1 (any type)'), findsOneWidget);
      expect(
        find.textContaining('owner_id_noc_upload.pdf (128.0 KB) ·'),
        findsOneWidget,
      );

      // Verify general Upload evidence modal also lists both categories
      final uploadEvidenceBtn = find.text('Upload evidence');
      await tester.ensureVisible(uploadEvidenceBtn);
      await pumpRoute(tester);
      await tester.tap(uploadEvidenceBtn);
      await pumpRoute(tester);
      expect(find.text('Upload Property Document'), findsOneWidget);
      expect(find.text('Upload Supporting Document'), findsOneWidget);
      Navigator.of(tester.element(find.text('Upload Property Document'))).pop();
      await pumpRoute(tester);

      // Save draft and reopen to verify both categories persist
      final saveDraftBtn = find.text('Save Draft');
      ScaffoldMessenger.of(tester.element(saveDraftBtn)).clearSnackBars();
      await tester.pump();
      await tester.ensureVisible(saveDraftBtn);
      await pumpRoute(tester);
      await tester.tap(saveDraftBtn);
      await pumpRoute(tester);

      final updatedTask = provider.allTasks.firstWhere((t) => t.id == task.id);
      expect(updatedTask.isDraft, isTrue);

      await tester.tap(find.text('Open'));
      await pumpRoute(tester);
      await tester.ensureVisible(find.text('Property Documents'));
      await pumpRoute(tester);
      expect(find.text('Property Documents: 1'), findsOneWidget);
      expect(find.text('Supporting Documents: 1'), findsOneWidget);
      expect(find.text('Evidence: 2 / min 1 (any type)'), findsOneWidget);
      expect(
        find.textContaining('site_sale_deed_upload.pdf (512.0 KB) ·'),
        findsOneWidget,
      );
      expect(
        find.textContaining('owner_id_noc_upload.pdf (128.0 KB) ·'),
        findsOneWidget,
      );

      // Delete the Property Document and verify counter drops back to 0
      final closeIcons = find.byIcon(Icons.close_rounded);
      await tester.ensureVisible(closeIcons.first);
      await tester.tap(closeIcons.first);
      await pumpRoute(tester);

      expect(find.text('Property Documents: 0'), findsOneWidget);
      expect(find.text('Supporting Documents: 1'), findsOneWidget);
      expect(find.text('Evidence: 1 / min 1 (any type)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
