// FILE: test/widget_test.dart
// PURPOSE: Basic smoke test for ACCESS-ABILITY app root rendering.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:access_ability/app.dart';

void main() {
  testWidgets('App renders landing content', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: App()));
    await tester.pump();

    expect(find.text('ACCESS-ABILITY'), findsOneWidget);
  });
}
