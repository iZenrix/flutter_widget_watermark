import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_watermark/src/renderer/widget_to_image_renderer.dart';

import 'test_utils.dart';

const WidgetToImageRenderer renderer = WidgetToImageRenderer();
const Color red = Color(0xFFFF0000);

void main() {
  testWidgets('renders the widget at size times pixelRatio', (WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (BuildContext c) {
        context = c;
        return const SizedBox();
      }),
    ));

    await tester.runAsync(() async {
      final Uint8List png = await pumpFramesUntilDone(
        tester,
        () => renderer.render(
          context: context,
          child: const ColoredBox(color: red),
          size: const Size(40, 20),
          pixelRatio: 2,
        ),
      );
      final DecodedPixels pixels = await decodePixels(png);
      expect(pixels.width, 80);
      expect(pixels.height, 40);
      expect(pixels.pixel(40, 20), isCloseToColor(red));
    });
  });

  testWidgets('survives the calling page being popped mid-render', (WidgetTester tester) async {
    final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(navigatorKey: navigatorKey, home: const SizedBox()));

    late BuildContext pageContext;
    unawaited(navigatorKey.currentState!.push(PageRouteBuilder<void>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (BuildContext c, _, __) {
        pageContext = c;
        return const SizedBox();
      },
    )));
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final Future<Uint8List> result = renderer.render(
        context: pageContext,
        child: const ColoredBox(color: red),
        size: const Size(10, 10),
        pixelRatio: 1,
        delay: const Duration(milliseconds: 50),
      );

      navigatorKey.currentState!.pop();
      // Force every element, including the overlay entry, to rebuild after the
      // page is gone; the old renderer looked up the page's context here.
      tester.binding.handleBeginFrame(null);
      tester.binding.handleDrawFrame();
      expect(pageContext.mounted, isFalse);
      tester.binding.buildOwner!.reassemble(tester.binding.rootElement!);

      final Uint8List png = await pumpFramesUntilDone(tester, () => result);
      expect((await decodePixels(png)).width, 10);
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('works with a bare Overlay outside MaterialApp', (WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Overlay(initialEntries: <OverlayEntry>[
        OverlayEntry(builder: (BuildContext c) {
          context = c;
          return const SizedBox();
        }),
      ]),
    ));

    await tester.runAsync(() async {
      final Uint8List png = await pumpFramesUntilDone(
        tester,
        () => renderer.render(
          context: context,
          child: const ColoredBox(color: red),
          size: const Size(10, 10),
          pixelRatio: 1,
        ),
      );
      expect((await decodePixels(png)).width, 10);
    });
  });

  testWidgets('throws when the context is no longer mounted', (WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (BuildContext c) {
        context = c;
        return const SizedBox();
      }),
    ));
    await tester.pumpWidget(const SizedBox());

    await expectLater(
      renderer.render(context: context, child: const SizedBox(), size: const Size(10, 10)),
      throwsA(isA<FlutterError>()),
    );
  });

  testWidgets('rejects empty size and non-positive pixelRatio', (WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (BuildContext c) {
        context = c;
        return const SizedBox();
      }),
    ));

    await expectLater(
      renderer.render(context: context, child: const SizedBox(), size: Size.zero),
      throwsArgumentError,
    );
    await expectLater(
      renderer.render(context: context, child: const SizedBox(), size: const Size(10, 10), pixelRatio: 0),
      throwsArgumentError,
    );
  });

  testWidgets('times out instead of hanging when no frames are produced', (WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (BuildContext c) {
        context = c;
        return const SizedBox();
      }),
    ));

    await tester.runAsync(() async {
      await expectLater(
        renderer.render(
          context: context,
          child: const SizedBox(),
          size: const Size(10, 10),
          delay: Duration.zero,
          frameTimeout: const Duration(milliseconds: 100),
        ),
        throwsA(isA<TimeoutException>()),
      );
    });
  });
}
