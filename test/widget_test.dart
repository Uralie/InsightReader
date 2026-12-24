import 'package:ethan_book_project/splashscreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Splash shows the logo then opens the reader', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: SplashScreen(),
      routes: {'/home': (_) => const Scaffold(body: Text('Reader'))},
    ));
    expect(find.text('Book Smart'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Reader'), findsOneWidget);
  });
}
