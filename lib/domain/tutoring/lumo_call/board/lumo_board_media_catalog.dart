import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Geprüfter Sachkunde-Medienkatalog der Anruf-Tafel.
///
/// Die Tafel zeigt Bilder NUR über eine Katalog-ID, nie über eine URL. Die
/// Offline-Kernbibliothek besteht aus selbst gezeichneten Vektorgrafiken
/// (Flutter-`CustomPainter`, `lumo_board_graphics.dart`); dafür gibt es keine
/// Fremdlizenz. Die Quellen belegen den Fachinhalt (was gezeichnet ist), nicht
/// das Bild. Die JSON-Kopie für den Server liegt in
/// `assets/lumo_board/media_catalog.json` und wird per Test gleich gehalten.
enum LumoMediaKind { vector, image, video }

enum LumoMediaAvailability { offline, remote }

enum LumoMediaReview { approved, pending }

class LumoMediaSource {
  const LumoMediaSource(this.title, this.url);
  final String title;
  final String url;
  Map<String, Object?> toJson() => {'title': title, 'url': url};
}

class LumoMediaEntry {
  const LumoMediaEntry({
    required this.id,
    required this.title,
    required this.topic,
    required this.kind,
    required this.availability,
    required this.gradeMin,
    required this.gradeMax,
    required this.sources,
    required this.license,
    required this.attribution,
    required this.review,
    required this.reviewNote,
    required this.altText,
    this.sha256,
    this.bytes,
  });

  final String id, title, topic;
  final LumoMediaKind kind;
  final LumoMediaAvailability availability;

  /// Schulstufe 1–4 (Volksschule).
  final int gradeMin, gradeMax;
  final List<LumoMediaSource> sources;
  final String license, attribution;
  final LumoMediaReview review;
  final String reviewNote, altText;

  /// Pflicht für `remote`: erwarteter SHA-256 der geprüften Datei.
  final String? sha256;
  final int? bytes;

  bool get approved =>
      review == LumoMediaReview.approved &&
      license.isNotEmpty &&
      attribution.isNotEmpty &&
      sources.isNotEmpty &&
      (availability == LumoMediaAvailability.offline || sha256 != null);

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'topic': topic,
        'kind': kind.name,
        'availability': availability.name,
        'gradeMin': gradeMin,
        'gradeMax': gradeMax,
        'sources': [for (final s in sources) s.toJson()],
        'license': license,
        'attribution': attribution,
        'review': review.name,
        'reviewNote': reviewNote,
        'altText': altText,
        if (sha256 != null) 'sha256': sha256,
        if (bytes != null) 'bytes': bytes,
      };
}

const _ownLicense = 'Eigene Vektorgrafik im App-Code (LUMO Lernen, Heinz Ullmann); '
    'keine Fremdlizenz';
const _ownAttribution = 'Gezeichnet für LUMO Lernen (Flutter CustomPainter)';
const _lehrplan = LumoMediaSource('Lehrplan der Volksschule (RIS, Sachunterricht)',
    'https://www.ris.bka.gv.at/GeltendeFassung.wxe?Abfrage=Bundesnormen&Gesetzesnummer=10009275');
const _keimung = LumoMediaSource('Keimung – Wikipedia (Voraussetzungen: Wasser, Wärme, Sauerstoff)',
    'https://de.wikipedia.org/wiki/Keimung');
const _frucht = LumoMediaSource('Frucht – Wikipedia (Früchte nur bei Bedecktsamern)',
    'https://de.wikipedia.org/wiki/Frucht');
const _nacktsamer = LumoMediaSource('Nacktsamige Pflanzen – Wikipedia',
    'https://de.wikipedia.org/wiki/Nacktsamer');
const _rosskastanie = LumoMediaSource(
    'Gewöhnliche Rosskastanie – Wikipedia (Kapselfrucht mit 1–3 Samen)',
    'https://de.wikipedia.org/wiki/Gew%C3%B6hnliche_Rosskastanie');

const _reviewed = 'Fachinhalt am 8.12.2026 von Bot 3 gegen die Quellen geprüft; '
    'pädagogische Abnahme durch eine Lehrkraft offen';

class LumoBoardMediaCatalog {
  const LumoBoardMediaCatalog(this.entries);

  final List<LumoMediaEntry> entries;

  static final idPattern = RegExp(r'^[a-z0-9]+(\.[a-z0-9_]+){1,5}$');

