// ShambaAR Widget Tests
// This is a placeholder for UI widget tests

import 'package:flutter_test/flutter_test.dart';

import 'package:shamba_ar/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ShambaARApp());

    // Verify that the app launches with the home screen
    expect(find.text('ShambaAR'), findsOneWidget);
  });
}
