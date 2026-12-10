import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'platform/platform.dart' as platform;

/// How an image is decoded and drawn.
enum PixFormat {
  /// PNG, JPEG, GIF, WebP, BMP, ICO (and HEIC where the OS supports it).
  raster,

  /// SVG vector image.
  svg,

  /// Lottie animation (`.json` or `.lottie`).
  lottie;

  /// Detects the format from a file extension, or `null` if unknown.
  static PixFormat? fromPath(String path) {
    var p = path.toLowerCase();
    final cut = p.indexOf(RegExp(r'[?#]'));
    if (cut != -1) p = p.substring(0, cut);
    if (p.endsWith('.svg')) return PixFormat.svg;
    if (p.endsWith('.json') || p.endsWith('.lottie')) return PixFormat.lottie;
    if (_rasterExtensions.any(p.endsWith)) return PixFormat.raster;
    return null;
  }

  /// Detects the format from the first bytes of a file.
  static PixFormat fromBytes(Uint8List bytes) {
    // Zip header: dotLottie archive.
    if (bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        bytes[2] == 0x03 &&
        bytes[3] == 0x04) {
      return PixFormat.lottie;
    }

    var i = 0;
    if (bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF) {
      i = 3; // Skip UTF-8 BOM.
    }
    while (i < bytes.length && _isWhitespace(bytes[i])) {
      i++;
    }
    if (i >= bytes.length) return PixFormat.raster;

    if (bytes[i] == 0x7B) return PixFormat.lottie; // '{'
    if (bytes[i] == 0x3C) {
      // '<'
      final end = (i + 1024).clamp(0, bytes.length);
      final head = latin1.decode(bytes.sublist(i, end)).toLowerCase();
      if (head.contains('<svg')) return PixFormat.svg;
    }
    return PixFormat.raster;
  }

  /// Detects the format from a MIME type, or `null` if unknown.
  static PixFormat? fromMimeType(String? mimeType) {
    final m = mimeType?.toLowerCase();
    if (m == null || m.isEmpty) return null;
    if (m.startsWith('image/svg')) return PixFormat.svg;
    if (m.contains('json') || m.contains('lottie')) return PixFormat.lottie;
    if (m.startsWith('image/')) return PixFormat.raster;
    return null;
  }

  static const _rasterExtensions = [
    '.png', '.jpg', '.jpeg', '.gif', '.webp', '.bmp', '.wbmp', '.ico', //
    '.heic', '.heif', '.avif',
  ];

  static bool _isWhitespace(int b) =>
      b == 0x20 || b == 0x09 || b == 0x0A || b == 0x0D;
}

/// Where an image comes from.
@immutable
sealed class PixSource {
  const PixSource({this.format});

  /// Raster, SVG or Lottie from an HTTP(S) URL. Raster is cached on disk.
  const factory PixSource.network(
    String url, {
    Map<String, String>? headers,
    String? cacheKey,
    PixFormat? format,
  }) = NetworkPixSource;

  /// Raster, SVG or Lottie from the app's assets.
  const factory PixSource.asset(
    String name, {
    String? package,
    PixFormat? format,
  }) = AssetPixSource;

  /// Raster, SVG or Lottie from a local file path (on web, loaded as a URL).
  const factory PixSource.file(String path, {PixFormat? format}) =
      FilePixSource;

  /// Raster, SVG or Lottie from bytes in memory.
  const factory PixSource.memory(Uint8List bytes, {PixFormat? format}) =
      MemoryPixSource;

  /// SVG from a raw markup string.
  const factory PixSource.svgString(String markup) = SvgStringPixSource;

  /// Detects the source type from [value]: URL, path, asset, bytes, data URI,
  /// SVG markup, `File`, `XFile` or `CroppedFile`.
  factory PixSource.from(Object value) {
    if (value is PixSource) return value;
    if (value is Uint8List) return PixSource.memory(value);
    if (value is List<int>) return PixSource.memory(Uint8List.fromList(value));
    if (value is Uri) return _fromUri(value, value.toString());
    if (value is String) return _fromString(value);

    final fromPlatform = platform.sourceFromPlatformObject(value);
    if (fromPlatform != null) return fromPlatform;

    // XFile and CroppedFile share no common type, but both have `path`.
    final path = _tryReadPath(value);
    if (path != null) return PixSource.file(path);

    throw ArgumentError.value(
      value,
      'value',
      'Unsupported image source type ${value.runtimeType}',
    );
  }

