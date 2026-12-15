import 'package:employee/providers/employee_provider.dart';
import 'package:employee/screens/employees/employee_detail_screen.dart';
import 'package:employee/widgets/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpRoute(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets(
    'saving a draft keeps changes, shows a tag, and submission confirms completion',
    (tester) async {
      final provider = EmployeeProvider();
      final initialTask = provider.allTasks.first;
      provider.setTaskFilter('In Progress');
      provider.advanceTaskStage(initialTask.id);
      provider.advanceTaskStage(initialTask.id);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) => MaterialApp(
            home: AnimatedBuilder(
              animation: provider,
              builder: (context, _) {
                final task = provider.allTasks.firstWhere(
                  (item) => item.id == initialTask.id,
                );
                return Scaffold(
                  body: Column(
                    children: [
                      const Text('Previous page'),
                      TaskCard(task: task),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => EmployeeDetailScreen(
                                task: task,
                                provider: provider,
                              ),
                            ),
                          );
                        },
                        child: const Text('Open report'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      final remarksField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText ==
                'Any general remarks observed during the site inspection',
      );
      await tester.tap(find.text('Open report'));
      await pumpRoute(tester);
      expect(find.byType(EmployeeDetailScreen), findsOneWidget);
      expect(find.text('Remarks, if any'), findsOneWidget);
      await tester.ensureVisible(remarksField);
      await tester.enterText(remarksField, 'Check the south boundary');
      await tester.ensureVisible(find.text('Save Draft'));
      await tester.tap(find.text('Save Draft'));
      await pumpRoute(tester);
      expect(find.byType(EmployeeDetailScreen), findsNothing);

      var savedTask = provider.allTasks.firstWhere(
        (item) => item.id == initialTask.id,
      );
      expect(find.text('Previous page'), findsOneWidget);
      expect(savedTask.status, 'In Progress');
      expect(savedTask.isDraft, isTrue);
      expect(find.text('Draft'), findsNothing);

      await tester.ensureVisible(find.text('Open report'));
      await tester.tap(find.text('Open report'));
      await pumpRoute(tester);
      expect(find.text('Draft'), findsOneWidget);
      await tester.ensureVisible(remarksField);
      expect(
        tester.widget<TextField>(remarksField).controller!.text,
        'Check the south boundary',
      );

      await tester.ensureVisible(find.text('Submit Inspection Report'));
      await tester.tap(find.text('Submit Inspection Report'));
      await pumpRoute(tester);
      expect(find.text('Submit inspection report?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await pumpRoute(tester);
      expect(find.text('Submit inspection report?'), findsNothing);
      expect(find.text('Submit Inspection Report'), findsOneWidget);

      await tester.tap(find.text('Submit Inspection Report'));
      await pumpRoute(tester);
      await tester.tap(find.text('Confirm submission'));
      await pumpRoute(tester);

      savedTask = provider.allTasks.firstWhere(
        (item) => item.id == initialTask.id,
      );
      expect(find.text('Previous page'), findsOneWidget);
      expect(savedTask.status, 'Completed');
      expect(savedTask.isDraft, isFalse);
      expect(savedTask.currentStage, 4);
      expect(find.text('Draft'), findsNothing);
      expect(find.textContaining('Submitted ·'), findsOneWidget);
      provider.dispose();
    },
  );
}
