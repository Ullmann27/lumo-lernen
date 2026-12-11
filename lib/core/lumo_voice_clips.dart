import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Pre-produced German Lumo speech. Runtime is entirely offline; no child's
/// text is submitted to the generation service.
///
/// Lumo Frei has a separate verified local catalog. The earlier Sulafat
/// catalog remains intact for explicit legacy tests; it is never silently
/// mixed into the selected voice. Neither catalog enables system TTS.
class LumoVoiceClips {
  LumoVoiceClips._();

  static const String catalogAsset = 'assets/audio/voice/lumo/catalog.json';
  static const String freeCatalogAsset =
      'assets/audio/voice/lumo_free/catalog.json';

  static bool _website = false;
  static bool get website => _website;

  // Select before startup. A missing clip must never change LUMO's voice.
  static void useWebsiteVoice() {
    if (_website) return;
    _website = true;
    _freeClips = null;
    _freeLoading = null;
  }

  static Future<void> _loadWebsite(AssetBundle bundle) async {
    final result = <String, LumoVoiceClip>{};
    for (final name in ['website', 'website_lessons']) {
      try {
        final raw =
            await bundle.loadString('assets/audio/voice/lumo_free/$name.json');
        final data = jsonDecode(raw) as Map<String, dynamic>;
        if (data['variant'] != 'lumo-website-de-v1' ||
            data['model'] != 'eleven_v4' ||
            data['voice_id'] != 'AVYJxaX5Uon5HKPfdVo9' ||
            data['language'] != 'de' ||
            data['asset_directory'] != 'audio/voice/lumo_free') {
          continue;
        }
        final parsed = parseCatalog(raw);
        if (parsed.values.every((c) => c.id.startsWith('web_'))) {
          result.addAll(parsed);
        }
      } catch (e) {
        if (kDebugMode) debugPrint('LUMO Website $name: $e');
      }
    }
    _freeClips = result;
  }

  static Map<String, LumoVoiceClip>? _clips;
  static Map<String, String> _aliases = const {};
  static Future<void>? _loading;
  static Map<String, LumoVoiceClip>? _freeClips;
  static Future<void>? _freeLoading;

  /// Gleiche Normalisierung wie `normalize_key` im Generator.
  static String keyFor(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9äöüß]+'), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .join(' ');

  static Future<void> ensureLoaded([AssetBundle? bundle]) =>
      _loading ??= _load(bundle ?? rootBundle);

  static Future<void> _load(AssetBundle bundle) async {
    try {
      final raw = await bundle.loadString(catalogAsset);
      _clips = parseCatalog(raw);
      final catalog = jsonDecode(raw) as Map<String, dynamic>;
      final aliases = catalog['aliases'] as Map<String, dynamic>? ?? const {};
      _aliases = aliases.map((key, value) => MapEntry(key, value as String));
    } catch (e) {
      _clips = const {};
      if (kDebugMode) debugPrint('[LumoVoiceClips] kein Katalog: $e');
    }
  }

  static Future<void> ensureFreeLoaded([AssetBundle? bundle]) =>
      _freeLoading ??= website
          ? _loadWebsite(bundle ?? rootBundle)
          : _loadFree(bundle ?? rootBundle);

  static Future<void> _loadFree(AssetBundle bundle) async {
    try {
      final raw = await bundle.loadString(freeCatalogAsset);
      final catalog = jsonDecode(raw) as Map<String, dynamic>;
      if (catalog['variant'] != 'lumo-free-supertonic-de-v1' ||
          catalog['preset'] != 'F2' ||
          catalog['speaker_id'] != 1 ||
          catalog['machine_generated'] != true ||
          catalog['asset_directory'] != 'audio/voice/lumo_free') {
        throw const FormatException('Unverified free voice catalog');
      }
      _freeClips = parseCatalog(raw);
      // Independently generated lessons use the same verified F2 profile.
      // An unavailable supplement must never disable the base recordings.
      try {
        final extra = await bundle
            .loadString('assets/audio/voice/lumo_free/principles.json');
        final meta = jsonDecode(extra) as Map<String, dynamic>;
        if (meta['variant'] == catalog['variant'] &&
            meta['preset'] == 'F2' &&
            meta['speaker_id'] == 1 &&
            meta['machine_generated'] == true &&
            meta['asset_directory'] == catalog['asset_directory']) {
          _freeClips = {...parseCatalog(extra), ...?_freeClips};
        }
      } on Exception {
        if (kDebugMode) {
          debugPrint('[LumoVoiceClips] Keine zusätzlichen Tafelaufnahmen');
        }
      }
    } catch (e) {
      _freeClips = const {};
      if (kDebugMode) debugPrint('[LumoVoiceClips] kein freier Katalog: $e');
    }
  }

