import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixkit/pixkit.dart';

class _LostPicker extends ImagePicker {
  _LostPicker(this.lost);

  final LostDataResponse lost;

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
  }) async => XFile('/tmp/new.jpg');

  @override
  Future<LostDataResponse> retrieveLostData() async => lost;
}

class _FakeCropper extends ImageCropper {
  _FakeCropper({this.recovered});

  String? recovered;
  int recoverCalls = 0;
  String? croppedFrom;

  @override
  Future<CroppedFile?> recoverImage() async {
    recoverCalls++;
    final path = recovered;
    recovered = null;
    return path == null ? null : CroppedFile(path);
  }

  @override
  Future<CroppedFile?> cropImage({
    required String sourcePath,
    int? maxWidth,
    int? maxHeight,
    CropAspectRatio? aspectRatio,
    ImageCompressFormat compressFormat = ImageCompressFormat.jpg,
    int compressQuality = 90,
    List<PlatformUiSettings>? uiSettings,
  }) async {
    croppedFrom = sourcePath;
    return CroppedFile('/tmp/cropped.jpg');
  }
}

Future<PixPickResult?> _recover(
  WidgetTester tester, {
  PixPickerOptions options = const PixPickerOptions(),
}) async {
  late BuildContext ctx;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (c) {
          ctx = c;
          return const SizedBox();
        },
      ),
    ),
  );
  // runAsync reports errors itself, so carry them out by hand.
  Object? error;
  final result = await tester.runAsync<PixPickResult?>(() async {
    try {
      return await PixPicker.recoverLost(ctx, options: options);
    } catch (e) {
      error = e;
      return null;
    }
  });
  if (error != null) throw error!;
  return result;
}

void main() {
  testWidgets('nothing lost returns null', (tester) async {
    PixPicker.picker = _LostPicker(LostDataResponse.empty());
    PixPicker.cropper = _FakeCropper();
    expect(await _recover(tester), isNull);
  });

  testWidgets('returns a lost uncropped photo', (tester) async {
    PixPicker.picker = _LostPicker(
      LostDataResponse(file: XFile('/tmp/lost.jpg')),
    );
    PixPicker.cropper = _FakeCropper();
    final r = await _recover(tester);
    expect([r?.path, r?.cropped], ['/tmp/lost.jpg', false]);
  });

  testWidgets('crops a lost photo when crop is set', (tester) async {
    final cropper = _FakeCropper();
    PixPicker.picker = _LostPicker(
      LostDataResponse(file: XFile('/tmp/lost.jpg')),
    );
    PixPicker.cropper = cropper;
    final r = await _recover(
      tester,
      options: const PixPickerOptions(crop: PixCropOptions.circle()),
    );
    expect(cropper.croppedFrom, '/tmp/lost.jpg');
    expect([r?.path, r?.cropped], ['/tmp/cropped.jpg', true]);
  });

  testWidgets('returns a lost crop first', (tester) async {
    PixPicker.picker = _LostPicker(LostDataResponse.empty());
    PixPicker.cropper = _FakeCropper(recovered: '/tmp/was-cropped.jpg');
    final r = await _recover(tester);
    expect([r?.path, r?.cropped], ['/tmp/was-cropped.jpg', true]);
  });

  testWidgets('throws a lost error', (tester) async {
    PixPicker.picker = _LostPicker(
      LostDataResponse(
        exception: PlatformException(code: 'no_access'),
        type: RetrieveType.image,
      ),
    );
    PixPicker.cropper = _FakeCropper();
    Object? error;
    try {
      await _recover(tester);
    } catch (e) {
      error = e;
    }
    expect(error, isA<PlatformException>());
  });

  testWidgets('does nothing off Android', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    PixPicker.picker = _LostPicker(
      LostDataResponse(file: XFile('/tmp/lost.jpg')),
    );
    PixPicker.cropper = _FakeCropper();
    expect(await _recover(tester), isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a normal crop clears the saved copy', (tester) async {
    final cropper = _FakeCropper();
    PixPicker.picker = _LostPicker(LostDataResponse.empty());
    PixPicker.cropper = cropper;
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    final r = await tester.runAsync(
      () => PixPicker.pick(
        ctx,
        options: const PixPickerOptions(
          sources: [PixPickSource.camera],
          crop: PixCropOptions.free(),
        ),
      ),
    );
    expect(r?.cropped, isTrue);
    expect(cropper.recoverCalls, 1);
  });

  testWidgets('PixImage.recoverLostPick shows and reports the photo', (
    tester,
  ) async {
    PixPicker.picker = _LostPicker(
      LostDataResponse(file: XFile('/tmp/lost.jpg')),
    );
    PixPicker.cropper = _FakeCropper();
    PixPickResult? got;
    await tester.pumpWidget(
      MaterialApp(
        home: PixImage.avatar(
          null,
          picker: const PixPickerOptions(),
          recoverLostPick: true,
          onPicked: (r) => got = r,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(got?.path, '/tmp/lost.jpg');
    expect(find.byType(PixEmptyView), findsNothing);
  });
}
