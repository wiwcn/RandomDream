import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:random_dream/ui/app.dart';

void main() {
  testWidgets('RandomDream renders the home screen',
      (WidgetTester tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1179, 2556);
    tester.binding.window.devicePixelRatioTestValue = 3.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    await tester.pumpWidget(const RandomDreamApp());
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));

    // Material 3 bottom navigation with all five destinations.
    for (final String label in <String>['开始', '提示词', '画廊', '模型', '设置']) {
      expect(find.text(label), findsWidgets);
    }
    // The home tab is the setup flow: model, prompt, generate.
    expect(find.text('下载模型'), findsOneWidget);
    expect(find.text('设置提示词'), findsOneWidget);
    expect(find.text('生成壁纸'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
