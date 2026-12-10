import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'pix_image.dart';
import 'pix_renderer.dart';

/// Builds a custom close button. Call [close] to dismiss.
typedef PixCloseButtonBuilder = Widget Function(
  BuildContext context,
  VoidCallback close,
);

/// Full-screen, zoomable image viewer. Open it with [show].
class PixPreview extends StatefulWidget {
  /// Previews one image.
  PixPreview(
    Object source, {
    super.key,
    this.heroTag,
    this.minScale = 1,
    this.maxScale = 4,
    this.doubleTapScale = 2.5,
    this.backgroundColor = Colors.black,
    this.closeButtonBuilder,
    this.closeButtonAlignment = AlignmentDirectional.topEnd,
    this.showCounter = true,
    this.placeholder,
    this.errorBuilder,
    this.onPageChanged,
    this.swipeToDismiss = true,
  }) : sources = [source],
       initialIndex = 0;

  /// Previews several images. Swipe to move between them.
  const PixPreview.gallery(
    this.sources, {
    super.key,
    this.initialIndex = 0,
    this.heroTag,
    this.minScale = 1,
    this.maxScale = 4,
    this.doubleTapScale = 2.5,
    this.backgroundColor = Colors.black,
    this.closeButtonBuilder,
    this.closeButtonAlignment = AlignmentDirectional.topEnd,
    this.showCounter = true,
    this.placeholder,
    this.errorBuilder,
    this.onPageChanged,
    this.swipeToDismiss = true,
  });

  /// Anything `PixImage` accepts.
  final List<Object> sources;
  final int initialIndex;

  /// Hero tag for the image at [initialIndex].
  final Object? heroTag;
  final double minScale;
  final double maxScale;

  /// Zoom level for double-tap.
  final double doubleTapScale;
  final Color backgroundColor;

  /// Replaces the default close (×) button.
  final PixCloseButtonBuilder? closeButtonBuilder;
  final AlignmentGeometry closeButtonAlignment;

  /// Shows "2 / 5" when there are several images.
  final bool showCounter;
  final WidgetBuilder? placeholder;
  final PixErrorBuilder? errorBuilder;
  final ValueChanged<int>? onPageChanged;

  /// Drag the image up or down to close.
  final bool swipeToDismiss;

  /// Opens this preview full screen.
  Future<void> show(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: null,
        transitionDuration: const Duration(milliseconds: 250),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) => this,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  State<PixPreview> createState() => _PixPreviewState();
}