  @visibleForTesting
  static Map<String, LumoVoiceClip> parseCatalog(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final fps = (json['fps'] as num?)?.toInt() ?? 20;
    final clips = json['clips'] as Map<String, dynamic>;
    final directory = json['asset_directory'] as String? ?? 'audio/voice/lumo';
    if (directory != 'audio/voice/lumo' &&
        directory != 'audio/voice/lumo_free') {
      throw const FormatException('Untrusted voice asset directory');
    }
    for (final data in clips.values) {
      if (!RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(data['id'] as String)) {
        throw const FormatException('Untrusted voice asset identifier');
      }
    }
    return {
      for (final e in clips.entries)
        e.key: LumoVoiceClip(
          id: e.value['id'] as String,
          text: e.value['text'] as String,
          duration: Duration(milliseconds: (e.value['ms'] as num).toInt()),
          envelope: (e.value['env'] as String)
              .codeUnits
              .map((c) => (c - 48).clamp(0, 9) / 9)
              .toList(growable: false),
          fps: fps,
          visemes: e.value['visemes'] as String?,
          wordStarts: (e.value['wordStarts'] as List?)?.cast<int>() ?? const [],
          assetDirectory: directory,
        ),
    };
  }

  @visibleForTesting
  static void debugSetCatalog(Map<String, LumoVoiceClip>? clips) {
    _clips = clips;
    _aliases = const {};
    _loading = clips == null ? null : Future<void>.value();
  }

  /// Clip für genau diesen Text, falls vorhanden und geladen.
  static LumoVoiceClip? lookup(String text) {
    final key = keyFor(text);
    return _clips?[key] ?? _clips?[_aliases[key]];
  }

  static int get count => _clips?.length ?? 0;
  static LumoVoiceClip? freeLookup(String text) => _freeClips?[keyFor(text)];

  /// Complete, in-order recordings of the same words. Never replaces a word,
  /// skips an unrecorded sentence, or borrows a different voice.
  static List<LumoVoiceClip> freeLessonSequence(String text) {
    final exact = freeLookup(text);
    if (exact != null) return [exact];
    if (!website) return const [];
    final parts = text.trim().split(RegExp(r'(?<=[.!?])\s+'));
    if (parts.length < 2 || parts.length > 8) return const [];
    final suffixes = <int, List<LumoVoiceClip>>{parts.length: []};
    for (var start = parts.length - 1; start >= 0; start--) {
      for (var end = parts.length; end > start; end--) {
        final rest = suffixes[end];
        if (rest == null) continue;
        final clip = freeLookup(parts.sublist(start, end).join(' '));
        if (clip != null) {
          suffixes[start] = [clip, ...rest];
          break;
        }
      }
    }
    return suffixes[0] ?? const [];
  }
  static int get freeCount => _freeClips?.length ?? 0;

  @visibleForTesting
  static void debugSetFreeCatalog(Map<String, LumoVoiceClip>? clips) {
    _freeClips = clips;
    _freeLoading = clips == null ? null : Future<void>.value();
  }
}

class LumoVoiceClip {
  const LumoVoiceClip({
    required this.id,
    required this.text,
    required this.duration,
    required this.envelope,
    required this.fps,
    this.assetDirectory = 'audio/voice/lumo',
    this.visemes,
    this.wordStarts = const [],
  });

  final String id;
  final String text;
  final Duration duration;

  /// Lautstärke 0–1 je 1/[fps] Sekunde, steuert Lumos Mund.
  final List<double> envelope;
  final int fps;
  final String assetDirectory;
  final String? visemes;
  final List<int> wordStarts;
  int wordAt(Duration at) {
    if (at >= duration || mouthAt(at) == 0) return -1;
    return wordStarts.lastIndexWhere((start) => start <= at.inMilliseconds);
  }

  String visemeAt(Duration position) {
    final frames = visemes;
    final i = position.inMilliseconds * fps ~/ 1000;
    if (frames == null || i < 0 || i >= frames.length || mouthAt(position) == 0) {
      return 'rest';
    }
    return frames[i] == 'X' ? 'rest' : frames[i];
  }

  /// Pfad relativ zu `assets/` (audioplayers AssetSource).
  String get assetSource => '$assetDirectory/$id.m4a';

  double mouthAt(Duration position) {
    if (envelope.isEmpty) return 0;
    final i = (position.inMilliseconds * fps / 1000).floor();
    if (i < 0 || i >= envelope.length) return 0;
    return envelope[i];
  }
}
