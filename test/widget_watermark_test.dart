import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_watermark/flutter_widget_watermark.dart';

import 'test_utils.dart';

const Color blue = Color(0xFF0000FF);
const Color red = Color(0xFFFF0000);
const Color green = Color(0xFF00FF00);

void main() {
  late BuildContext context;

  Future<void> pumpApp(WidgetTester tester) {
    return tester.pumpWidget(MaterialApp(
      home: Builder(builder: (BuildContext c) {
        context = c;
        return const SizedBox();
      }),
    ));
  }

  testWidgets('applyToBytes draws a single watermark at the aligned corner', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.runAsync(() async {
      final Uint8List source = await solidPng(200, 100, blue);
      final Uint8List output = await pumpFramesUntilDone(
        tester,
        () => WidgetWatermark.applyToBytes(
          context: context,
          imageBytes: source,
          watermark: const ColoredBox(color: red),
          watermarkSize: const Size(20, 10),
          pixelRatio: 1,
          config: const WatermarkConfig(mode: WatermarkMode.single, alignment: Alignment.bottomRight),
        ),
      );

      final DecodedPixels pixels = await decodePixels(output);
      expect(pixels.width, 200);
      expect(pixels.height, 100);
      expect(pixels.pixel(190, 95), isCloseToColor(red));
      expect(pixels.pixel(10, 10), isCloseToColor(blue));
    });
  });

  testWidgets('applyToBytes encodes JPEG output', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.runAsync(() async {
      final Uint8List source = await solidPng(200, 100, blue);
      final Uint8List output = await pumpFramesUntilDone(
        tester,
        () => WidgetWatermark.applyToBytes(
          context: context,
          imageBytes: source,
          watermark: const ColoredBox(color: red),
          watermarkSize: const Size(40, 20),
          pixelRatio: 1,
          format: ImageOutputFormat.jpeg,
          jpegQuality: 90,
          config: const WatermarkConfig(mode: WatermarkMode.single, alignment: Alignment.topLeft),
        ),
      );

      expect(output.sublist(0, 2), <int>[0xFF, 0xD8]);
      final DecodedPixels pixels = await decodePixels(output);
      expect(pixels.width, 200);
      expect(pixels.height, 100);
      expect(pixels.pixel(20, 10), isCloseToColor(red, tolerance: 40));
      expect(pixels.pixel(150, 70), isCloseToColor(blue, tolerance: 40));
    });
  });

  testWidgets('rejects out-of-range jpegQuality before rendering', (WidgetTester tester) async {
    await pumpApp(tester);

    await expectLater(
      WidgetWatermark.applyToBytes(
        context: context,
        imageBytes: Uint8List(0),
        watermark: const SizedBox(),
        watermarkSize: const Size(10, 10),
        format: ImageOutputFormat.jpeg,
        jpegQuality: 0,
      ),
      throwsRangeError,
    );
  });

  testWidgets('watermark larger than the source does not throw', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.runAsync(() async {
      final Uint8List source = await solidPng(50, 30, blue);
      final Uint8List output = await pumpFramesUntilDone(
        tester,
        () => WidgetWatermark.applyToBytes(
          context: context,
          imageBytes: source,
          watermark: const ColoredBox(color: red),
          watermarkSize: const Size(100, 100),
          pixelRatio: 1,
          config: WatermarkConfig.single(),
        ),
      );

      expect((await decodePixels(output)).width, 50);
    });
  });

  testWidgets('tiled mode rejects a non-positive tile step', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.runAsync(() async {
      final Uint8List source = await solidPng(50, 30, blue);
      await expectLater(
        pumpFramesUntilDone(
          tester,
          () => WidgetWatermark.applyToBytes(
            context: context,
            imageBytes: source,
            watermark: const ColoredBox(color: red),
            watermarkSize: const Size(20, 10),
            pixelRatio: 1,
            config: const WatermarkConfig(mode: WatermarkMode.tiled, spacing: Size(-20, 0)),
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  testWidgets('applyMultipleToBytes draws every item', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.runAsync(() async {
      final Uint8List source = await solidPng(200, 100, blue);
      final Uint8List output = await pumpFramesUntilDone(
        tester,
        () => WidgetWatermark.applyMultipleToBytes(
          context: context,
          imageBytes: source,
          pixelRatio: 1,
          watermarks: <WatermarkItem>[
            WatermarkItem(
              widget: const ColoredBox(color: red),
              size: const Size(20, 10),
              layout: WatermarkLayout.aligned(Alignment.topLeft),
            ),
            WatermarkItem(
              widget: const ColoredBox(color: green),
              size: const Size(20, 10),
              layout: WatermarkLayout.aligned(Alignment.bottomRight),
            ),
          ],
        ),
      );

      final DecodedPixels pixels = await decodePixels(output);
      expect(pixels.pixel(10, 5), isCloseToColor(red));
      expect(pixels.pixel(190, 95), isCloseToColor(green));
      expect(pixels.pixel(100, 50), isCloseToColor(blue));
    });
  });
}
