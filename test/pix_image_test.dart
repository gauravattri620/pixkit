import 'dart:convert';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixkit/pixkit.dart';

final _png = base64.decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class _FakePicker extends ImagePicker {
  _FakePicker(this.result);

  final XFile? result;
  ImageSource? lastSource;

  @override
  bool supportsImageSource(ImageSource source) => true;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    lastSource = source;
    return result;
  }
}

Widget _app(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('renders bytes as a raster image', (tester) async {
    await tester.pumpWidget(_app(PixImage(_png, width: 40, height: 40)));
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('renders svg markup', (tester) async {
    await tester.pumpWidget(
      _app(const PixImage('<svg viewBox="0 0 1 1"></svg>', width: 40)),
    );
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('shows the error view for an invalid source', (tester) async {
    await tester.pumpWidget(
      _app(const PixImage('ftp://nope', width: 120, height: 120)),
    );
    expect(find.byType(PixErrorView), findsOneWidget);
    expect(find.text('Tap to retry'), findsOneWidget);
  });

  testWidgets('uses a custom error builder', (tester) async {
    await tester.pumpWidget(
      _app(PixImage('ftp://nope', errorBuilder: (_, _) => const Text('oops'))),
    );
    expect(find.text('oops'), findsOneWidget);
  });

  testWidgets('shows a skeleton while loading', (tester) async {
    await tester.pumpWidget(
      _app(const PixImage('assets/missing-format', width: 50, height: 50)),
    );
    expect(find.byType(PixSkeleton), findsOneWidget);
  });

  testWidgets('empty picker shows the add-photo state', (tester) async {
    await tester.pumpWidget(
      _app(
        const PixImage(
          null,
          width: 120,
          height: 120,
          picker: PixPickerOptions(),
        ),
      ),
    );
    expect(find.byType(PixEmptyView), findsOneWidget);
    expect(find.text('Add photo'), findsOneWidget);
  });

  testWidgets('tap picks directly with a single source', (tester) async {
    final picker = _FakePicker(XFile('/tmp/picked.png'));
    PixPicker.picker = picker;
    PixPickResult? result;

    await tester.pumpWidget(
      _app(
        PixImage(
          null,
          width: 80,
          height: 80,
          picker: const PixPickerOptions(sources: [PixPickSource.gallery]),
          onPicked: (r) => result = r,
        ),
      ),
    );
    await tester.tap(find.byType(PixImage));
    await tester.pump();

    expect(picker.lastSource, ImageSource.gallery);
    expect(result?.path, '/tmp/picked.png');
    expect(result?.cropped, isFalse);
  });

  testWidgets('tap shows a source sheet with two sources', (tester) async {
    final picker = _FakePicker(XFile('/tmp/cam.png'));
    PixPicker.picker = picker;

    await tester.pumpWidget(
      _app(const PixImage.avatar(null, picker: PixPickerOptions())),
    );
    await tester.tap(find.byType(PixImage));
    await tester.pumpAndSettle();

    expect(find.text('Take a photo'), findsOneWidget);
    await tester.tap(find.text('Take a photo'));
    // Not pumpAndSettle: the loading shimmer animates forever.
    await tester.pump(const Duration(seconds: 1));
    expect(picker.lastSource, ImageSource.camera);
  });
}
