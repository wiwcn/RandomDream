import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show Color, Offset, Rect;

import '../../data/models/generation_request.dart';
import '../../data/models/wallpaper_context.dart';

/// A deterministic, fully local procedural renderer.
///
/// It is NOT a diffusion model. It exists so the product is usable the moment
/// it is installed: with no model package imported, RandomDream still produces
/// a unique, context-aware wallpaper on every unlock. Once the user imports an
/// MNN/QNN model, [MnnInferenceEngine] takes over.
class DemoRenderer {
  static const String scheme = 'randomdream-demo';

  Future<String> render(GenerationRequest request, String directory) async {
    final int width = request.width;
    final int height = request.height;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final random = Random(request.seed);
    final palette = _paletteFor(request.context);

    _drawSky(canvas, width, height, palette, random);
    _drawCelestialBody(canvas, width, height, palette, request.context, random);
    _drawHills(canvas, width, height, palette, random);
    _drawWeather(canvas, width, height, palette, request.context, random);
    _drawGrain(canvas, width, height, random);

    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.png) as ByteData;
    final bytes = byteData.buffer.asUint8List();

    final dir = Directory(directory);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    final file = File('$directory/rd_${request.seed}_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  static _Palette _paletteFor(WallpaperContext context) {
    final season = context.season;
    final night = context.isNight ?? false;
    if (night) {
      return const _Palette(
        top: Color(0xFF0B1026),
        bottom: Color(0xFF2B3A67),
        hillFar: Color(0xFF25335C),
        hillNear: Color(0xFF111A35),
        accent: Color(0xFFE8E4C9),
      );
    }
    switch (season) {
      case 'spring':
        return const _Palette(
          top: Color(0xFFF7D9E3),
          bottom: Color(0xFFBFE3D0),
          hillFar: Color(0xFF8FC2A6),
          hillNear: Color(0xFF437C63),
          accent: Color(0xFFFFF4D6),
        );
      case 'summer':
        return const _Palette(
          top: Color(0xFF7EC8E3),
          bottom: Color(0xFFFCEABB),
          hillFar: Color(0xFF67A98B),
          hillNear: Color(0xFF2E6B54),
          accent: Color(0xFFFFE08A),
        );
      case 'autumn':
        return const _Palette(
          top: Color(0xFFF6C28B),
          bottom: Color(0xFFF3E2C7),
          hillFar: Color(0xFFC8815A),
          hillNear: Color(0xFF7A4636),
          accent: Color(0xFFFFF1C4),
        );
      case 'winter':
        return const _Palette(
          top: Color(0xFFC9D8E8),
          bottom: Color(0xFFF2F6FA),
          hillFar: Color(0xFFAFC2D4),
          hillNear: Color(0xFF6E8399),
          accent: Color(0xFFFFFFFF),
        );
      default:
        return const _Palette(
          top: Color(0xFF9BB8E8),
          bottom: Color(0xFFF3E6D0),
          hillFar: Color(0xFF7C9C8B),
          hillNear: Color(0xFF3F5E52),
          accent: Color(0xFFFFE9B0),
        );
    }
  }

  static void _drawSky(ui.Canvas canvas, int width, int height,
      _Palette palette, Random random) {
    final shader = ui.Gradient.linear(
      const Offset(0, 0),
      Offset(0, height.toDouble()),
      <Color>[palette.top, palette.bottom],
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..shader = shader,
    );
  }

  static void _drawCelestialBody(ui.Canvas canvas, int width, int height,
      _Palette palette, WallpaperContext context, Random random) {
    final night = context.isNight ?? false;
    final minSide = min(width, height);
    final cx = width * (0.2 + random.nextDouble() * 0.6);
    final cy = height * (0.16 + random.nextDouble() * 0.2);
    final r = minSide * (night ? 0.06 : 0.1);
    final paint = ui.Paint()..color = palette.accent.withOpacity(0.95);
    canvas.drawCircle(Offset(cx, cy), r, paint);

    final glow = ui.Paint()
      ..color = palette.accent.withOpacity(night ? 0.08 : 0.18)
      ..shader = ui.Gradient.radial(
        Offset(cx, cy),
        r * 4,
        <Color>[
          palette.accent.withOpacity(night ? 0.25 : 0.4),
          palette.accent.withOpacity(0),
        ],
      );
    canvas.drawCircle(Offset(cx, cy), r * 4, glow);

    if (night) {
      final starPaint = ui.Paint()..color = const Color(0xFFFFFFFF);
      for (var i = 0; i < 90; i++) {
        final x = random.nextDouble() * width;
        final y = random.nextDouble() * height * 0.6;
        final sr = 0.4 + random.nextDouble() * 1.6;
        starPaint.color = Color.fromARGB(
          (120 + random.nextInt(135)).clamp(0, 255),
          255,
          255,
          255,
        );
        canvas.drawCircle(Offset(x, y), sr, starPaint);
      }
    }
  }

  static void _drawHills(ui.Canvas canvas, int width, int height,
      _Palette palette, Random random) {
    for (var layer = 0; layer < 3; layer++) {
      final baseY = height * (0.58 + layer * 0.13);
      final amplitude = height * (0.12 - layer * 0.02);
      final path = ui.Path()..moveTo(0, baseY);
      final phase = random.nextDouble() * 6.28;
      for (var x = 0; x <= width; x += 12) {
        final y = baseY +
            sin(x / width * 6.28 + phase) * amplitude +
            sin(x / width * 13.0 + phase * 2) * amplitude * 0.35;
        path.lineTo(x.toDouble(), y);
      }
      path
        ..lineTo(width.toDouble(), height.toDouble())
        ..lineTo(0, height.toDouble())
        ..close();
      final color = layer == 0
          ? palette.hillFar
          : (layer == 1 ? palette.hillNear : palette.hillNear.withOpacity(0.95));
      canvas.drawPath(path, ui.Paint()..color = color);
    }
  }

  static void _drawWeather(ui.Canvas canvas, int width, int height,
      _Palette palette, WallpaperContext context, Random random) {
    final condition = context.weatherCondition?.toLowerCase() ?? '';
    final isSnow = condition.contains('snow');
    final isRain = condition.contains('rain') || condition.contains('drizzle');
    if (!isSnow && !isRain) return;

    final paint = ui.Paint()
      ..color = isSnow ? const Color(0xFFFFFFFF) : const Color(0xAACCDEFF);
    for (var i = 0; i < 70; i++) {
      final x = random.nextDouble() * width;
      final y = random.nextDouble() * height;
      if (isSnow) {
        canvas.drawCircle(Offset(x, y), 0.8 + random.nextDouble() * 2.2, paint);
      } else {
        canvas.drawLine(
          Offset(x, y),
          Offset(x - 2, y + 10 + random.nextDouble() * 10),
          paint..strokeWidth = 1.1,
        );
      }
    }
  }

  static void _drawGrain(ui.Canvas canvas, int width, int height, Random random) {
    final paint = ui.Paint()
      ..color = const Color(0x0A000000)
      ..style = ui.PaintingStyle.fill;
    for (var i = 0; i < 400; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          random.nextDouble() * width,
          random.nextDouble() * height,
          1.2,
          1.2,
        ),
        paint,
      );
    }
  }
}

class _Palette {
  const _Palette({
    required this.top,
    required this.bottom,
    required this.hillFar,
    required this.hillNear,
    required this.accent,
  });

  final Color top;
  final Color bottom;
  final Color hillFar;
  final Color hillNear;
  final Color accent;
}
