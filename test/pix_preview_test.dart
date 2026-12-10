import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixkit/pixkit.dart';

const _svg = '<svg viewBox="0 0 10 10"><rect width="10" height="10"/></svg>';

Widget _app(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('tap opens the preview and × closes it', (tester) async {
    await tester.pumpWidget(
      _app(const PixImage(_svg, width: 60, height: 60, preview: true)),
    );
    await tester.tap(find.byType(PixImage));
    await tester.pumpAndSettle();
    expect(find.byType(PixPreview), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(PixPreview), findsNothing);
  });

  testWidgets('custom close button', (tester) async {
    await tester.pumpWidget(
      _app(
        PixImage(
          _svg,
          width: 60,
          height: 60,
          previewBuilder: (source, tag) => PixPreview(
            source,
            heroTag: tag,
            closeButtonBuilder: (context, close) =>
                TextButton(onPressed: close, child: const Text('Done')),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(PixImage));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsNothing);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(PixPreview), findsNothing);
  });

  testWidgets('gallery shows a counter and swipes', (tester) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                const PixPreview.gallery([_svg, _svg, _svg]).show(context),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
  });

  testWidgets('double-tap zooms and locks paging', (tester) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                const PixPreview.gallery([_svg, _svg]).show(context),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    PageView pageView() => tester.widget<PageView>(find.byType(PageView));
    expect(pageView().physics, isA<PageScrollPhysics>());

    final center = tester.getCenter(find.byType(InteractiveViewer).first);
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(center);
    await tester.pumpAndSettle();
    expect(pageView().physics, isA<NeverScrollableScrollPhysics>());
  });

  testWidgets('picker + preview adds "View photo" to the sheet', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const PixImage.avatar(_svg, preview: true)));
    await tester.tap(find.byType(PixImage));
    await tester.pumpAndSettle();

    await tester.tap(find.text('View photo'));
    await tester.pumpAndSettle();
    expect(find.byType(PixPreview), findsOneWidget);
  });

  Future<void> openPreview(WidgetTester tester, {bool swipe = true}) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                PixPreview(_svg, swipeToDismiss: swipe).show(context),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('swipe down closes the preview', (tester) async {
    await openPreview(tester);
    await tester.drag(find.byType(PageView), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.byType(PixPreview), findsNothing);
  });

  testWidgets('short drag snaps back', (tester) async {
    await openPreview(tester);
    await tester.timedDrag(
      find.byType(PageView),
      const Offset(0, 40),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PixPreview), findsOneWidget);
  });

  testWidgets('swipeToDismiss: false keeps it open', (tester) async {
    await openPreview(tester, swipe: false);
    await tester.drag(find.byType(PageView), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.byType(PixPreview), findsOneWidget);
  });
}
