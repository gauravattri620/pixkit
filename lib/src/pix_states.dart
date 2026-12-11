import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'pix_localizations.dart';

/// Default loading state: a shimmering skeleton.
class PixSkeleton extends StatelessWidget {
  const PixSkeleton({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Fill(
      width: width,
      height: height,
      child: Skeletonizer.zone(
        effect: ShimmerEffect(
          baseColor: scheme.surfaceContainerHighest,
          highlightColor: scheme.surfaceContainerLow,
        ),
        child: const Bone(
          width: double.infinity,
          height: double.infinity,
          borderRadius: BorderRadius.zero,
        ),
      ),
    );
  }
}

/// Look of the empty and error tiles. Unset fields use theme defaults.
@immutable
class PixStateStyle {
  const PixStateStyle({
    this.label,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.textStyle,
    this.iconSize,
    this.showLabel,
  });

  final String? label;
  final IconData? icon;

  /// Tile fill color.
  final Color? backgroundColor;

  /// Icon and text color.
  final Color? foregroundColor;
  final TextStyle? textStyle;
  final double? iconSize;

  /// `null` shows the label only when there's room (96px+).
  final bool? showLabel;
}

/// Default error state. Tappable to retry when [onRetry] is set.
class PixErrorView extends StatelessWidget {
  const PixErrorView({
    super.key,
    this.width,
    this.height,
    this.onRetry,
    this.style = const PixStateStyle(),
  });

  final double? width;
  final double? height;
  final VoidCallback? onRetry;
  final PixStateStyle style;

  @override
  Widget build(BuildContext context) {
    return _StatusTile(
      width: width,
      height: height,
      style: style,
      icon: Icons.broken_image_outlined,
      label: onRetry == null
          ? PixLocalizations.of(context).loadFailed
          : PixLocalizations.of(context).tapToRetry,
      onTap: onRetry,
    );
  }
}

/// Default empty state for a picker with no image yet.
class PixEmptyView extends StatelessWidget {
  const PixEmptyView({
    super.key,
    this.width,
    this.height,
    this.style = const PixStateStyle(),
  });

  final double? width;
  final double? height;
  final PixStateStyle style;

  @override
  Widget build(BuildContext context) {
    return _StatusTile(
      width: width,
      height: height,
      style: style,
      icon: Icons.add_a_photo_outlined,
      label: PixLocalizations.of(context).addPhoto,
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.style,
    required this.icon,
    required this.label,
    this.width,
    this.height,
    this.onTap,
  });

  final PixStateStyle style;

  /// Defaults, used when [style] leaves them unset.
  final IconData icon;
  final String label;
  final double? width;
  final double? height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = style.foregroundColor ?? theme.colorScheme.onSurfaceVariant;
    final text = style.label ?? label;

    final tile = _Fill(
      width: width,
      height: height,
      child: ColoredBox(
        color:
            style.backgroundColor ?? theme.colorScheme.surfaceContainerHighest,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.biggest.shortestSide;
            final iconSize = style.iconSize ?? (side * 0.3).clamp(16.0, 40.0);
            final showLabel = style.showLabel ?? side >= 96;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(style.icon ?? icon, size: iconSize, color: color),
                  if (showLabel && text.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: (theme.textTheme.labelSmall ?? const TextStyle())
                            .copyWith(color: color)
                            .merge(style.textStyle),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );

    return Semantics(
      label: text,
      button: onTap != null,
      child: onTap == null
          ? tile
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: MouseRegion(cursor: SystemMouseCursors.click, child: tile),
            ),
    );
  }
}

/// Fills the given size, or the parent's bounds, or 64px as a last resort.
class _Fill extends StatelessWidget {
  const _Fill({required this.child, this.width, this.height});

  static const _fallback = 64.0;

  final Widget child;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w =
            width ??
            (constraints.hasBoundedWidth ? constraints.maxWidth : _fallback);
        final h =
            height ??
            (constraints.hasBoundedHeight ? constraints.maxHeight : _fallback);
        return SizedBox(width: w, height: h, child: child);
      },
    );
  }
}
