import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/main.dart';

void main() {
  testWidgets('Dipika Cement Depo app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const DipikaCementApp());

    expect(find.text('Dipika Cement Depo'), findsOneWidget);
  });
}