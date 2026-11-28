import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:random_dream/ui/app.dart';

void main() {
  testWidgets('RandomDream renders the home screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const RandomDreamApp());
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));

    // Material 3 bottom navigation with all five destinations.
    expect(find.text('梦境'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in <String>['梦境', '创作', '画廊', '模型', '设置']) {
      expect(find.text(label), findsWidgets);
    }
    // Hero headline on the home screen.
    expect(find.textContaining('每次点亮'), findsOneWidget);
    // Main generate action.
    expect(find.text('生成并设为壁纸'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
