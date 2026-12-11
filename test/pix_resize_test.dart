import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixkit/src/pix_renderer.dart';
import 'package:pixkit/src/pix_resize.dart';

const _img = AssetImage('a.png');

PixResizeImage _r({int? w, int? h, BoxFit fit = BoxFit.cover}) =>
    PixResizeImage(_img, width: w, height: h, fit: fit);

void main() {
  test('cover fills both sides', () {
    // 4000x2000 into 200x200: height decides, so 400 wide.
    expect(_r(w: 200, h: 200).targetWidth(4000, 2000), 400);
  });

  test('contain fits inside', () {
    expect(
      _r(w: 200, h: 200, fit: BoxFit.contain).targetWidth(4000, 2000),
      200,
    );
  });

  test('single side uses that side', () {
    expect(_r(w: 300).targetWidth(3000, 1000), 300);
    expect(_r(h: 100).targetWidth(3000, 1000), 300);
  });

  test('never upscales', () {
    expect(_r(w: 800, h: 800).targetWidth(400, 400), isNull);
  });

  test('BoxFit.none keeps size', () {
    expect(_r(w: 10, h: 10, fit: BoxFit.none).targetWidth(400, 400), isNull);
  });

  test('spec wraps only when size is known', () {
    PixRenderSpec spec({double? w, double? h, BoxFit fit = BoxFit.cover}) =>
        PixRenderSpec(
          placeholder: (_) => const SizedBox(),
          error: (_, _) => const SizedBox(),
          width: w,
          height: h,
          fit: fit,
          devicePixelRatio: 2,
        );

    expect(spec().resize(_img), same(_img));
    expect(spec(w: 10, fit: BoxFit.none).resize(_img), same(_img));
    expect(spec(w: double.infinity).resize(_img), same(_img));

    final r = spec(w: 50.2, h: 40).resize(_img) as PixResizeImage;
    expect([r.width, r.height], [101, 80]);
  });

  test('keys differ by size', () {
    expect(
      PixResizeKey('k', 10, 10, BoxFit.cover),
      PixResizeKey('k', 10, 10, BoxFit.cover),
    );
    expect(
      PixResizeKey('k', 10, 10, BoxFit.cover) ==
          PixResizeKey('k', 20, 10, BoxFit.cover),
      isFalse,
    );
  });

  testWidgets('decodes a real image at the smaller size', (tester) async {
    await tester.runAsync(() async {
      final rec = ui.PictureRecorder();
      Canvas(rec).drawRect(
        const Rect.fromLTWH(0, 0, 400, 200),
        Paint()..color = const Color(0xFF3366FF),
      );
      final src = await rec.endRecording().toImage(400, 200);
      final png = (await src.toByteData(format: ui.ImageByteFormat.png))!;

      final provider = PixResizeImage(
        MemoryImage(png.buffer.asUint8List()),
        width: 100,
        height: 100,
      );
      final done = Completer<ImageInfo>();
      provider
          .resolve(ImageConfiguration.empty)
          .addListener(ImageStreamListener((info, _) => done.complete(info)));
      final info = await done.future;
      // Cover 100x100 from 400x200: 200x100.
      expect([info.image.width, info.image.height], [200, 100]);
    });
  });
}
