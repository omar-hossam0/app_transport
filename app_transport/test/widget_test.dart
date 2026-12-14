// Basic smoke test for App Transport
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_transport/main.dart';
import 'package:app_transport/services/language_service.dart';

void main() {
  testWidgets('Splash screen renders its CTA', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LanguageService(),
        child: const MaterialApp(home: SplashScreen()),
      ),
    );

    expect(find.text('Explore Egyptian Destinations'), findsOneWidget);
  });
}