  LumoMediaEntry? byId(String id) {
    for (final e in entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
        'schema': 'lumo.media.v1',
        'entries': [for (final e in entries) e.toJson()],
      };

  /// Offline-Kernbibliothek + angemeldete, noch nicht geprüfte Medien.
  static const core = LumoBoardMediaCatalog([
    LumoMediaEntry(
      id: 'sachkunde.pflanze.keimung',
      title: 'Vom Samen zur Pflanze',
      topic: 'Pflanzen: Keimen und Wachsen',
      kind: LumoMediaKind.vector,
      availability: LumoMediaAvailability.offline,
      gradeMin: 1,
      gradeMax: 4,
      sources: [_keimung, _lehrplan],
      license: _ownLicense,
      attribution: _ownAttribution,
      review: LumoMediaReview.approved,
      reviewNote: _reviewed,
      altText: 'Ein Samen in der Erde, daraus wachsen Wurzel, Keimling und '
          'eine junge Pflanze',
    ),
    LumoMediaEntry(
      id: 'sachkunde.pflanze.teile',
      title: 'Teile einer Pflanze',
      topic: 'Pflanzen: Aufbau',
      kind: LumoMediaKind.vector,
      availability: LumoMediaAvailability.offline,
      gradeMin: 1,
      gradeMax: 4,
      sources: [_lehrplan],
      license: _ownLicense,
      attribution: _ownAttribution,
      review: LumoMediaReview.approved,
      reviewNote: _reviewed,
      altText: 'Blühende Pflanze mit Wurzel, Stängel, Blatt und Blüte',
    ),
    LumoMediaEntry(
      id: 'sachkunde.baum.rosskastanie',
      title: 'Rosskastanie: Frucht und Samen',
      topic: 'Bäume: Früchte und Samen',
      kind: LumoMediaKind.vector,
      availability: LumoMediaAvailability.offline,
      gradeMin: 1,
      gradeMax: 4,
      sources: [_rosskastanie, _frucht],
      license: _ownLicense,
      attribution: _ownAttribution,
      review: LumoMediaReview.approved,
      reviewNote: _reviewed,
      altText: 'Aufgeplatzte stachelige Kapsel der Rosskastanie mit einem '
          'braunen glänzenden Samen',
    ),
    LumoMediaEntry(
      id: 'sachkunde.baum.apfelbaum',
      title: 'Apfelbaum mit Äpfeln',
      topic: 'Bäume: Obstbäume',
      kind: LumoMediaKind.vector,
      availability: LumoMediaAvailability.offline,
      gradeMin: 1,
      gradeMax: 4,
      sources: [_frucht, _lehrplan],
      license: _ownLicense,
      attribution: _ownAttribution,
      review: LumoMediaReview.approved,
      reviewNote: _reviewed,
      altText: 'Laubbaum mit roten Äpfeln',
    ),
    LumoMediaEntry(
      id: 'sachkunde.baum.bluete_frucht',
      title: 'Aus der Blüte wird die Frucht',
      topic: 'Bäume: Frucht im botanischen Sinn',
      kind: LumoMediaKind.vector,
      availability: LumoMediaAvailability.offline,
      gradeMin: 3,
      gradeMax: 4,
      sources: [_frucht],
      license: _ownLicense,
      attribution: _ownAttribution,
      review: LumoMediaReview.approved,
      reviewNote: _reviewed,
      altText: 'Blüte, Pfeil, Frucht mit Samen im Inneren',
    ),
    LumoMediaEntry(
      id: 'sachkunde.baum.nadelbaum_zapfen',
      title: 'Nadelbaum mit Zapfen',
      topic: 'Bäume: Nacktsamer',
      kind: LumoMediaKind.vector,
      availability: LumoMediaAvailability.offline,
      gradeMin: 3,
      gradeMax: 4,
      sources: [_nacktsamer, _frucht],
      license: _ownLicense,
      attribution: _ownAttribution,
      review: LumoMediaReview.approved,
      reviewNote: _reviewed,
      altText: 'Nadelbaum mit Zapfen; die Samen liegen frei an den Schuppen',
    ),
    // Angemeldet, aber NICHT freigegeben: Es gibt noch kein geprüftes,
    // einzeln lizenziertes Video. Keine bezahlten Render ohne Heinz' Ja.
    LumoMediaEntry(
      id: 'sachkunde.pflanze.keimung_zeitraffer',
      title: 'Keimung im Zeitraffer (Video)',
      topic: 'Pflanzen: Keimen und Wachsen',
      kind: LumoMediaKind.video,
      availability: LumoMediaAvailability.remote,
      gradeMin: 1,
      gradeMax: 4,
      sources: [_keimung],
      license: '',
      attribution: '',
      review: LumoMediaReview.pending,
      reviewNote: 'Kein geprüftes Video vorhanden; Lizenz, Quelle und SHA-256 '
          'fehlen. Bis dahin zeigt die Tafel sachkunde.pflanze.keimung.',
      altText: 'Zeitraffer: Bohne keimt in Erde',
    ),
  ]);
}

/// Lädt ein freigegebenes Remote-Medium. Die Anfrage darf nur die
/// Katalog-ID enthalten, nie Text, Stimme oder Bild des Kindes.
abstract class LumoBoardMediaFetcher {
  Future<Uint8List?> fetch(String mediaId);
}

sealed class LumoMediaResolution {
  const LumoMediaResolution(this.entry);
  final LumoMediaEntry? entry;
}

/// In der App gezeichnet (Offline-Kernbibliothek).
final class LumoMediaVector extends LumoMediaResolution {
  const LumoMediaVector(LumoMediaEntry super.entry);
}

/// Geprüfte Bytes aus dem Cache.
final class LumoMediaBytes extends LumoMediaResolution {
  const LumoMediaBytes(LumoMediaEntry super.entry, this.bytes);
  final Uint8List bytes;
}

/// Offline-Ersatzgrafik (unbekannt, nicht freigegeben, nicht geladen,
/// Prüfsumme falsch).
final class LumoMediaFallback extends LumoMediaResolution {
  const LumoMediaFallback(super.entry, this.reason);
  final String reason;
}

/// Kleiner LRU-Cache (Standard 20 MB) für geprüfte Remote-Medien.
class LumoBoardMediaLibrary {
  LumoBoardMediaLibrary(
      {this.catalog = LumoBoardMediaCatalog.core,
      this.fetcher,
      this.maxCacheBytes = 20 * 1024 * 1024});

