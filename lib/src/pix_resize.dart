import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Decodes [image] no larger than needed to fill [width] x [height]
/// (physical pixels) with [fit]. Keeps the aspect ratio and never upscales.
@immutable
class PixResizeImage extends ImageProvider<PixResizeKey> {
  const PixResizeImage(
    this.image, {
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final ImageProvider image;
  final int? width;
  final int? height;
  final BoxFit fit;

  /// Decode size for an image of [iw] x [ih], or `null` to keep it as is.
  int? targetWidth(int iw, int ih) {
    final sx = width == null ? null : width! / iw;
    final sy = height == null ? null : height! / ih;
    final scale = switch (fit) {
      BoxFit.none => null,
      BoxFit.fitWidth => sx ?? sy,
      BoxFit.fitHeight => sy ?? sx,
      BoxFit.contain || BoxFit.scaleDown =>
        sx == null || sy == null ? sx ?? sy : math.min(sx, sy),
      BoxFit.cover ||
      BoxFit.fill => sx == null || sy == null ? sx ?? sy : math.max(sx, sy),
    };
    if (scale == null || scale >= 1) return null;
    return math.max(1, (iw * scale).ceil());
  }

  @override
  Future<PixResizeKey> obtainKey(ImageConfiguration configuration) async {
    final key = await image.obtainKey(configuration);
    return PixResizeKey(key, width, height, fit);
  }

  @override
  ImageStreamCompleter loadImage(
    PixResizeKey key,
    ImageDecoderCallback decode,
  ) {
    Future<ui.Codec> resized(
      ui.ImmutableBuffer buffer, {
      ui.TargetImageSizeCallback? getTargetSize,
    }) {
      return decode(
        buffer,
        getTargetSize: (iw, ih) =>
            ui.TargetImageSize(width: targetWidth(iw, ih)),
      );
    }

    return image.loadImage(key.inner, resized);
  }
}

/// Cache key for [PixResizeImage].
@immutable
class PixResizeKey {
  const PixResizeKey(this.inner, this.width, this.height, this.fit);

  final Object inner;
  final int? width;
  final int? height;
  final BoxFit fit;

  @override
  bool operator ==(Object other) =>
      other is PixResizeKey &&
      other.inner == inner &&
      other.width == width &&
      other.height == height &&
      other.fit == fit;

  @override
  int get hashCode => Object.hash(inner, width, height, fit);
}
