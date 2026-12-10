import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixkit/pixkit.dart';

void main() {
  group('PixFormat.fromPath', () {
    test('detects by extension, ignoring query and case', () {
      expect(PixFormat.fromPath('a/b.PNG'), PixFormat.raster);
      expect(PixFormat.fromPath('x.gif'), PixFormat.raster);
      expect(PixFormat.fromPath('https://x.io/a.svg?v=2#f'), PixFormat.svg);
      expect(PixFormat.fromPath('anim.json'), PixFormat.lottie);
      expect(PixFormat.fromPath('anim.lottie'), PixFormat.lottie);
    });

    test('returns null for unknown extensions', () {
      expect(PixFormat.fromPath('https://x.io/image?id=3'), isNull);
      expect(PixFormat.fromPath('blob:abc'), isNull);
    });
  });

  group('PixFormat.fromBytes', () {
    Uint8List b(String s) => Uint8List.fromList(utf8.encode(s));

    test('detects svg, lottie json, dotLottie zip and raster', () {
      expect(PixFormat.fromBytes(b('  <svg xmlns="..."/>')), PixFormat.svg);
      expect(
        PixFormat.fromBytes(b('<?xml version="1.0"?><svg></svg>')),
        PixFormat.svg,
      );
      expect(PixFormat.fromBytes(b('\uFEFF{"v":"5"}')), PixFormat.lottie);
      expect(
        PixFormat.fromBytes(Uint8List.fromList([0x50, 0x4B, 3, 4, 0])),
        PixFormat.lottie,
      );
      expect(
        PixFormat.fromBytes(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47])),
        PixFormat.raster,
      );
      expect(PixFormat.fromBytes(Uint8List(0)), PixFormat.raster);
    });
  });

  group('PixSource.from', () {
    test('network URLs', () {
      final s = PixSource.from('https://x.io/a.png');
      expect(s, isA<NetworkPixSource>());
      expect((s as NetworkPixSource).url, 'https://x.io/a.png');
    });

    test('local paths and file URIs', () {
      expect(PixSource.from('/tmp/a.svg'), const PixSource.file('/tmp/a.svg'));
      expect(
        PixSource.from(r'C:\pics\a.jpg'),
        const PixSource.file(r'C:\pics\a.jpg'),
      );
      expect(PixSource.from('file:///tmp/a.png'), isA<FilePixSource>());
      expect(PixSource.from('blob:http://x/1'), isA<FilePixSource>());
      expect(
        PixSource.from(File('/tmp/b.png')),
        const PixSource.file('/tmp/b.png'),
      );
      expect(
        PixSource.from(XFile('/tmp/c.png')),
        const PixSource.file('/tmp/c.png'),
      );
    });

    test('assets', () {
      expect(
        PixSource.from('assets/logo.svg'),
        const PixSource.asset('assets/logo.svg'),
      );
    });

    test('svg markup', () {
      expect(PixSource.from(' <svg></svg>'), isA<SvgStringPixSource>());
    });

    test('data URIs keep their mime type', () {
      final svg = base64.encode(utf8.encode('<svg></svg>'));
      final s = PixSource.from('data:image/svg+xml;base64,$svg');
      expect(s, isA<MemoryPixSource>());
      expect(s.format, PixFormat.svg);
    });

    test('bytes', () {
      expect(PixSource.from(<int>[1, 2, 3]), isA<MemoryPixSource>());
      final bytes = Uint8List(4);
      expect(PixSource.from(bytes), PixSource.memory(bytes));
    });

    test('rejects bad input', () {
      expect(() => PixSource.from('   '), throwsArgumentError);
      expect(() => PixSource.from('ftp://x/a.png'), throwsArgumentError);
      expect(() => PixSource.from(42), throwsArgumentError);
    });
  });
}
