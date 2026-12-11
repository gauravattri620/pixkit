## 0.2.0 (unreleased)

- Decode images at their display size when `width` or `height` is set, saving memory (e.g. a 4000px photo in a 96px avatar).
- All bitmap sources now fade in after loading, like network images did.
- Android: recover a photo picked or cropped right before Android closed the app, with `PixImage(recoverLostPick: true)` or `PixPicker.recoverLost`.
- Translatable built-in text with `PixLocalizations` and `PixLocalizations.delegate`.
- `PixPickResult.saveTo` copies a picked image somewhere permanent.
- Android/iOS: delete the uncropped temporary copy after cropping (or cancelling).
- **Breaking:** `PixPickerLabels` fields are now nullable (`null` uses `PixLocalizations`).

## 0.1.2

- Use a smaller Buy Me a Coffee button in the README.

## 0.1.1

- Add Buy Me a Coffee link to README and `funding` in pubspec.

## 0.1.0

- Initial release.
- `PixImage`: one widget for network, asset, file, memory, SVG, GIF, WebP and Lottie images.
- Format detection by file extension or content.
- Disk cache for network raster, SVG and Lottie.
- Default skeleton, error (tap to retry) and empty states.
- Camera and gallery picking with cropping (`PixPicker`, `PixImage.avatar`).
- `PixPreview`: full-screen zoomable viewer (pinch, double-tap, swipe down to close, gallery, custom close button). `PixImage(preview: true)` opens it on tap.
- `PixShape` (circle, rounded, squircle, stadium, beveled, custom) and `border` that follows the shape.
- `PixStateStyle` to customize the empty and error tiles (text, icon, fill and text colors).
- Free, fixed-ratio and circle crop modes (`PixCropOptions.free()`).
- SVGs with no `viewBox` and a missing size are fixed up instead of rendering blank.
