import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Runs [draw], then shows the result as big square pixels.
///
/// Each one is [pixelSize] wide. Nothing outside [area] is kept. With a null
/// [pixelSize], [draw] paints straight on [canvas].
///
/// For crisp edges, [draw] should turn `Paint.isAntiAlias` off.
void paintPixelated(
  Canvas canvas,
  Rect area,
  double? pixelSize,
  void Function(Canvas canvas) draw,
) {
  if (pixelSize == null || area.isEmpty) return draw(canvas);
  assert(pixelSize > 0, 'pixelSize must be positive');
  final width = (area.width / pixelSize).ceil();
  final height = (area.height / pixelSize).ceil();
  final recorder = ui.PictureRecorder();
  draw(
    Canvas(recorder)
      ..scale(1 / pixelSize)
      ..translate(-area.left, -area.top),
  );
  final picture = recorder.endRecording();
  final image = picture.toImageSync(width, height);
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Rect.fromLTWH(
      area.left,
      area.top,
      width * pixelSize,
      height * pixelSize,
    ),
    Paint()..filterQuality = FilterQuality.none,
  );
  image.dispose();
  picture.dispose();
}