class _PixPreviewState extends State<PixPreview>
    with SingleTickerProviderStateMixin {
  // Drag distance or fling speed that closes the preview.
  static const _dismissDistance = 120.0;
  static const _dismissVelocity = 800.0;

  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late final AnimationController _snapBack =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 200),
      )..addListener(
        () => setState(() => _dragY = _snapFrom * (1 - _snapBack.value)),
      );
  late int _index = widget.initialIndex;
  bool _zoomed = false;
  double _dragY = 0;
  double _snapFrom = 0;
  bool _closing = false;

  @override
  void dispose() {
    _snapBack.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _close() {
    _closing = true;
    Navigator.of(context).maybePop();
  }

  bool get _canDrag => widget.swipeToDismiss && !_zoomed && !_closing;

  void _onDragUpdate(DragUpdateDetails d) {
    _snapBack.stop();
    setState(() => _dragY += d.delta.dy);
  }

  void _onDragEnd(DragEndDetails d) {
    final speed = d.primaryVelocity ?? 0;
    if (_dragY.abs() > _dismissDistance || speed.abs() > _dismissVelocity) {
      _close();
    } else {
      _snapFrom = _dragY;
      _snapBack.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.sources.length;
    final height = MediaQuery.sizeOf(context).height;
    // 0 at rest, 1 when dragged half the screen.
    final progress = (_dragY.abs() / (height / 2)).clamp(0.0, 1.0);
    final bg = widget.backgroundColor;

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _close},
      child: Focus(
        autofocus: true,
        child: Material(
          color: bg.withValues(alpha: bg.a * (1 - progress)),
          child: Stack(
            children: [
              GestureDetector(
                onVerticalDragUpdate: _canDrag ? _onDragUpdate : null,
                onVerticalDragEnd: _canDrag ? _onDragEnd : null,
                child: Transform.translate(
                  offset: Offset(0, _dragY),
                  child: Transform.scale(
                    scale: 1 - progress * 0.2,
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: count,
                      // Pan the zoomed image instead of changing page.
                      physics: _zoomed
                          ? const NeverScrollableScrollPhysics()
                          : const PageScrollPhysics(),
                      onPageChanged: (i) {
                        setState(() {
                          _index = i;
                          _zoomed = false;
                        });
                        widget.onPageChanged?.call(i);
                      },
                      itemBuilder: (context, i) {
                        Widget image = PixImage(
                          widget.sources[i],
                          fit: BoxFit.contain,
                          placeholder:
                              widget.placeholder ??
                              (_) => const _PreviewLoading(),
                          errorBuilder:
                              widget.errorBuilder ??
                              (_, _) => const _PreviewError(),
                        );
                        if (i == widget.initialIndex &&
                            widget.heroTag != null) {
                          image = Hero(tag: widget.heroTag!, child: image);
                        }
                        return _ZoomablePage(
                          minScale: widget.minScale,
                          maxScale: widget.maxScale,
                          doubleTapScale: widget.doubleTapScale,
                          onZoomChanged: (zoomed) {
                            if (zoomed != _zoomed) {
                              setState(() => _zoomed = zoomed);
                            }
                          },
                          child: image,
                        );
                      },
                    ),
                  ),
                ),
              ),
              Opacity(
                opacity: 1 - progress,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Stack(
                      children: [
                        Align(
                          alignment: widget.closeButtonAlignment,
                          child:
                              widget.closeButtonBuilder?.call(
                                context,
                                _close,
                              ) ??
                              _CloseButton(onPressed: _close),
                        ),
                        if (widget.showCounter && count > 1)
                          Align(
                            alignment: Alignment.topCenter,
                            child: _Counter(text: '${_index + 1} / $count'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pinch, pan and double-tap zoom for one image.
class _ZoomablePage extends StatefulWidget {
  const _ZoomablePage({
    required this.child,
    required this.minScale,
    required this.maxScale,
    required this.doubleTapScale,
    required this.onZoomChanged,
  });

  final Widget child;
  final double minScale;
  final double maxScale;
  final double doubleTapScale;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePage> createState() => _ZoomablePageState();
}

class _ZoomablePageState extends State<_ZoomablePage>
    with SingleTickerProviderStateMixin {
  final _transform = TransformationController();
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  )..addListener(_onAnimate);
  Animation<Matrix4>? _tween;
  Offset _tapPosition = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_onTransform);
  }

  @override
  void dispose() {
    _anim.dispose();
    _transform.dispose();
    super.dispose();
  }

  void _onAnimate() {
    if (_tween != null) _transform.value = _tween!.value;
  }

  void _onTransform() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoomChanged(zoomed);
  }

  void _onDoubleTap() {
    final Matrix4 target;
    if (_zoomed) {
      target = Matrix4.identity();
    } else {
      // Zoom in around the tapped point.
      final s = widget.doubleTapScale;
      target = Matrix4.identity()
        ..translateByDouble(
          -_tapPosition.dx * (s - 1),
          -_tapPosition.dy * (s - 1),
          0,
          1,
        )
        ..scaleByDouble(s, s, 1, 1);
    }
    _tween = Matrix4Tween(
      begin: _transform.value,
      end: target,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _tapPosition = d.localPosition,
      onDoubleTap: _onDoubleTap,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: widget.minScale,
        maxScale: widget.maxScale,
        // Let horizontal swipes reach the PageView when not zoomed.
        panEnabled: _zoomed,
        child: SizedBox.expand(child: widget.child),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
      style: IconButton.styleFrom(
        backgroundColor: Colors.black54,
        foregroundColor: Colors.white,
      ),
      icon: const Icon(Icons.close),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: Colors.white),
      ),
    );
  }
}

class _PreviewLoading extends StatelessWidget {
  const _PreviewLoading();

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator(color: Colors.white70));
}

class _PreviewError extends StatelessWidget {
  const _PreviewError();

  @override
  Widget build(BuildContext context) => const Center(
    child: Icon(Icons.broken_image_outlined, size: 56, color: Colors.white54),
  );
}
