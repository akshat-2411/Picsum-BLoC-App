import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picsum_bloc_app/main.dart';

void main() {
  testWidgets('Login screen loads correctly', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(App());

    // Check that the AppBar says "Login".
    expect(find.text('Login'), findsOneWidget);

    // Check that Email and Password fields exist.
    expect(find.byType(TextField), findsNWidgets(2));

    // Check that the Submit button exists.
    expect(find.text('Submit'), findsOneWidget);
  });
}
