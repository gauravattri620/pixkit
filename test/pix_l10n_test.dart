import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixkit/pixkit.dart';

class _Picker extends ImagePicker {
  @override
  bool supportsImageSource(ImageSource source) => true;
}

const _es = PixLocalizations(
  addPhoto: 'Añadir foto',
  chooseFromGallery: 'Elegir de la galería',
  takePhoto: 'Hacer una foto',
  tapToRetry: 'Toca para reintentar',
  changeImage: 'Cambiar imagen',
);

Widget _app(Widget child, {bool translated = true}) => MaterialApp(
  localizationsDelegates: [
    if (translated) PixLocalizations.delegate((_) => _es),
  ],
  home: Scaffold(body: Center(child: child)),
);

void main() {
  setUp(() => PixPicker.picker = _Picker());

  testWidgets('English without a delegate', (tester) async {
    await tester.pumpWidget(
      _app(
        const PixImage(
          null,
          width: 120,
          height: 120,
          picker: PixPickerOptions(),
        ),
        translated: false,
      ),
    );
    expect(find.text('Add photo'), findsOneWidget);
  });

  testWidgets('translates tiles, sheet and semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        const PixImage(
          null,
          width: 120,
          height: 120,
          picker: PixPickerOptions(),
        ),
      ),
    );
    expect(find.text('Añadir foto'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Cambiar imagen')), findsOneWidget);

    await tester.tap(find.byType(PixImage));
    await tester.pumpAndSettle();
    expect(find.text('Elegir de la galería'), findsOneWidget);
    expect(find.text('Hacer una foto'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('translates the error tile', (tester) async {
    await tester.pumpWidget(
      _app(const PixImage('foo://bad', width: 120, height: 120)),
    );
    expect(find.text('Toca para reintentar'), findsOneWidget);
  });

  testWidgets('widget text beats translations', (tester) async {
    await tester.pumpWidget(
      _app(
        const PixImage(
          null,
          width: 120,
          height: 120,
          picker: PixPickerOptions(labels: PixPickerLabels(gallery: 'Album')),
          emptyStyle: PixStateStyle(label: 'Subir'),
        ),
      ),
    );
    expect(find.text('Subir'), findsOneWidget);
    await tester.tap(find.byType(PixImage));
    await tester.pumpAndSettle();
    expect(find.text('Album'), findsOneWidget);
    expect(find.text('Hacer una foto'), findsOneWidget);
  });
}
