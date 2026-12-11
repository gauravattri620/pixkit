import 'package:flutter/foundation.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'pix_localizations.dart';
import 'pix_source.dart';
import 'platform/platform.dart' as platform;

/// Where the user can pick an image from.
enum PixPickSource { gallery, camera }

/// Crop frame shape.
enum PixCropShape { rectangle, circle }

/// Text for one picker. Unset fields use [PixLocalizations].
@immutable
class PixPickerLabels {
  const PixPickerLabels({
    this.title,
    this.gallery,
    this.camera,
    this.cropTitle,
    this.view,
  });

  /// Optional heading above the sheet options.
  final String? title;
  final String? gallery;
  final String? camera;
  final String? cropTitle;
  final String? view;
}

/// Cropping options. Cropping runs on Android, iOS and web only.
@immutable
class PixCropOptions {
  const PixCropOptions({
    this.shape = PixCropShape.rectangle,
    this.aspectRatio,
    this.compressFormat = ImageCompressFormat.jpg,
    this.compressQuality = 90,
    this.maxWidth,
    this.maxHeight,
    this.uiSettings,
  });

  /// Free crop: any width and height.
  const PixCropOptions.free({
    this.compressFormat = ImageCompressFormat.jpg,
    this.compressQuality = 90,
    this.maxWidth,
    this.maxHeight,
    this.uiSettings,
  }) : shape = PixCropShape.rectangle,
       aspectRatio = null;

  /// Square crop with a circular frame. Good for avatars.
  const PixCropOptions.circle({
    this.compressFormat = ImageCompressFormat.jpg,
    this.compressQuality = 90,
    this.maxWidth,
    this.maxHeight,
    this.uiSettings,
  }) : shape = PixCropShape.circle,
       aspectRatio = 1;

  final PixCropShape shape;

  /// Locked width / height ratio, e.g. `16 / 9`. `null` lets the user choose.
  final double? aspectRatio;
  final ImageCompressFormat compressFormat;

  /// 0–100.
  final int compressQuality;
  final int? maxWidth;
  final int? maxHeight;

  /// Full control over the native cropper UI. Replaces the themed defaults.
  final List<PlatformUiSettings>? uiSettings;
}

/// Picker options.
@immutable
class PixPickerOptions {
  const PixPickerOptions({
    this.sources = const [PixPickSource.gallery, PixPickSource.camera],
    this.crop,
    this.maxWidth,
    this.maxHeight,
    this.imageQuality,
    this.preferredCamera = CameraDevice.rear,
    this.labels = const PixPickerLabels(),
  });

  /// With one source the sheet is skipped.
  final List<PixPickSource> sources;

  /// `null` disables cropping.
  final PixCropOptions? crop;
  final double? maxWidth;
  final double? maxHeight;

  /// JPEG quality 0–100.
  final int? imageQuality;
  final CameraDevice preferredCamera;
  final PixPickerLabels labels;
}

/// A picked (and maybe cropped) image.
///
/// On Android and iOS the file lives in a temporary folder the system may
/// clear: upload it, or keep it with [saveTo].
@immutable
class PixPickResult {
  const PixPickResult({required this.file, required this.cropped});

  final XFile file;
  final bool cropped;

  String get path => file.path;

  Future<Uint8List> readAsBytes() => file.readAsBytes();

  /// Copies the image to [path], e.g. in your app's documents folder.
  Future<void> saveTo(String path) => file.saveTo(path);

  PixSource get source => PixSource.file(file.path);
}

/// Picks an image from the gallery or camera, then optionally crops it.
abstract final class PixPicker {
  static ImagePicker _picker = ImagePicker();
  static ImageCropper _cropper = ImageCropper();

  /// Swaps the underlying picker. For tests.
  @visibleForTesting
  static set picker(ImagePicker value) => _picker = value;

