import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixkit/pixkit.dart';

const _svg = '<svg viewBox="0 0 10 10"><rect width="10" height="10"/></svg>';

Widget _app(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

ShapeBorder? _clipShape(WidgetTester tester) {
  final clips = tester.widgetList<ClipPath>(find.byType(ClipPath));
  for (final c in clips) {
    final clipper = c.clipper;
    if (clipper is ShapeBorderClipper) return clipper.shape;
  }
  return null;
}

void main() {
  testWidgets('shape clips to its outline', (tester) async {
    await tester.pumpWidget(
      _app(
        const PixImage(_svg, width: 50, height: 50, shape: PixShape.stadium()),
      ),
    );
    expect(_clipShape(tester), isA<StadiumBorder>());
  });

  testWidgets('borderRadius is a rounded-rectangle shortcut', (tester) async {
    await tester.pumpWidget(
      _app(
        PixImage(
          _svg,
          width: 50,
          height: 50,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
    final shape = _clipShape(tester) as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(12));
  });

  testWidgets('plain rectangle is not clipped', (tester) async {
    await tester.pumpWidget(
      _app(
        const PixImage(
          _svg,
          width: 50,
          height: 50,
          shape: PixShape.rectangle(),
        ),
      ),
    );
    expect(_clipShape(tester), isNull);
  });

  testWidgets('border follows the shape', (tester) async {
    const side = BorderSide(color: Colors.red, width: 3);
    await tester.pumpWidget(
      _app(
        const PixImage(
          _svg,
          width: 50,
          height: 50,
          shape: PixShape.circle(),
          border: side,
        ),
      ),
    );
    final box = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(PixImage),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox && w.position == DecorationPosition.foreground,
        ),
      ),
    );
    final shape = (box.decoration as ShapeDecoration).shape as CircleBorder;
    expect(shape.side, side);
  });

  testWidgets('empty tile uses custom text and colors', (tester) async {
    await tester.pumpWidget(
      _app(
        const PixImage.avatar(
          null,
          size: 60,
          emptyStyle: PixStateStyle(
            label: 'Upload',
            icon: Icons.upload,
            backgroundColor: Colors.amber,
            foregroundColor: Colors.indigo,
            showLabel: true,
          ),
        ),
      ),
    );
    expect(find.text('Upload'), findsOneWidget);
    expect(tester.widget<Icon>(find.byIcon(Icons.upload)).color, Colors.indigo);
    final fill = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(PixEmptyView),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(fill.color, Colors.amber);
  });

  testWidgets('error tile uses custom colors', (tester) async {
    await tester.pumpWidget(
      _app(
        const PixImage(
          'ftp://nope',
          width: 120,
          height: 120,
          errorStyle: PixStateStyle(
            label: 'Oops',
            backgroundColor: Colors.black,
          ),
        ),
      ),
    );
    expect(find.text('Oops'), findsOneWidget);
  });
}
