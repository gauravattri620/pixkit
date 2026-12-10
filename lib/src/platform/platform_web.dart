import 'package:image_picker/image_picker.dart' show XFile;
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../pix_renderer.dart';
import '../pix_source.dart';

/// No platform file types on web.
PixSource? sourceFromPlatformObject(Object value) => null;

/// Renders a "file" on web, where paths are URLs (usually `blob:`).
Widget buildFile(FilePixSource s, PixRenderSpec spec) {
  switch (s.format ?? PixFormat.fromPath(s.path)) {
    case PixFormat.raster:
      return Image.network(
        s.path,
        width: spec.width,
        height: spec.height,
        fit: spec.fit,
        alignment: spec.alignment,
        color: spec.color,
        colorBlendMode: spec.colorBlendMode,
        gaplessPlayback: true,
        frameBuilder: spec.frameBuilder,
        errorBuilder: spec.errorBuilder,
      );
    case PixFormat.svg:
      return PixBytesView(
        id: s.path,
        format: PixFormat.svg,
        spec: spec,
        load: () => XFile(s.path).readAsBytes(),
      );
    case PixFormat.lottie:
      return Lottie.network(
        s.path,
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
      // Picked files on web are extension-less blob URLs: sniff the bytes.
      return PixBytesView(
        id: s.path,
        spec: spec,
        load: () => XFile(s.path).readAsBytes(),
      );
  }
}
