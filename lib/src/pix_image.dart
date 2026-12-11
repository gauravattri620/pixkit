import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:material_ui/material_ui.dart';

import 'pix_localizations.dart';
import 'pix_picker.dart';
import 'pix_preview.dart';
import 'pix_renderer.dart';
import 'pix_shape.dart';
import 'pix_source.dart';
import 'pix_states.dart';

/// Shows any image: network, asset, file, bytes, SVG, GIF or Lottie.
///
/// Pass [picker] to let users tap it to pick (and crop) a new image, and
/// [preview] to open it full screen with zoom.
class PixImage extends StatefulWidget {
  const PixImage(
    this.source, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.shape,
    this.borderRadius,
    this.border,
    this.color,
    this.colorBlendMode,
    this.semanticLabel,
    this.placeholder,
    this.errorBuilder,
    this.emptyBuilder,
    this.emptyStyle = const PixStateStyle(),
    this.errorStyle = const PixStateStyle(),
    this.animate = true,
    this.repeat = true,
    this.cacheManager,
    this.picker,
    this.onPicked,
    this.onPickError,
    this.recoverLostPick = false,
    this.showEditBadge = true,
    this.preview = false,
    this.previewBuilder,
  });

  /// Circular avatar that picks and crops a square image on tap.
  const PixImage.avatar(
    this.source, {
    super.key,
    double size = 96,
    PixShape this.shape = const PixShape.circle(),
    this.border,
    this.semanticLabel,
    this.placeholder,
    this.errorBuilder,
    this.emptyBuilder,
    this.emptyStyle = const PixStateStyle(),
    this.errorStyle = const PixStateStyle(),
    this.cacheManager,
    PixPickerOptions this.picker = const PixPickerOptions(
      crop: PixCropOptions.circle(),
    ),
    this.onPicked,
    this.onPickError,
    this.recoverLostPick = false,
    this.showEditBadge = true,
    this.preview = false,
    this.previewBuilder,
  }) : width = size,
       height = size,
       fit = BoxFit.cover,
       alignment = Alignment.center,
       borderRadius = null,
       color = null,
       colorBlendMode = null,
       animate = true,
       repeat = true;

  /// URL, path, asset name, bytes, data URI, SVG markup, `File`, `XFile`
  /// or [PixSource]. `null` shows the empty state.
  final Object? source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;

  /// Clip shape: circle, rounded, squircle, stadium, beveled or custom.
  final PixShape? shape;

  /// Shortcut for rounded corners. Ignored when [shape] is set.
  final BorderRadiusGeometry? borderRadius;

  /// Border drawn along the shape, e.g. `BorderSide(color: Colors.white, width: 2)`.
  final BorderSide? border;

  /// Tints the image (also recolors SVGs).
  final Color? color;
  final BlendMode? colorBlendMode;
  final String? semanticLabel;

  /// Loading state. Defaults to a shimmer skeleton.
  final WidgetBuilder? placeholder;

  /// Error state. Defaults to an icon with tap-to-retry.
  final PixErrorBuilder? errorBuilder;

  /// Shown when [source] is `null`.
  final WidgetBuilder? emptyBuilder;

  /// Text, icon and colors of the default empty ("Add photo") tile.
  final PixStateStyle emptyStyle;

  /// Text, icon and colors of the default error tile.
  final PixStateStyle errorStyle;

  /// Lottie playback.
  final bool animate;
  final bool repeat;

  /// Disk cache for network images.
  final BaseCacheManager? cacheManager;

  /// Enables tap-to-pick when set.
  final PixPickerOptions? picker;
  final ValueChanged<PixPickResult>? onPicked;

  /// Called on picker errors (e.g. permission denied).
  final ValueChanged<Object>? onPickError;

  /// Android only: on startup, restores a photo that was picked right before
  /// Android closed the app, and reports it through [onPicked].
  /// Turn on for one picker per screen; the photo can only be claimed once.
  final bool recoverLostPick;

  /// Shows a small edit icon when [picker] is set.
  final bool showEditBadge;

  /// Opens a full-screen zoomable preview on tap.
  /// With [picker], adds "View photo" to the picker sheet instead.
  final bool preview;

  /// Customizes the preview. Setting it also enables [preview].
  final PixPreview Function(PixSource source, Object heroTag)? previewBuilder;

  @override
  State<PixImage> createState() => _PixImageState();
}

class _PixImageState extends State<PixImage> {
  PixSource? _source;
  Object? _sourceError;
  PixPickResult? _picked;
  int _attempt = 0;
  bool _picking = false;

  final _heroTag = Object();

  bool get _isPicker => widget.picker != null;

  bool get _canPreview =>
      (widget.preview || widget.previewBuilder != null) &&
      _display != null &&
      _sourceError == null;

  PixSource? get _display => _picked?.source ?? _source;

