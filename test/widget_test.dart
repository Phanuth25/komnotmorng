import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:komnotmorng2/main.dart';

void main() {
  testWidgets('App starts on the splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(themeMode: ThemeMode.system));

    // The splash screen shows its label
    expect(find.text('Komnot Morng'), findsOneWidget);

    // Let the 2 second splash timer finish, so no timer is left pending
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
  });
}