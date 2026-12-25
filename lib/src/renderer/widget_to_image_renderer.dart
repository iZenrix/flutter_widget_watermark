import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class WidgetToImageRenderer {
  const WidgetToImageRenderer();

  Future<Uint8List> render({
    required BuildContext context,
    required Widget child,
    required Size size,
    double pixelRatio = 3.0,
    Duration delay = const Duration(milliseconds: 24),
    Duration frameTimeout = const Duration(seconds: 10),
  }) async {
    if (!size.isFinite || size.width <= 0 || size.height <= 0) {
      throw ArgumentError.value(size, 'size', 'Must be finite and greater than zero');
    }
    if (!pixelRatio.isFinite || pixelRatio <= 0) {
      throw ArgumentError.value(pixelRatio, 'pixelRatio', 'Must be finite and greater than zero');
    }
    if (!context.mounted) {
      throw FlutterError('BuildContext is no longer mounted.');
    }

    // The overlay entry can rebuild after the caller's element is gone, so
    // inherited values are read once here instead of inside the entry builder.
    // getInheritedWidgetOfExactType avoids making the caller depend on them.
    final TextDirection textDirection =
        context.getInheritedWidgetOfExactType<Directionality>()?.textDirection ?? TextDirection.ltr;
    final MediaQueryData mediaQuery = context.getInheritedWidgetOfExactType<MediaQuery>()?.data ??
        _mediaQueryFromView(View.maybeOf(context));
    final OverlayState? overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      throw FlutterError('No Overlay found. Wrap your app with MaterialApp/CupertinoApp/Navigator.');
    }

    final GlobalKey repaintKey = GlobalKey();
    final OverlayEntry entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -10000,
        top: -10000,
        child: IgnorePointer(
          child: Material(
            type: MaterialType.transparency,
            child: RepaintBoundary(
              key: repaintKey,
              child: Directionality(
                textDirection: textDirection,
                child: MediaQuery(
                  data: mediaQuery,
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);

    try {
      await Future<void>.delayed(delay);
      await _waitForFrames(frameTimeout);

      final RenderRepaintBoundary? boundary =
          repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Failed to find watermark repaint boundary.');
      }

      final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
      try {
        final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData == null) {
          throw StateError('Failed to convert widget watermark image to bytes.');
        }
        return byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes);
      } finally {
        image.dispose();
      }
    } finally {
      entry.remove();
      entry.dispose();
    }
  }

  static MediaQueryData _mediaQueryFromView(ui.FlutterView? view) {
    return view == null ? const MediaQueryData() : MediaQueryData.fromView(view);
  }

  // Frames are not produced while the app is in the background, so without a
  // timeout this wait would never complete.
  static Future<void> _waitForFrames(Duration timeout) {
    Future<void> wait() async {
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
    }

    return wait().timeout(
      timeout,
      onTimeout: () => throw TimeoutException(
        'Timed out waiting for a frame to render the watermark. '
        'Frames are paused while the app is in the background.',
        timeout,
      ),
    );
  }
}
