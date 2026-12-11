# pixkit

One widget for every image. `PixImage` shows network, asset, file, memory, SVG, GIF, WebP and Lottie images, and can also pick an image from the camera or gallery and crop it.

```dart
PixImage('https://picsum.photos/400')     // cached network image
PixImage('assets/logo.svg')               // asset SVG
PixImage('/storage/emulated/0/pic.webp')  // local file
PixImage(bytes)                           // Uint8List
PixImage('https://x.com/anim.json')       // Lottie
PixImage.avatar(user.photoUrl, onPicked: upload) // tap to pick + crop
```

## Features

- **One widget, any source.** URLs, asset names, file paths, `file://` and `data:` URIs, raw SVG markup, bytes, `File`, `XFile`.
- **Any format.** PNG, JPEG, GIF and WebP (animated GIF and WebP play), BMP, ICO, SVG, Lottie `.json` and `.lottie`.
- **Format detection.** pixkit reads the file extension, or the content itself when there's no extension (for example `https://cdn.com/img?id=3`).
- **Disk cache** for network images, SVGs and Lotties.
- **Memory friendly**: images are decoded at their display size, not full resolution.
- **Built-in states.** A shimmer skeleton while loading, a tap-to-retry error view, and an "Add photo" empty state.
- **Pick and crop.** Pick from the gallery or camera, then crop freely, to a fixed ratio, or to a circle.
- **Forgiving SVG.** An SVG with no `viewBox` and a missing `width` or `height` still renders instead of showing blank.
- **Full-screen preview.** Pinch, pan and double-tap zoom, a swipeable gallery, and a close button you can replace.
- **Shapes and borders.** Circle, rounded, squircle, stadium, beveled or any custom `OutlinedBorder`, with a border that follows the shape. A tint also recolors SVGs.
- **Custom states.** Change the "Add photo" and error tiles' text, icon, fill color and text style.
- Uses `material_ui` and follows your app's `ColorScheme`.

## Platform support

| Feature | Android | iOS | Web | macOS | Windows | Linux |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Display (all formats) | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Gallery pick | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Camera pick | ✅ | ✅ | ✅ | ❌ | ❌ | ❌ |
| Crop | ✅ | ✅ | ✅ | ❌ (skipped) | ❌ (skipped) | ❌ (skipped) |

Where a feature is unsupported, pixkit hides that option (camera) or skips that step (crop) instead of failing.

Requires Flutter 3.47 or later.

## Install

```bash
flutter pub add pixkit
```

### Platform setup (only needed for picking and cropping)

**Android**: add the crop screen to `android/app/src/main/AndroidManifest.xml` inside `<application>`:

```xml
<activity
    android:name="com.yalantis.ucrop.UCropActivity"
    android:screenOrientation="portrait"
    android:theme="@style/Theme.AppCompat.Light.NoActionBar"/>
```

