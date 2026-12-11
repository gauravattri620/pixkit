import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Text shown by pixkit. English unless you add [PixLocalizations.delegate]
/// to your app's `localizationsDelegates`.
@immutable
class PixLocalizations {
  const PixLocalizations({
    this.addPhoto = 'Add photo',
    this.tapToRetry = 'Tap to retry',
    this.loadFailed = "Couldn't load image",
    this.chooseFromGallery = 'Choose from gallery',
    this.takePhoto = 'Take a photo',
    this.viewPhoto = 'View photo',
    this.cropTitle = 'Crop image',
    this.crop = 'Crop',
    this.cancel = 'Cancel',
    this.rotateLeft = 'Rotate left',
    this.rotateRight = 'Rotate right',
    this.viewImage = 'View image',
    this.changeImage = 'Change image',
  });

  /// Empty picker tile.
  final String addPhoto;

  /// Error tile, when tapping retries.
  final String tapToRetry;

  /// Error tile, when it can't retry.
  final String loadFailed;

  /// Picker sheet options.
  final String chooseFromGallery;
  final String takePhoto;
  final String viewPhoto;

  /// Cropper title (Android, iOS, web).
  final String cropTitle;

  /// Web cropper buttons and tooltips.
  final String crop;
  final String cancel;
  final String rotateLeft;
  final String rotateRight;

  /// Screen reader hints for tappable images.
  final String viewImage;
  final String changeImage;

  static const english = PixLocalizations();

  /// The nearest translations, or [english].
  static PixLocalizations of(BuildContext context) =>
      Localizations.of<PixLocalizations>(context, PixLocalizations) ?? english;

  /// Builds pixkit's text for each locale, e.g. from your own translations:
  ///
  /// ```dart
  /// PixLocalizations.delegate((locale) => switch (locale.languageCode) {
  ///   'es' => const PixLocalizations(addPhoto: 'Añadir foto'),
  ///   _ => PixLocalizations.english,
  /// })
  /// ```
  static LocalizationsDelegate<PixLocalizations> delegate(
    PixLocalizations Function(Locale locale) builder,
  ) => _PixLocalizationsDelegate(builder);
}

class _PixLocalizationsDelegate
    extends LocalizationsDelegate<PixLocalizations> {
  const _PixLocalizationsDelegate(this.builder);

  final PixLocalizations Function(Locale locale) builder;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<PixLocalizations> load(Locale locale) =>
      SynchronousFuture(builder(locale));

  @override
  bool shouldReload(_PixLocalizationsDelegate old) => false;
}
