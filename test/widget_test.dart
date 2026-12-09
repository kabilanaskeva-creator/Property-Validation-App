import 'package:flutter_test/flutter_test.dart';
import 'package:employee/app/app.dart';

void main() {
  testWidgets('App smoke test loads ValuPro Field', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const EmployeeApp());
    await tester.pump();

    // Verify that splash screen displays ValuPro Field
    expect(find.text('ValuPro Field'), findsWidgets);
  });
}
