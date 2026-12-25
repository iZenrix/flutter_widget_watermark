import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

import '../core/image_output_format.dart';

Future<ui.Image> decodeUiImage(Uint8List bytes) async {
  final ui.Codec codec = await ui.instantiateImageCodec(bytes);
  try {
    final ui.FrameInfo frameInfo = await codec.getNextFrame();
    return frameInfo.image;
  } finally {
    codec.dispose();
  }
}

/// Encodes [image] without disposing it; the caller keeps ownership.
Future<Uint8List> encodeUiImage(
  ui.Image image, {
  required ImageOutputFormat format,
  int jpegQuality = 95,
}) async {
  switch (format) {
    case ImageOutputFormat.png:
      final ByteData? pngData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (pngData == null) {
        throw StateError('Failed to encode image to PNG bytes.');
      }
      return pngData.buffer.asUint8List(pngData.offsetInBytes, pngData.lengthInBytes);
    case ImageOutputFormat.jpeg:
      RangeError.checkValueInInterval(jpegQuality, 1, 100, 'jpegQuality');
      final ByteData? rgbaData = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      if (rgbaData == null) {
        throw StateError('Failed to read image pixels for JPEG encoding.');
      }
      return _encodeJpegInIsolate(
        rgbaData.buffer.asUint8List(rgbaData.offsetInBytes, rgbaData.lengthInBytes),
        image.width,
        image.height,
        jpegQuality,
      );
  }
}

// Kept separate from encodeUiImage so the isolate closure captures only
// sendable values and never the ui.Image.
Future<Uint8List> _encodeJpegInIsolate(Uint8List rgba, int width, int height, int quality) {
  return Isolate.run(() {
    final img.Image image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: rgba.buffer,
      bytesOffset: rgba.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    return img.encodeJpg(image, quality: quality);
  });
}
