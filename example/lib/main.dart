import 'package:material_ui/material_ui.dart';
import 'package:pixkit/pixkit.dart';

void main() {
  runApp(const PixkitDemoApp());
}

class PixkitDemoApp extends StatelessWidget {
  const PixkitDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'pixkit demo',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      darkTheme: ThemeData(
        colorScheme: .fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
      ),
      home: const DemoPage(),
    );
  }
}

const _svgMarkup =
    '<svg viewBox="0 0 24 24"><path fill="#e91e63" d="M12 21.35l-1.45-1.32C5.4 '
    '15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 '
    '14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 '
    '21.35z"/></svg>';

const _samples = <(String, Object)>[
  ('Network JPG', 'https://picsum.photos/id/237/600/400'),
  (
    'Network GIF',
    'https://upload.wikimedia.org/wikipedia/commons/2/2c/Rotating_earth_%28large%29.gif',
  ),
  ('Network WebP', 'https://www.gstatic.com/webp/gallery/1.webp'),
  (
    'Network SVG',
    'https://dev.w3.org/SVG/tools/svgweb/samples/svg-files/tiger.svg',
  ),
  (
    'Network Lottie',
    'https://raw.githubusercontent.com/xvrh/lottie-flutter/master/example/assets/Mobilo/A.json',
  ),
  ('Asset SVG', 'assets/badge.svg'),
  ('SVG string', _svgMarkup),
  ('Broken URL', 'https://example.invalid/missing.png'),
];

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  PixPickResult? _avatar;
  PixPickResult? _cover;
  PixPickResult? _free;

  void _show(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openGallery(BuildContext context) {
    PixPreview.gallery(
      [for (final (_, source) in _samples) source],
      closeButtonAlignment: AlignmentDirectional.topStart,
      closeButtonBuilder: (context, close) => FilledButton.tonalIcon(
        onPressed: close,
        icon: const Icon(Icons.arrow_back),
        label: const Text('Done'),
      ),
    ).show(context);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('pixkit')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Pick & crop', style: textTheme.titleMedium),
          const SizedBox(height: 12),
          Row(
            children: [
              PixImage.avatar(
                _avatar?.source,
                preview: true,
                recoverLostPick: true,
                onPicked: (r) => setState(() => _avatar = r),
                onPickError: (e) => _show('Could not pick: $e'),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: PixImage(
                    _cover?.source,
                    borderRadius: BorderRadius.circular(16),
                    preview: true,
                    picker: const PixPickerOptions(
                      crop: PixCropOptions(aspectRatio: 16 / 9),
                      labels: PixPickerLabels(title: 'Cover photo'),
                    ),
                    onPicked: (r) => setState(() => _cover = r),
                    onPickError: (e) => _show('Could not pick: $e'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Circle crop  ·  16:9 crop  ·  free crop below',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          PixImage(
            _free?.source,
            height: 200,
            fit: BoxFit.contain,
            borderRadius: BorderRadius.circular(16),
            preview: true,
            picker: const PixPickerOptions(crop: PixCropOptions.free()),
            border: BorderSide(
              color: Theme.of(context).colorScheme.primary,
              width: 2,
            ),
            emptyStyle: PixStateStyle(
              label: 'Upload a photo — any size',
              icon: Icons.cloud_upload_outlined,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPicked: (r) => setState(() => _free = r),
            onPickError: (e) => _show('Could not pick: $e'),
          ),
          if (_avatar != null || _cover != null || _free != null) ...[
            const SizedBox(height: 8),
            Text(
              [
                if (_avatar != null) 'Avatar: ${_avatar!.path}',
                if (_cover != null) 'Cover: ${_cover!.path}',
                if (_free != null) 'Free: ${_free!.path}',
              ].join('\n'),
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 24),
          Text('Shapes & borders', style: textTheme.titleMedium),
          const SizedBox(height: 12),
          const _ShapesDemo(),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Any source, one widget',
                  style: textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: () => _openGallery(context),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('View all'),
              ),
            ],
          ),
          Text(
            'Tap any image to preview. Pinch or double-tap to zoom.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final (label, source) in _samples)
                _Tile(label: label, source: source),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.source});

  final String label;
  final Object source;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: PixImage(
            source,
            fit: BoxFit.contain,
            borderRadius: BorderRadius.circular(12),
            semanticLabel: label,
            preview: true,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _ShapesDemo extends StatelessWidget {
  const _ShapesDemo();

  static const _url = 'https://picsum.photos/id/1027/300/300';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final border = BorderSide(color: scheme.primary, width: 3);
    final shapes = <(String, PixShape)>[
      ('circle', const PixShape.circle()),
      ('rounded', PixShape.rounded(20)),
      ('squircle', PixShape.squircle(24)),
      ('stadium', const PixShape.stadium()),
      ('beveled', PixShape.beveled(18)),
      (
        'star',
        const PixShape.custom(StarBorder(points: 6, innerRadiusRatio: 0.7)),
      ),
    ];

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        for (final (name, shape) in shapes)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PixImage(
                _url,
                width: name == 'stadium' ? 120 : 80,
                height: 80,
                shape: shape,
                border: border,
                preview: true,
              ),
              const SizedBox(height: 4),
              Text(name, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixImage.avatar(
              null,
              size: 80,
              shape: PixShape.squircle(22),
              border: BorderSide(color: scheme.tertiary, width: 2),
              emptyStyle: PixStateStyle(
                label: 'You',
                icon: Icons.person_add_alt_1,
                backgroundColor: scheme.tertiaryContainer,
                foregroundColor: scheme.onTertiaryContainer,
                showLabel: true,
              ),
            ),
            const SizedBox(height: 4),
            Text('custom empty', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ],
    );
  }
}
