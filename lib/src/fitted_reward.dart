import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Enlarges [child] to fill the space, or a whole number of times when
/// [pixelArtSize] is given. Private.
class FittedReward extends StatelessWidget {
  /// Creates a fitted drawing.
  const FittedReward({
    super.key,
    required this.child,
    this.pixelArtSize,
    this.alignment = Alignment.center,
  });

  /// The drawing.
  final Widget child;

  /// Its true size, for pixel art.
  final Size? pixelArtSize;

  /// Where it stands in the space.
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final art = pixelArtSize;
    if (art == null) return FittedBox(alignment: alignment, child: child);
    return LayoutBuilder(
      builder: (context, box) {
        final fit = math.min(
          box.maxWidth / art.width,
          box.maxHeight / art.height,
        );
        return Align(
          alignment: alignment,
          child: SizedBox.fromSize(
            // Larger than the space itself: shrink it rather than cut it.
            size: art * (fit < 1 ? fit : fit.floorToDouble()),
            child: FittedBox(fit: BoxFit.fill, child: child),
          ),
        );
      },
    );
  }
}
