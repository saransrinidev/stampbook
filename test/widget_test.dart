import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:stampbook/controllers/stamp_controller.dart';
import 'package:stampbook/screens/home_screen.dart';

void main() {
  testWidgets('shows Capture and My Stamps navigation', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(
        controller: StampController(),
        isDark: true,
        onToggleTheme: () {},
        onLogout: () async {},
      ),
    ));
    expect(find.text('Capture'), findsOneWidget);
    expect(find.text('My Stamps'), findsOneWidget);
  });
}
