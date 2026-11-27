import 'package:flutter_test/flutter_test.dart';

import 'package:random_dream/ui/app.dart';

void main() {
  testWidgets('RandomDream renders the home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const RandomDreamApp());
    await tester.pumpAndSettle();

    expect(find.text('RandomDream'), findsWidgets);
    expect(find.text('每次点亮屏幕，都是一张新的画'), findsOneWidget);
    expect(find.text('生成并应用'), findsOneWidget);
  });
}
