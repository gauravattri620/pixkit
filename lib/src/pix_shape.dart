import 'package:material_ui/material_ui.dart';

/// The outline an image is clipped to. The border follows it too.
@immutable
class PixShape {
  /// Any outline, e.g. `PixShape.custom(StarBorder())`.
  const PixShape.custom(this.outline);

  /// Sharp corners.
  const PixShape.rectangle() : outline = const RoundedRectangleBorder();

  /// Same radius on every corner.
  PixShape.rounded(double radius)
    : outline = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      );

  /// Per-corner radius.
  PixShape.roundedCorners(BorderRadiusGeometry radius)
    : outline = RoundedRectangleBorder(borderRadius: radius);

  /// Circle (an oval if the box isn't square).
  const PixShape.circle() : outline = const CircleBorder();

  /// Pill shape: fully rounded short sides.
  const PixShape.stadium() : outline = const StadiumBorder();

  /// Smooth iOS-style rounded square.
  PixShape.squircle(double radius)
    : outline = ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(radius * 2.4),
      );

  /// Cut corners.
  PixShape.beveled(double cut)
    : outline = BeveledRectangleBorder(
        borderRadius: BorderRadius.circular(cut),
      );

  final OutlinedBorder outline;

  /// True for a plain rectangle, which needs no clipping.
  bool get isRectangle =>
      outline is RoundedRectangleBorder &&
      (outline as RoundedRectangleBorder).borderRadius == BorderRadius.zero;

  @override
  bool operator ==(Object other) =>
      other is PixShape && other.outline == outline;

  @override
  int get hashCode => outline.hashCode;
}
