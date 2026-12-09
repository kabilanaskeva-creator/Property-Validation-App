import 'package:employee/models/employee_model.dart';
import 'package:employee/screens/employees/employee_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('inspection inputs start blank with table dropdowns', (
    tester,
  ) async {
    const task = EmployeeModel(
      id: 'test',
      fileNo: 'VAL/TEST/001',
      propertyName: 'Test Property',
      customerName: 'Test Customer',
      bankName: 'Test Bank',
      location: 'Test Location',
      date: '21 Nov 2026',
      status: 'In Progress',
      currentStage: 3,
    );

    await tester.pumpWidget(
      const MaterialApp(home: EmployeeDetailScreen(task: task)),
    );
    await tester.pump();

    final inputs = tester.widgetList<TextField>(find.byType(TextField));
    expect(
      inputs.every((input) => input.controller?.text.isEmpty ?? true),
      isTrue,
    );

    final dropdowns = tester.widgetList<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>),
    );
    expect(dropdowns, hasLength(15));
    expect(
      dropdowns.every((dropdown) => dropdown.initialValue == null),
      isTrue,
    );
    expect(find.byTooltip('Remove floor'), findsNWidgets(10));
    expect(find.text('Others'), findsWidgets);

    final roadAccessDropdown = find
        .byType(DropdownButtonFormField<String>)
        .first;
    await tester.ensureVisible(roadAccessDropdown);
    await tester.tap(roadAccessDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concrete').last);
    await tester.pumpAndSettle();
    expect(
      tester.state<FormFieldState<String>>(roadAccessDropdown).value,
      'Concrete',
    );

    final firstRemoveButton = find.byTooltip('Remove floor').first;
    await tester.ensureVisible(firstRemoveButton);
    await tester.tap(firstRemoveButton);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove floor'), findsNWidgets(9));
  });
}