**iOS**: add to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Take a photo to use as your picture.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Choose a photo to use as your picture.</string>
```

**macOS**: add to both `macos/Runner/*.entitlements`:

```xml
<key>com.apple.security.network.client</key>
<true/>
<key>com.apple.security.files.user-selected.read-only</key>
<true/>
```

**Web**: add to `<head>` in `web/index.html`:

```html
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/cropperjs/1.6.2/cropper.css" />
<script src="https://cdnjs.cloudflare.com/ajax/libs/cropperjs/1.6.2/cropper.min.js"></script>
```

## Usage

### Display

```dart
PixImage(
  'https://example.com/photo.jpg',
  width: 200,
  height: 120,
  fit: BoxFit.cover,
  borderRadius: BorderRadius.circular(12),
)
```

SVGs work the same way from any source:

```dart
PixImage('https://example.com/icon.svg', width: 48, color: Colors.teal)
PixImage('assets/icons/home.svg', width: 24)
PixImage('/path/to/local.svg')
PixImage('<svg viewBox="0 0 24 24">...</svg>')
```

### Pick and crop

```dart
PixImage(
  currentUrl,                       // may be null
  width: 320,
  height: 180,
  picker: const PixPickerOptions(
    crop: PixCropOptions(aspectRatio: 16 / 9),
  ),
  onPicked: (result) async {
    final bytes = await result.readAsBytes();
    // upload bytes ...
  },
  onPickError: (error) => showError(error),
)
```

Crop modes:

```dart
PixCropOptions.free()                   // any width and height
PixCropOptions(aspectRatio: 16 / 9)     // locked ratio
PixCropOptions.circle()                 // square with a circle frame
```

`PixImage.avatar` gives you a circular avatar with circle cropping:

```dart
PixImage.avatar(user.photoUrl, size: 96, onPicked: (r) => upload(r.file))
```

You can also use the picker without the widget:

```dart
final result = await PixPicker.pick(
  context,
  options: const PixPickerOptions(
    sources: [PixPickSource.camera],
    crop: PixCropOptions.circle(),
    imageQuality: 85,
  ),
);
```

#### Where picked files live

On Android and iOS, picked and cropped images are saved in a temporary folder that the system can clear at any time. Upload the image right away, or copy it somewhere permanent:

```dart
onPicked: (result) => result.saveTo('${docsDir.path}/avatar.jpg'),
// docsDir from path_provider's getApplicationDocumentsDirectory()
```

After cropping, pixkit deletes the uncropped copy it no longer needs. On web, results are in-memory `blob:` URLs. On macOS, the result is the user's original file, and pixkit never deletes it.

#### Android: recover a photo after the app was closed

Android can close your app to free memory while the camera is open. When the app reopens, the photo would normally be lost. Turn on `recoverLostPick` on one picker per screen to get it back through `onPicked`:

```dart
PixImage.avatar(user.photoUrl, recoverLostPick: true, onPicked: upload)
```

Without the widget, call this once on startup (it returns `null` when nothing was lost, and on other platforms):

```dart
final lost = await PixPicker.recoverLost(context, options: myOptions);
```

A recovered photo that wasn't cropped yet opens in the cropper first.

### Shapes and borders

```dart
PixImage(url, width: 80, height: 80,
  shape: const PixShape.circle(),
  border: const BorderSide(color: Colors.white, width: 3),
)
```

| Shape | Example |
|---|---|
| Rectangle | `PixShape.rectangle()` |
| Rounded | `PixShape.rounded(16)` or `borderRadius: BorderRadius.circular(16)` |
| Per-corner | `PixShape.roundedCorners(BorderRadius.only(topLeft: ...))` |
| Circle | `PixShape.circle()` |
| Squircle | `PixShape.squircle(24)` |
| Stadium (pill) | `PixShape.stadium()` |
| Cut corners | `PixShape.beveled(12)` |
| Anything else | `PixShape.custom(StarBorder(points: 6))` |

### "Add photo" and error tiles

```dart
PixImage.avatar(
  null,
  emptyStyle: PixStateStyle(
    label: 'Upload photo',
    icon: Icons.cloud_upload_outlined,
    backgroundColor: Colors.indigo.shade50,
    foregroundColor: Colors.indigo,          // icon + text color
    textStyle: const TextStyle(fontWeight: FontWeight.w600),
    showLabel: true,                         // default: only when 96px+
  ),
  errorStyle: const PixStateStyle(label: 'Failed, tap to retry'),
)
```

### Full-screen preview

```dart
PixImage(url, preview: true)  // tap to open, with a Hero animation
```

In picker mode, `preview: true` adds **View photo** to the picker sheet.

Open the preview yourself, or show a gallery:

```dart
PixPreview(url).show(context);

PixPreview.gallery(
  [url1, 'assets/a.svg', bytes],
  initialIndex: 1,
  maxScale: 5,
  closeButtonAlignment: AlignmentDirectional.topStart,
  closeButtonBuilder: (context, close) =>
      TextButton(onPressed: close, child: const Text('Done')),
).show(context);
```

The preview supports pinch to zoom, panning while zoomed, double-tap to zoom in and out, swiping between images, swiping down to close (`swipeToDismiss: false` turns it off), and Esc to close on desktop and web.

### Translations

All built-in text (tiles, picker sheet, cropper, screen reader hints) is English by default. To translate it, add a delegate to your app:

```dart
MaterialApp(
  localizationsDelegates: [
    PixLocalizations.delegate((locale) => switch (locale.languageCode) {
      'es' => const PixLocalizations(
          addPhoto: 'Añadir foto',
          chooseFromGallery: 'Elegir de la galería',
          takePhoto: 'Hacer una foto',
          // ...
        ),
      _ => PixLocalizations.english,
    }),
    // ...your other delegates
  ],
)
```

With `flutter gen-l10n`, map your own strings: `(locale) { final t = lookupAppLocalizations(locale); return PixLocalizations(addPhoto: t.addPhoto, ...); }`.

Text set on a widget (`PixPickerLabels`, `PixStateStyle.label`) still wins over translations.

### Custom states

```dart
PixImage(
  url,
  placeholder: (context) => const CircularProgressIndicator(),
  errorBuilder: (context, error) => const Icon(Icons.error),
  emptyBuilder: (context) => const Text('No image'),
)
```

The default states (`PixSkeleton`, `PixErrorView`, `PixEmptyView`) are exported, so you can reuse them elsewhere in your app.

### Force a source or format

`PixImage` detects the source for you. If detection guesses wrong, or you need headers, pass a `PixSource`:

```dart
PixImage(PixSource.network(url, headers: {'Authorization': 'Bearer $t'}))
PixImage(PixSource.network('https://api.com/render?id=1', format: PixFormat.svg))
PixImage(PixSource.asset('images/logo.png', package: 'my_design_system'))
```

## How sources are detected

| Input | Treated as |
|---|---|
| `http://…`, `https://…` | network |
| `/…`, `C:\…`, `\\server\…`, `file://…`, `blob:…` | local file |
| `data:image/…;base64,…` | bytes |
| `<svg …>`, `<?xml …>` | SVG markup |
| any other string | asset |
| `Uint8List`, `List<int>` | bytes |
| `File`, `XFile`, `CroppedFile` | local file |

## Example

See [`example/`](example) for a demo of every source type, plus avatar and cover pickers.

## Support

If pixkit saves you time, you can buy me a coffee ☕

[![Buy Me a Coffee](https://raw.githubusercontent.com/gauravattri620/pixkit/main/doc/buy-me-a-coffee.svg)](https://www.buymeacoffee.com/gaurav.attri)