  final LumoBoardMediaCatalog catalog;
  final LumoBoardMediaFetcher? fetcher;
  final int maxCacheBytes;
  final _cache = <String, Uint8List>{};
  int _cacheBytes = 0;

  int get cacheBytes => _cacheBytes;
  Iterable<String> get cachedIds => _cache.keys;

  /// Sofortige Auflösung ohne Netz.
  LumoMediaResolution resolveNow(String mediaId) {
    final entry = catalog.byId(mediaId);
    if (entry == null) return const LumoMediaFallback(null, 'unbekannt');
    if (!entry.approved) return LumoMediaFallback(entry, 'nicht freigegeben');
    if (entry.availability == LumoMediaAvailability.offline) {
      return LumoMediaVector(entry);
    }
    final hit = _cache.remove(mediaId);
    if (hit != null) {
      _cache[mediaId] = hit; // als zuletzt benutzt markieren
      return LumoMediaBytes(entry, hit);
    }
    return LumoMediaFallback(entry, 'noch nicht geladen');
  }

  /// Lädt nach, prüft SHA-256 gegen den Katalog und legt in den Cache.
  Future<LumoMediaResolution> resolve(String mediaId) async {
    final now = resolveNow(mediaId);
    final entry = now.entry;
    if (now is! LumoMediaFallback || entry == null || !entry.approved) {
      return now;
    }
    final f = fetcher;
    if (f == null) return LumoMediaFallback(entry, 'offline');
    Uint8List? bytes;
    try {
      bytes = await f.fetch(mediaId);
    } on Object {
      bytes = null;
    }
    if (bytes == null) return LumoMediaFallback(entry, 'offline');
    if (sha256.convert(bytes).toString() != entry.sha256) {
      return LumoMediaFallback(entry, 'Prüfsumme falsch');
    }
    if (bytes.length > maxCacheBytes) return LumoMediaBytes(entry, bytes);
    _cache[mediaId] = bytes;
    _cacheBytes += bytes.length;
    while (_cacheBytes > maxCacheBytes && _cache.isNotEmpty) {
      final oldest = _cache.keys.first;
      _cacheBytes -= _cache.remove(oldest)!.length;
    }
    return LumoMediaBytes(entry, bytes);
  }
}
