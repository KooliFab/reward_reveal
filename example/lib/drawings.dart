import 'package:flutter/material.dart';

/// Draws in a 100 × 100 square.
class Drawing extends StatelessWidget {
  const Drawing(this.paint, {super.key});

  final void Function(Canvas canvas) paint;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size.square(100), painter: _Painter(paint));
}

class _Painter extends CustomPainter {
  const _Painter(this.draw);

  final void Function(Canvas canvas) draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas);

  @override
  bool shouldRepaint(_Painter old) => old.draw != draw;
}

void _shape(Canvas canvas, Path path, Color color) => canvas
  ..drawPath(path, Paint()..color = color)
  ..drawPath(
    path,
    Paint()
      ..color = const Color(0xFF5B3A29)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.5,
  );

void paintLamp(Canvas canvas) {
  _shape(
    canvas,
    Path()..addRect(const Rect.fromLTRB(47, 50, 53, 84)),
    const Color(0xFFB9773F),
  );
  _shape(
    canvas,
    Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(30, 82, 70, 92),
          const Radius.circular(5),
        ),
      ),
    const Color(0xFFD9A066),
  );
  _shape(
    canvas,
    Path()
      ..addPolygon(const [
        Offset(34, 12),
        Offset(66, 12),
        Offset(82, 54),
        Offset(18, 54),
      ], true),
    const Color(0xFFFFD98A),
  );
}

void paintPlant(Canvas canvas) {
  for (final (x, y) in const [
    (18.0, 34.0),
    (82.0, 34.0),
    (34.0, 12.0),
    (66.0, 12.0),
  ]) {
    _shape(
      canvas,
      Path()
        ..moveTo(50, 64)
        ..quadraticBezierTo(x < 50 ? x - 8 : x + 8, y + 24, x, y)
        ..quadraticBezierTo(50, y + 14, 50, 64)
        ..close(),
      const Color(0xFF6FB98F),
    );
  }
  _shape(
    canvas,
    Path()
      ..addPolygon(const [
        Offset(28, 62),
        Offset(72, 62),
        Offset(64, 92),
        Offset(36, 92),
      ], true),
    const Color(0xFFE58B6B),
  );
}

/// The same reveal with pixel art.
class PixelKey extends StatelessWidget {
  const PixelKey({super.key});

  static const _rows = [
    '..####......',
    '.#yyyy#.....',
    '#yy##yy#####',
    '#yy##yyyyyy#',
    '#yy##yy#y#y#',
    '.#yyyy#.#.#.',
    '..####......',
  ];

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(96, 56), painter: _Painter(_paint));

  static void _paint(Canvas canvas) {
    for (final (y, row) in _rows.indexed) {
      for (var x = 0; x < row.length; x++) {
        if (row[x] == '.') continue;
        canvas.drawRect(
          Rect.fromLTWH(x * 8, y * 8, 8, 8),
          Paint()
            ..isAntiAlias = false
            ..color = row[x] == '#'
                ? const Color(0xFF4A3524)
                : const Color(0xFFF2C14E),
        );
      }
    }
  }
}
