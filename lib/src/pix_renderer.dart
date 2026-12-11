import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import 'pix_resize.dart';
import 'pix_source.dart';
import 'platform/platform.dart' as platform;

/// Builds the widget shown when an image fails to load.
typedef PixErrorBuilder = Widget Function(BuildContext context, Object error);

/// Display settings shared by every renderer.
@immutable
class PixRenderSpec {
  const PixRenderSpec({
    required this.placeholder,
    required this.error,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.color,
    this.colorBlendMode,
    this.animate = true,
    this.repeat = true,
    this.cacheManager,
    this.devicePixelRatio = 1,
  });

  final WidgetBuilder placeholder;
  final PixErrorBuilder error;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final Color? color;
  final BlendMode? colorBlendMode;
  final bool animate;
  final bool repeat;
  final BaseCacheManager? cacheManager;

  /// Converts [width] and [height] to physical pixels for decoding.
  final double devicePixelRatio;

  BaseCacheManager get cache => cacheManager ?? DefaultCacheManager();

  ColorFilter? get svgColorFilter => color == null
      ? null
      : ColorFilter.mode(color!, colorBlendMode ?? BlendMode.srcIn);

  /// Shows [placeholder] until the first frame is ready, then fades in.
  Widget frameBuilder(
    BuildContext context,
    Widget child,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) {
    if (wasSynchronouslyLoaded) return child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: frame == null
          ? KeyedSubtree(key: const ValueKey(0), child: placeholder(context))
          : KeyedSubtree(key: const ValueKey(1), child: child),
    );
  }

  /// Renders a bitmap, decoded no larger than its display size.
  Widget raster(ImageProvider image) => Image(
    image: resize(image),
    width: width,
    height: height,
    fit: fit,
    alignment: alignment,
    color: color,
    colorBlendMode: colorBlendMode,
    gaplessPlayback: true,
    frameBuilder: frameBuilder,
    errorBuilder: errorBuilder,
  );

  /// Wraps [image] to decode at display size when the size is known.
  ImageProvider resize(ImageProvider image) {
    int? px(double? v) =>
        v == null || !v.isFinite ? null : (v * devicePixelRatio).ceil();
    final w = px(width);
    final h = px(height);
    if ((w == null && h == null) || fit == BoxFit.none) return image;
    return PixResizeImage(image, width: w, height: h, fit: fit);
  }

  Widget errorBuilder(BuildContext context, Object error, StackTrace? _) =>
      this.error(context, error);

  Widget lottieFrameBuilder(
    BuildContext context,
    Widget child,
    LottieComposition? composition,
  ) => composition == null ? placeholder(context) : child;
}

/// Renders any [PixSource].
class PixView extends StatelessWidget {
  const PixView({super.key, required this.source, required this.spec});

  final PixSource source;
  final PixRenderSpec spec;

  @override
  Widget build(BuildContext context) {
    return switch (source) {
      NetworkPixSource s => _network(s),
      AssetPixSource s => _asset(s),
      FilePixSource s => platform.buildFile(s, spec),
      MemoryPixSource s => buildMemory(
        s.bytes,
        s.format ?? PixFormat.fromBytes(s.bytes),
        spec,
      ),
      SvgStringPixSource s => buildSvgString(s.markup, spec),
    };
  }

  Widget _network(NetworkPixSource s) {
    final format = s.format ?? PixFormat.fromPath(s.url);
    if (format == PixFormat.raster) {
      return spec.raster(
        CachedNetworkImageProvider(
          s.url,
          headers: s.headers,
          cacheKey: s.cacheKey,
          cacheManager: spec.cacheManager,
        ),
      );
    }
    // SVG, Lottie or unknown: download through the disk cache, then render.
    return PixBytesView(
      id: '${s.cacheKey ?? s.url}|${s.headers}',
      format: format,
      spec: spec,
      load: () async {
        final file = await spec.cache.getSingleFile(
          s.url,
          key: s.cacheKey ?? s.url,
          headers: s.headers ?? const {},
        );
        return file.readAsBytes();
      },
    );
  }

