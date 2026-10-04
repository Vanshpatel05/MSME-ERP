import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/main.dart';

void main() {
  testWidgets('DCD splash screen loads', (WidgetTester tester) async {
    await tester.pumpWidget(const DipikaCementApp());

    expect(find.text('DIPIKA CEMENT DEPO'), findsOneWidget);
  });
}