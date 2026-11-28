import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_dream/ui/app.dart';

/// Renders every tab at a real phone size (393 x 852 dp) and writes a 3x PNG
/// into `screenshots/`. Run with `flutter test test/screenshots_test.dart`.
///
/// Two fonts must be injected manually because the headless test renderer
/// ships a placeholder font only: Material Icons (otherwise every icon is a
/// tofu box) and a CJK face (otherwise every Chinese glyph is a box).
const String _materialIcons =
    '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
const String _robotoRegular =
    '/opt/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf';
const String _robotoMedium =
    '/opt/flutter/bin/cache/artifacts/material_fonts/Roboto-Medium.ttf';

/// Noto Sans CJK SC, extracted from the system .ttc collection by
/// `tool/prepare_screenshot_fonts.sh`. Flutter's `loadFontFromList` cannot read
/// font collections, hence the extracted single-face file.
const String _cjkFont = '/tmp/rd-fonts/NotoSansCJKsc-Regular.otf';

Future<void> _load(String path, String family) async {
  final File file = File(path);
  if (!file.existsSync()) {
    return;
  }
  await ui.loadFontFromList(file.readAsBytesSync(), fontFamily: family);
}

Future<void> _capture(WidgetTester tester, String name) async {
  final RenderView view = tester.binding.renderView;
  final OffsetLayer layer = view.debugLayer! as OffsetLayer;
  // Rasterisation has to run outside the fake-async zone, otherwise the
  // `toImage` future never completes and the test hangs.
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(view.paintBounds);
    final ByteData? data =
        await image.toByteData(format: ui.ImageByteFormat.png);
    final Directory dir = Directory('screenshots');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    File('screenshots/$name').writeAsBytesSync(
      data!.buffer.asUint8List(),
      flush: true,
    );
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    await _load(_materialIcons, 'MaterialIcons');
    await _load(_robotoRegular, 'Roboto');
    await _load(_robotoMedium, 'Roboto');
    await _load(_cjkFont, 'Roboto');
    await _load(_cjkFont, 'NotoSansCJK');
  });

  const List<String> names = <String>[
    '01_home.png',
    '02_create.png',
    '03_history.png',
    '04_models.png',
    '05_settings.png',
  ];

  for (int index = 0; index < names.length; index++) {
    testWidgets('screenshot ${names[index]}', (WidgetTester tester) async {
      // The test binding paints every shadow as a solid black rect; turn that
      // off so screenshots show real elevation instead of black outlines.
      debugDisableShadows = false;

      tester.binding.window.physicalSizeTestValue = const Size(1179, 2556);
      tester.binding.window.devicePixelRatioTestValue = 3.0;
      addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
      addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

      await tester.pumpWidget(
        RandomDreamApp(initialIndex: index, fontFamily: 'NotoSansCJK'),
      );
      // Let `AppController.initialize()` finish (platform channels resolve on
      // the real event loop, not the fake one).
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
      });
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 500));

      await _capture(tester, names[index]);
      debugDisableShadows = true;
    });
  }

  testWidgets('screenshot 06_home_dark.png', (WidgetTester tester) async {
    debugDisableShadows = false;
    tester.binding.window.physicalSizeTestValue = const Size(1179, 2556);
    tester.binding.window.devicePixelRatioTestValue = 3.0;
    tester.binding.window.platformBrightnessTestValue = ui.Brightness.dark;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);
    addTearDown(tester.binding.window.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(
      RandomDreamApp(initialIndex: 0, fontFamily: 'NotoSansCJK'),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    await _capture(tester, '06_home_dark.png');
    debugDisableShadows = true;
  });
}