  Widget _asset(AssetPixSource s) {
    final format = s.format ?? PixFormat.fromPath(s.name);
    switch (format) {
      case PixFormat.raster:
        return spec.raster(AssetImage(s.name, package: s.package));
      case PixFormat.svg:
        return PixBytesView(
          id: s.package == null ? s.name : 'packages/${s.package}/${s.name}',
          format: PixFormat.svg,
          spec: spec,
          load: () async => (await rootBundle.load(
            s.package == null ? s.name : 'packages/${s.package}/${s.name}',
          )).buffer.asUint8List(),
        );
      case PixFormat.lottie:
        return Lottie.asset(
          s.name,
          package: s.package,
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
        final key = s.package == null
            ? s.name
            : 'packages/${s.package}/${s.name}';
        return PixBytesView(
          id: key,
          spec: spec,
          load: () async => (await rootBundle.load(key)).buffer.asUint8List(),
        );
    }
  }
}

/// Renders [bytes] in the given [format].
Widget buildMemory(Uint8List bytes, PixFormat format, PixRenderSpec spec) {
  switch (format) {
    case PixFormat.raster:
      return spec.raster(MemoryImage(bytes));
    case PixFormat.svg:
      return buildSvgString(utf8.decode(bytes, allowMalformed: true), spec);
    case PixFormat.lottie:
      return Lottie.memory(
        bytes,
        width: spec.width,
        height: spec.height,
        fit: spec.fit,
        alignment: spec.alignment,
        animate: spec.animate,
        repeat: spec.repeat,
        frameBuilder: spec.lottieFrameBuilder,
        errorBuilder: spec.errorBuilder,
      );
  }
}

/// Renders SVG markup, fixing a missing size first.
Widget buildSvgString(String markup, PixRenderSpec spec) {
  return SvgPicture.string(
    fixSvgSize(markup),
    width: spec.width,
    height: spec.height,
    fit: spec.fit,
    alignment: spec.alignment,
    colorFilter: spec.svgColorFilter,
    placeholderBuilder: spec.placeholder,
    errorBuilder: spec.errorBuilder,
  );
}

/// Gives an SVG without `viewBox` a full size, so it doesn't render blank.
String fixSvgSize(String markup) {
  final tag = RegExp(r'<svg\b[^>]*>', caseSensitive: false).firstMatch(markup);
  if (tag == null) return markup;
  final open = tag.group(0)!;
  if (RegExp(r'\sviewBox\s*=', caseSensitive: false).hasMatch(open)) {
    return markup;
  }

  double? attr(String name) {
    final m = RegExp('\\s$name\\s*=\\s*["\']\\s*([0-9.]+)\\s*(px)?\\s*["\']')
        .firstMatch(open);
    return m == null ? null : double.tryParse(m.group(1)!);
  }

  final w = attr('width');
  final h = attr('height');
  if (w != null && h != null) return markup;

  // Missing side copies the other one; browser defaults if both are missing.
  final width = w ?? h ?? 300;
  final height = h ?? w ?? 150;
  final fixed = open
      .replaceAll(RegExp(r"""\s(width|height)\s*=\s*("[^"]*"|'[^']*')"""), '')
      .replaceFirst(
        RegExp(r'<svg', caseSensitive: false),
        '<svg width="${_num(width)}" height="${_num(height)}"',
      );
  return markup.replaceRange(tag.start, tag.end, fixed);
}

String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : '$v';

/// Loads bytes once, then renders them with the given or sniffed format.
class PixBytesView extends StatefulWidget {
  const PixBytesView({
    super.key,
    required this.id,
    required this.load,
    required this.spec,
    this.format,
  });

  /// Reloads when this changes.
  final String id;
  final Future<Uint8List> Function() load;
  final PixRenderSpec spec;
  final PixFormat? format;

  @override
  State<PixBytesView> createState() => _PixBytesViewState();
}

class _PixBytesViewState extends State<PixBytesView> {
  late Future<Uint8List> _bytes = widget.load();

  @override
  void didUpdateWidget(PixBytesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) _bytes = widget.load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return widget.spec.error(context, snapshot.error!);
        }
        final bytes = snapshot.data;
        if (bytes == null) return widget.spec.placeholder(context);
        final format = widget.format ?? PixFormat.fromBytes(bytes);
        return buildMemory(bytes, format, widget.spec);
      },
    );
  }
}
