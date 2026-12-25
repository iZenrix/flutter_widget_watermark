## 0.1.1

- Fixed a crash when the page that started a render was popped or disposed while the render was still running. Inherited values (`Directionality`, `MediaQuery`) are now read once, before the offscreen overlay entry is inserted.
- `applyToBytes` and `applyMultipleToBytes` now throw a `FlutterError` when the `BuildContext` is no longer mounted, matching `applyToFile` and `applyToUrl`.
- Rendering no longer hangs forever when the app is in the background; it throws a `TimeoutException` after 10 seconds without a frame.
- Fixed memory leaks: decoded images, codecs, pictures, and output images are now disposed.
- JPEG output is encoded from raw pixels in a background isolate instead of re-decoding a PNG on the UI thread.
- Fixed a crash when the watermark is larger than the source image.
- Invalid input now throws a clear `ArgumentError`/`RangeError`: non-positive watermark size, `pixelRatio`, or `scale`; a tile size plus spacing that is not positive; and `jpegQuality` outside 1–100.
- Added widget tests for the renderer and the `applyTo*` APIs.

## 0.1.0

- Initial release.
- Widget-to-image watermark rendering using Flutter widgets.
- Single, tiled, diagonal, custom, and multi-watermark support.
- PNG and JPEG output support.
- Preview widget for UI prototyping.
- Added `analysis_options.yaml` with stricter linting.
- Added test coverage for config factories, layout factories, and alignment resolution.
- Improved public API naming with `WidgetWatermark` aliases and clearer `applyTo*` method names.
- Kept `FlutterWidgetWatermark` and legacy `apply*` methods for backward compatibility.
- Expanded README for pub.dev with installation, examples, API overview, and limitations.
- Updated example app to cover bytes, URL, path, preview, and multi-watermark flows.
