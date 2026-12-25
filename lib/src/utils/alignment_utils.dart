import 'dart:math' as math;

import 'package:flutter/widgets.dart';

Offset resolveAlignedOffset({
  required Size canvasSize,
  required Size childSize,
  required Alignment alignment,
  EdgeInsets padding = EdgeInsets.zero,
}) {
  final double x = switch (alignment.x) {
    <= -0.99 => padding.left,
    >= 0.99 => canvasSize.width - childSize.width - padding.right,
    _ => (canvasSize.width - childSize.width) / 2 + (alignment.x * (canvasSize.width - childSize.width) / 2),
  };

  final double y = switch (alignment.y) {
    <= -0.99 => padding.top,
    >= 0.99 => canvasSize.height - childSize.height - padding.bottom,
    _ => (canvasSize.height - childSize.height) / 2 + (alignment.y * (canvasSize.height - childSize.height) / 2),
  };

  // A child larger than the canvas would make the upper bound negative, which
  // clamp rejects; pin it to the top-left edge instead.
  final double maxX = math.max(0.0, canvasSize.width - childSize.width);
  final double maxY = math.max(0.0, canvasSize.height - childSize.height);
  return Offset(x.clamp(0, maxX), y.clamp(0, maxY));
}
