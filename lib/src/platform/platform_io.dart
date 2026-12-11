import 'dart:io';

import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../pix_renderer.dart';
import '../pix_source.dart';

/// Converts a `dart:io` [File] into a source.
PixSource? sourceFromPlatformObject(Object value) =>
    value is File ? PixSource.file(value.path) : null;

/// Deletes a temporary file, ignoring errors.
Future<void> deleteTempFile(String path) async {
  try {
    await File(path).delete();
  } catch (_) {}
}

/// Renders a local file.
Widget buildFile(FilePixSource s, PixRenderSpec spec) {
  final file = File(s.path);
  switch (s.format ?? PixFormat.fromPath(s.path)) {
    case PixFormat.raster:
      return spec.raster(FileImage(file));
    case PixFormat.svg:
      return PixBytesView(
        id: s.path,
        format: PixFormat.svg,
        spec: spec,
        load: file.readAsBytes,
      );
    case PixFormat.lottie:
      return Lottie.file(
        file,
        width: spec.width,
        height: spec.height,
        fit: spec.fit,
        alignment: spec.alignment,
        animate: spec.animate,
        repeat: spec.repeat,
        frameBuilder: spec.lottieFrameBuilder,
        errorBuilder: spec.errorBuilder,
      );
    case null:
      return PixBytesView(id: s.path, spec: spec, load: file.readAsBytes);
  }
}
