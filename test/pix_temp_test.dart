import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixkit/pixkit.dart';

class _Picker extends ImagePicker {
  _Picker(this.path);

  final String path;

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
  }) async => XFile(path);
}

class _Cropper extends ImageCropper {
  _Cropper(this.result);

  final String? result;

  @override
  Future<CroppedFile?> recoverImage() async => null;

  @override
  Future<CroppedFile?> cropImage({
    required String sourcePath,
    int? maxWidth,
    int? maxHeight,
    CropAspectRatio? aspectRatio,
    ImageCompressFormat compressFormat = ImageCompressFormat.jpg,
    int compressQuality = 90,
    List<PlatformUiSettings>? uiSettings,
  }) async => result == null ? null : CroppedFile(result!);
}

const _opts = PixPickerOptions(
  sources: [PixPickSource.gallery],
  crop: PixCropOptions.free(),
);

void main() {
  late Directory dir;
  late File picked;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('pixkit_test');
    picked = File('${dir.path}/picked.jpg')..writeAsBytesSync([1, 2, 3]);
    PixPicker.picker = _Picker(picked.path);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<PixPickResult?> pick(WidgetTester tester) async {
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
    return tester.runAsync<PixPickResult?>(
      () => PixPicker.pick(ctx, options: _opts),
    );
  }

  testWidgets('deletes the uncropped copy after cropping', (tester) async {
    PixPicker.cropper = _Cropper('${dir.path}/cropped.jpg');
    final r = await pick(tester);
    expect(r?.cropped, isTrue);
    expect(picked.existsSync(), isFalse);
  });

  testWidgets('deletes it when the crop is cancelled', (tester) async {
    PixPicker.cropper = _Cropper(null);
    expect(await pick(tester), isNull);
    expect(picked.existsSync(), isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('keeps the file without cropping', (tester) async {
    PixPicker.cropper = _Cropper(null);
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
        options: const PixPickerOptions(sources: [PixPickSource.gallery]),
      ),
    );
    expect(r?.path, picked.path);
    expect(picked.existsSync(), isTrue);
  });

  testWidgets('saveTo copies the file', (tester) async {
    final r = PixPickResult(file: XFile(picked.path), cropped: false);
    final target = '${dir.path}/kept.jpg';
    await tester.runAsync(() => r.saveTo(target));
    expect(File(target).readAsBytesSync(), [1, 2, 3]);
  });
}
