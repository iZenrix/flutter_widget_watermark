import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs [action] with real async (needed by `toImage` and image codecs) while
/// manually producing frames, since the test binding only draws frames on
/// demand. Must be called from inside [WidgetTester.runAsync].
Future<T> pumpFramesUntilDone<T>(WidgetTester tester, Future<T> Function() action) async {
  final Future<T> future = action();
  bool done = false;
  unawaited(future.then<void>((_) {}, onError: (Object _) {}).whenComplete(() => done = true));
  while (!done) {
    tester.binding.handleBeginFrame(null);
    tester.binding.handleDrawFrame();
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  return future;
}

Future<Uint8List> solidPng(int width, int height, Color color) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = color,
  );
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(width, height);
  picture.dispose();
  final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

class DecodedPixels {
  DecodedPixels(this.width, this.height, this._rgba);

  final int width;
  final int height;
  final ByteData _rgba;

  Color pixel(int x, int y) {
    final int i = (y * width + x) * 4;
    return Color.fromARGB(
      _rgba.getUint8(i + 3),
      _rgba.getUint8(i),
      _rgba.getUint8(i + 1),
      _rgba.getUint8(i + 2),
    );
  }
}

Future<DecodedPixels> decodePixels(Uint8List encoded) async {
  final ui.Codec codec = await ui.instantiateImageCodec(encoded);
  final ui.Image image = (await codec.getNextFrame()).image;
  codec.dispose();
  final ByteData? rgba = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  final DecodedPixels pixels = DecodedPixels(image.width, image.height, rgba!);
  image.dispose();
  return pixels;
}

/// Loose comparison that tolerates JPEG and filtering error.
Matcher isCloseToColor(Color expected, {int tolerance = 24}) {
  return predicate<Color>(
    (Color actual) =>
        ((actual.r - expected.r) * 255).abs() <= tolerance &&
        ((actual.g - expected.g) * 255).abs() <= tolerance &&
        ((actual.b - expected.b) * 255).abs() <= tolerance,
    'close to $expected',
  );
}
