import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shopwave/main.dart';

void main() {
  testWidgets('App starts without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: ShopWaveApp()),
    );

    // App builds successfully if we reach this point without throwing.
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}