  /// Forced format. `null` means auto-detect.
  final PixFormat? format;

  static PixSource _fromString(String raw) {
    final value = raw.trim();
    if (value.isEmpty) {
      throw ArgumentError.value(raw, 'value', 'Image source is empty');
    }

    final lower = value.toLowerCase();
    if (lower.startsWith('<svg') || lower.startsWith('<?xml')) {
      return PixSource.svgString(value);
    }
    if (_isWindowsPath(value) || value.startsWith('/')) {
      return PixSource.file(value);
    }

    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) return _fromUri(uri, value);
    return PixSource.asset(value);
  }

  static PixSource _fromUri(Uri uri, String original) {
    switch (uri.scheme.toLowerCase()) {
      case 'http':
      case 'https':
        return PixSource.network(original);
      case 'blob':
        return PixSource.file(original);
      case 'file':
        return PixSource.file(uri.toFilePath());
      case 'data':
        final data = uri.data!;
        return PixSource.memory(
          data.contentAsBytes(),
          format: PixFormat.fromMimeType(data.mimeType),
        );
      default:
        throw ArgumentError.value(
          original,
          'value',
          'Unsupported URI scheme "${uri.scheme}"',
        );
    }
  }

  static bool _isWindowsPath(String s) =>
      RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(s) || s.startsWith(r'\\');

  static String? _tryReadPath(Object value) {
    try {
      final path = (value as dynamic).path;
      return path is String && path.isNotEmpty ? path : null;
    } on NoSuchMethodError {
      return null;
    }
  }
}

/// See [PixSource.network].
final class NetworkPixSource extends PixSource {
  const NetworkPixSource(this.url, {this.headers, this.cacheKey, super.format});

  final String url;
  final Map<String, String>? headers;

  /// Disk cache key. Defaults to [url].
  final String? cacheKey;

  @override
  bool operator ==(Object other) =>
      other is NetworkPixSource &&
      other.url == url &&
      other.cacheKey == cacheKey &&
      other.format == format &&
      mapEquals(other.headers, headers);

  @override
  int get hashCode => Object.hash(url, cacheKey, format);

  @override
  String toString() => 'PixSource.network($url)';
}

/// See [PixSource.asset].
final class AssetPixSource extends PixSource {
  const AssetPixSource(this.name, {this.package, super.format});

  final String name;
  final String? package;

  @override
  bool operator ==(Object other) =>
      other is AssetPixSource &&
      other.name == name &&
      other.package == package &&
      other.format == format;

  @override
  int get hashCode => Object.hash(name, package, format);

  @override
  String toString() => 'PixSource.asset($name)';
}

/// See [PixSource.file].
final class FilePixSource extends PixSource {
  const FilePixSource(this.path, {super.format});

  final String path;

  @override
  bool operator ==(Object other) =>
      other is FilePixSource && other.path == path && other.format == format;

  @override
  int get hashCode => Object.hash(path, format);

  @override
  String toString() => 'PixSource.file($path)';
}

/// See [PixSource.memory].
final class MemoryPixSource extends PixSource {
  const MemoryPixSource(this.bytes, {super.format});

  final Uint8List bytes;

  // Compares by identity (like MemoryImage) to keep rebuilds cheap.
  @override
  bool operator ==(Object other) =>
      other is MemoryPixSource &&
      identical(other.bytes, bytes) &&
      other.format == format;

  @override
  int get hashCode => Object.hash(identityHashCode(bytes), format);

  @override
  String toString() => 'PixSource.memory(${bytes.length} bytes)';
}

/// See [PixSource.svgString].
final class SvgStringPixSource extends PixSource {
  const SvgStringPixSource(this.markup) : super(format: PixFormat.svg);

  final String markup;

  @override
  bool operator ==(Object other) =>
      other is SvgStringPixSource && other.markup == markup;

  @override
  int get hashCode => markup.hashCode;

  @override
  String toString() => 'PixSource.svgString(${markup.length} chars)';
}