  /// Swaps the underlying cropper. For tests.
  @visibleForTesting
  static set cropper(ImageCropper value) => _cropper = value;

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get _ownsPickedFiles =>
      _isAndroid || (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

  /// Whether cropping works on this platform.
  static bool get canCrop =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  /// Whether [source] works on this platform.
  static bool supports(PixPickSource source) =>
      _picker.supportsImageSource(_toImageSource(source));

  /// Returns `null` if the user cancels at any step.
  ///
  /// [onView] adds a "View photo" option to the sheet.
  static Future<PixPickResult?> pick(
    BuildContext context, {
    PixPickerOptions options = const PixPickerOptions(),
    VoidCallback? onView,
  }) async {
    final sources = options.sources.where(supports).toList();
    if (sources.isEmpty && onView == null) return null;

    final choice = sources.length == 1 && onView == null
        ? sources.single
        : await _chooseSource(context, sources, options.labels, onView != null);
    if (identical(choice, _viewChoice)) {
      onView!();
      return null;
    }
    if (choice is! PixPickSource) return null;
    final source = choice;

    final picked = await _picker.pickImage(
      source: _toImageSource(source),
      maxWidth: options.maxWidth,
      maxHeight: options.maxHeight,
      imageQuality: options.imageQuality,
      preferredCameraDevice: options.preferredCamera,
    );
    if (picked == null || !context.mounted) return null;
    return _crop(context, picked, options);
  }

  /// Gets back an image picked or cropped right before Android closed the
  /// app (it can, to free memory, while the camera is open).
  ///
  /// Call once on startup, e.g. from `initState`. Returns `null` when nothing
  /// was lost, and always on other platforms. A recovered photo that was not
  /// cropped yet is cropped now with [options].
  static Future<PixPickResult?> recoverLost(
    BuildContext context, {
    PixPickerOptions options = const PixPickerOptions(),
  }) async {
    if (!_isAndroid) return null;

    final cropped = await _cropper.recoverImage();
    if (cropped != null) {
      return PixPickResult(file: XFile(cropped.path), cropped: true);
    }

    final lost = await _picker.retrieveLostData();
    if (lost.exception != null) throw lost.exception!;
    final file = lost.file;
    if (lost.isEmpty || file == null || !context.mounted) return null;
    return _crop(context, file, options);
  }

  static Future<PixPickResult?> _crop(
    BuildContext context,
    XFile picked,
    PixPickerOptions options,
  ) async {
    final crop = options.crop;
    if (crop == null || !canCrop) {
      return PixPickResult(file: picked, cropped: false);
    }
    if (!context.mounted) return null;

    final cropped = await _cropper.cropImage(
      sourcePath: picked.path,
      aspectRatio: crop.aspectRatio == null
          ? null
          : CropAspectRatio(ratioX: crop.aspectRatio!, ratioY: 1),
      compressFormat: crop.compressFormat,
      compressQuality: crop.compressQuality,
      maxWidth: crop.maxWidth,
      maxHeight: crop.maxHeight,
      uiSettings:
          crop.uiSettings ?? _defaultUiSettings(context, crop, options.labels),
    );
    // The app survived, so drop the cropper's saved copy of this result.
    if (_isAndroid) await _cropper.recoverImage();
    // The uncropped copy is no longer needed. Only mobile pickers make copies;
    // elsewhere it may be the user's own file.
    if (_ownsPickedFiles) await platform.deleteTempFile(picked.path);
    if (cropped == null) return null;

    return PixPickResult(file: XFile(cropped.path), cropped: true);
  }

  static ImageSource _toImageSource(PixPickSource source) => switch (source) {
    PixPickSource.gallery => ImageSource.gallery,
    PixPickSource.camera => ImageSource.camera,
  };

  static const _viewChoice = Object();

  static Future<Object?> _chooseSource(
    BuildContext context,
    List<PixPickSource> sources,
    PixPickerLabels labels,
    bool canView,
  ) {
    final l10n = PixLocalizations.of(context);
    return showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (labels.title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(
                  labels.title!,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            if (canView)
              ListTile(
                leading: const Icon(Icons.fullscreen),
                title: Text(labels.view ?? l10n.viewPhoto),
                onTap: () => Navigator.pop(context, _viewChoice),
              ),
            for (final source in sources)
              ListTile(
                leading: Icon(
                  source == PixPickSource.camera
                      ? Icons.photo_camera_outlined
                      : Icons.photo_library_outlined,
                ),
                title: Text(
                  source == PixPickSource.camera
                      ? labels.camera ?? l10n.takePhoto
                      : labels.gallery ?? l10n.chooseFromGallery,
                ),
                onTap: () => Navigator.pop(context, source),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  static List<PlatformUiSettings> _defaultUiSettings(
    BuildContext context,
    PixCropOptions crop,
    PixPickerLabels labels,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = PixLocalizations.of(context);
    final title = labels.cropTitle ?? l10n.cropTitle;
    final locked = crop.aspectRatio != null;
    final style = crop.shape == PixCropShape.circle
        ? CropStyle.circle
        : CropStyle.rectangle;
    const presets = [
      CropAspectRatioPreset.original,
      CropAspectRatioPreset.square,
      CropAspectRatioPreset.ratio4x3,
      CropAspectRatioPreset.ratio16x9,
    ];

    return [
      AndroidUiSettings(
        toolbarTitle: title,
        toolbarColor: scheme.surface,
        toolbarWidgetColor: scheme.onSurface,
        statusBarLight: scheme.brightness == Brightness.light,
        activeControlsWidgetColor: scheme.primary,
        lockAspectRatio: locked,
        freeStyleCropEnabled: !locked,
        hideBottomControls: locked,
        cropStyle: style,
        aspectRatioPresets: locked ? const [] : presets,
        initAspectRatio: locked ? null : CropAspectRatioPreset.original,
      ),
      IOSUiSettings(
        title: title,
        cropStyle: style,
        aspectRatioLockEnabled: locked,
        resetAspectRatioEnabled: !locked,
        aspectRatioPickerButtonHidden: locked,
        aspectRatioPresets: locked ? const [] : presets,
      ),
      WebUiSettings(
        context: context,
        translations: WebTranslations(
          title: title,
          rotateLeftTooltip: l10n.rotateLeft,
          rotateRightTooltip: l10n.rotateRight,
          cancelButton: l10n.cancel,
          cropButton: l10n.crop,
        ),
      ),
    ];
  }
}