  @override
  void initState() {
    super.initState();
    _resolve();
    if (_isPicker && widget.recoverLostPick) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _recover());
    }
  }

  @override
  void didUpdateWidget(PixImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source != oldWidget.source) {
      _picked = null;
      _resolve();
    }
  }

  void _resolve() {
    final raw = widget.source;
    try {
      _source = raw == null ? null : PixSource.from(raw);
      _sourceError = null;
    } on ArgumentError catch (e) {
      _source = null;
      _sourceError = e;
    }
  }

  void _retry() {
    final source = _display;
    if (source is NetworkPixSource) {
      CachedNetworkImage.evictFromCache(
        source.url,
        cacheKey: source.cacheKey,
        cacheManager: widget.cacheManager,
      );
    }
    setState(() => _attempt++);
  }

  Future<void> _pick() => _run(
    () => PixPicker.pick(
      context,
      options: widget.picker!,
      onView: _canPreview ? _openPreview : null,
    ),
  );

  Future<void> _recover() => _run(
    () => mounted
        ? PixPicker.recoverLost(context, options: widget.picker!)
        : Future.value(),
  );

  Future<void> _run(Future<PixPickResult?> Function() task) async {
    if (_picking) return;
    _picking = true;
    try {
      final result = await task();
      if (result == null || !mounted) return;
      setState(() => _picked = result);
      widget.onPicked?.call(result);
    } catch (error, stack) {
      if (widget.onPickError != null) {
        widget.onPickError!(error);
      } else {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'pixkit',
          ),
        );
      }
    } finally {
      _picking = false;
    }
  }

  void _openPreview() {
    final source = _display;
    if (source == null) return;
    final preview =
        widget.previewBuilder?.call(source, _heroTag) ??
        PixPreview(source, heroTag: _heroTag);
    preview.show(context);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = widget.height;

    final spec = PixRenderSpec(
      width: w,
      height: h,
      fit: widget.fit,
      alignment: widget.alignment,
      color: widget.color,
      colorBlendMode: widget.colorBlendMode,
      animate: widget.animate,
      repeat: widget.repeat,
      cacheManager: widget.cacheManager,
      devicePixelRatio: MediaQuery.maybeDevicePixelRatioOf(context) ?? 1,
      placeholder:
          widget.placeholder ?? (context) => PixSkeleton(width: w, height: h),
      error:
          widget.errorBuilder ??
          (context, error) => PixErrorView(
            width: w,
            height: h,
            style: widget.errorStyle,
            // In picker mode a tap opens the picker instead.
            onRetry: _isPicker ? null : _retry,
          ),
    );

    final display = _display;
    Widget child;
    if (_sourceError != null) {
      child = spec.error(context, _sourceError!);
    } else if (display == null) {
      child =
          widget.emptyBuilder?.call(context) ??
          (_isPicker
              ? PixEmptyView(width: w, height: h, style: widget.emptyStyle)
              : SizedBox(width: w, height: h));
    } else {
      child = PixView(key: ValueKey(_attempt), source: display, spec: spec);
    }

    child = SizedBox(width: w, height: h, child: child);

    final outline = _outline;
    if (outline != null) {
      child = ClipPath(
        clipper: ShapeBorderClipper(
          shape: outline,
          textDirection: Directionality.maybeOf(context),
        ),
        child: child,
      );
    }
    if (widget.border != null) {
      child = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(
          shape: (outline ?? const RoundedRectangleBorder()).copyWith(
            side: widget.border,
          ),
        ),
        child: child,
      );
    }

    if (widget.semanticLabel != null) {
      child = Semantics(image: true, label: widget.semanticLabel, child: child);
    }

    if (_canPreview) child = Hero(tag: _heroTag, child: child);

    if (!_isPicker) {
      if (!_canPreview) return child;
      return Semantics(
        button: true,
        label: PixLocalizations.of(context).viewImage,
        child: MouseRegion(
          cursor: SystemMouseCursors.zoomIn,
          child: GestureDetector(onTap: _openPreview, child: child),
        ),
      );
    }

    return Semantics(
      button: true,
      label: PixLocalizations.of(context).changeImage,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _pick,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              child,
              if (widget.showEditBadge)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: _EditBadge(size: _badgeSize),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// `null` means a plain rectangle (no clipping).
  OutlinedBorder? get _outline {
    final shape = widget.shape;
    if (shape != null) return shape.isRectangle ? null : shape.outline;
    final radius = widget.borderRadius;
    return radius == null ? null : RoundedRectangleBorder(borderRadius: radius);
  }

  double get _badgeSize {
    final side = [widget.width, widget.height].whereType<double>();
    if (side.isEmpty) return 28;
    final shortest = side.reduce((a, b) => a < b ? a : b);
    return (shortest * 0.28).clamp(20.0, 36.0);
  }
}

class _EditBadge extends StatelessWidget {
  const _EditBadge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primary,
        shape: BoxShape.circle,
        border: Border.all(color: scheme.surface, width: 2),
      ),
      child: Icon(Icons.edit, size: size * 0.5, color: scheme.onPrimary),
    );
  }
}
