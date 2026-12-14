import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/iq/test_history_queue.dart';
import 'school_grade.dart';
import 'school_test_catalog.dart';

/// Eine beantwortete Aufgabe.
class SchoolItemResult {
  const SchoolItemResult({
    required this.areaId,
    required this.areaTitle,
    required this.subject,
    required this.unit,
    required this.prompt,
    required this.given,
    required this.expected,
    required this.correct,
  });

  final String areaId;
  final String areaTitle;

  /// Lernbereich im Aufgabenbestand (für „Jetzt üben“).
  final String subject;
  final String unit;
  final String prompt;
  final String given;
  final String expected;
  final bool correct;

  Map<String, Object> toJson() => {
        'areaId': areaId,
        'areaTitle': areaTitle,
        'subject': subject,
        'unit': unit,
        'prompt': prompt,
        'given': given,
        'expected': expected,
        'correct': correct,
      };

  static SchoolItemResult? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final areaId = raw['areaId'];
    final areaTitle = raw['areaTitle'];
    final subject = raw['subject'];
    final unit = raw['unit'];
    final correct = raw['correct'];
    if (areaId is! String ||
        areaTitle is! String ||
        subject is! String ||
        unit is! String ||
        correct is! bool) {
      return null;
    }
    return SchoolItemResult(
      areaId: areaId,
      areaTitle: areaTitle,
      subject: subject,
      unit: unit,
      prompt: '${raw['prompt'] ?? ''}',
      given: '${raw['given'] ?? ''}',
      expected: '${raw['expected'] ?? ''}',
      correct: correct,
    );
  }
}

/// Auswertung eines Themenbereichs.
class SchoolAreaResult {
  const SchoolAreaResult({
    required this.id,
    required this.title,
    required this.correct,
    required this.total,
    required this.practiceSubject,
    required this.practiceUnit,
  });

  final String id;
  final String title;
  final int correct;
  final int total;

  /// Thema mit den meisten Fehlern in diesem Bereich (null: alles richtig).
  final String? practiceSubject;
  final String? practiceUnit;

  /// Sicher: mindestens vier Fünftel richtig.
  bool get strong => correct * 5 >= total * 4;

  /// Üben hilft: weniger als die Hälfte richtig.
  bool get weak => correct * 2 < total;
}

/// Ein abgeschlossener Schultest. Die Note ist eine eigene, getrennt
/// gespeicherte Auswertung; Sterne, XP und Lernfortschritt bleiben davon
/// unberührt.
class SchoolTestResult {
  const SchoolTestResult({
    required this.id,
    required this.studentId,
    required this.testKey,
    required this.testId,
    required this.title,
    required this.kind,
    required this.subject,
    required this.grade,
    required this.finishedAt,
    required this.durationMs,
    required this.gradeKeyId,
    required this.mark,
    required this.items,
  });

  /// Wertet beantwortete Aufgaben aus. Ein Punkt je richtiger Aufgabe.
  factory SchoolTestResult.evaluate({
    required String id,
    required String studentId,
    required SchoolTestDefinition test,
    required DateTime finishedAt,
    required int durationMs,
    required List<SchoolItemResult> items,
  }) {
    if (items.isEmpty) throw ArgumentError('A test needs answered items');
    final points = items.where((item) => item.correct).length;
    return SchoolTestResult(
      id: id,
      studentId: studentId,
      testKey: test.key,
      testId: test.id,
      title: test.title,
      kind: test.kind,
      subject: test.subject,
      grade: test.grade,
      finishedAt: finishedAt,
      durationMs: durationMs.clamp(0, 86400000),
      gradeKeyId: SchoolGradeKey.id,
      mark: SchoolGradeKey.markFor(points: points, maxPoints: items.length),
      items: List.unmodifiable(items),
    );
  }

  final String id;
  final String studentId;

  /// Katalogkennung mit Klasse, z. B. `k2-mathe-lernzielkontrolle`.
  final String testKey;
  final String testId;
  final String title;
  final String kind;
  final SchoolTestSubject subject;

  /// Klasse, für die der Test zusammengestellt wurde.
  final int grade;
  final DateTime finishedAt;
  final int durationMs;

  /// Schlüssel, nach dem [mark] vergeben wurde.
  final String gradeKeyId;
  final SchoolMark mark;
  final List<SchoolItemResult> items;

  int get points => items.where((item) => item.correct).length;
  int get maxPoints => items.length;
  int get percent =>
      SchoolGradeKey.percentOf(points: points, maxPoints: maxPoints);

  /// Bereiche in der Reihenfolge des Tests.
  List<SchoolAreaResult> get areas {
    final order = <String>[];
    final byArea = <String, List<SchoolItemResult>>{};
    for (final item in items) {
      if (!byArea.containsKey(item.areaId)) order.add(item.areaId);
      byArea.putIfAbsent(item.areaId, () => []).add(item);
    }
    return [
      for (final id in order)
        () {
          final list = byArea[id]!;
          final misses = <String, int>{};
          final owner = <String, String>{};
          for (final item in list.where((item) => !item.correct)) {
            misses[item.unit] = (misses[item.unit] ?? 0) + 1;
            owner[item.unit] = item.subject;
          }
          String? unit;
          for (final entry in misses.entries) {
            if (unit == null || entry.value > misses[unit]!) unit = entry.key;
          }
          return SchoolAreaResult(
            id: id,
            title: list.first.areaTitle,
            correct: list.where((item) => item.correct).length,
            total: list.length,
            practiceSubject: unit == null ? null : owner[unit],
            practiceUnit: unit,
          );
        }(),
    ];
  }

  Map<String, Object> toJson() => {
        'id': id,
        'studentId': studentId,
        'testKey': testKey,
        'testId': testId,
        'title': title,
        'kind': kind,
        'subject': subject.name,
        'grade': grade,
        'finishedAt': finishedAt.toIso8601String(),
        'durationMs': durationMs,
        'gradeKeyId': gradeKeyId,
        'mark': mark.number,
        'items': [for (final item in items) item.toJson()],
      };

  static SchoolTestResult? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final studentId = raw['studentId'];
    final testKey = raw['testKey'];
    final testId = raw['testId'];
    final title = raw['title'];
    final kind = raw['kind'];
    final subject = SchoolTestSubject.named(raw['subject']);
    final grade = raw['grade'];
    final finishedAt = DateTime.tryParse('${raw['finishedAt']}');
    final durationMs = raw['durationMs'];
    final gradeKeyId = raw['gradeKeyId'];
    final mark = SchoolMark.fromNumber(raw['mark']);
    final rawItems = raw['items'];
    if (id is! String ||
        id.isEmpty ||
        studentId is! String ||
        studentId.isEmpty ||
        testKey is! String ||
        testId is! String ||
        title is! String ||
        kind is! String ||
        subject == null ||
        grade is! int ||
        finishedAt == null ||
        durationMs is! int ||
        gradeKeyId is! String ||
        mark == null ||
        rawItems is! List) {
      return null;
    }
    final items = rawItems
        .map(SchoolItemResult.fromJson)
        .whereType<SchoolItemResult>()
        .toList(growable: false);
    // Eine Note ohne ihre Aufgaben wäre nicht nachvollziehbar.
    if (items.isEmpty || items.length != rawItems.length) return null;
    return SchoolTestResult(
      id: id,
      studentId: studentId,
      testKey: testKey,
      testId: testId,
      title: title,
      kind: kind,
      subject: subject,
      grade: grade.clamp(1, 4),
      finishedAt: finishedAt,
      durationMs: durationMs.clamp(0, 86400000),
      gradeKeyId: gradeKeyId,
      mark: mark,
      items: items,
    );
  }
}

/// Speichert Schultest-Ergebnisse je Kind lokal auf dem Gerät – getrennt von
/// Sternen, XP, Lernfortschritt und den Kurztests.
class SchoolTestRepository {
  const SchoolTestRepository();

  static const _prefix = 'lumo.school_tests.v1.';

  /// So viele Ergebnisse bleiben je Kind erhalten (die neuesten).
  static const keep = 40;

  String _key(String studentId) => _prefix + studentId;

  /// Alle Ergebnisse, ältestes zuerst. Unlesbare Daten ergeben eine leere
  /// Liste und bleiben unangetastet gespeichert.
  Future<List<SchoolTestResult>> loadAll(String studentId) =>
      TestHistoryQueue.run(_key(studentId), () async {
        try {
          return await _read(studentId);
        } catch (_) {
          return const <SchoolTestResult>[];
        }
      });

  Future<List<SchoolTestResult>> _read(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(studentId));
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Invalid school test history');
    }
    final values = decoded.map(SchoolTestResult.fromJson).toList();
    if (values.any((value) => value == null || value.studentId != studentId)) {
      throw const FormatException('Invalid school test result');
    }
    return values.cast<SchoolTestResult>()
      ..sort((a, b) => a.finishedAt.compareTo(b.finishedAt));
  }

  Future<void> save(SchoolTestResult result) =>
      TestHistoryQueue.run(_key(result.studentId), () async {
        if (result.id.isEmpty || result.studentId.isEmpty) {
          throw ArgumentError('A result must keep its test and student identity');
        }
        // Ein unlesbarer Altbestand wird nie überschrieben: Der Lesefehler
        // bricht das Speichern ab, die Seite bietet „Erneut versuchen“ an.
        final current = await _read(result.studentId);
        final next = <SchoolTestResult>[
          ...current.where((item) => item.id != result.id),
          result,
        ]..sort((a, b) => a.finishedAt.compareTo(b.finishedAt));
        final kept =
            next.length > keep ? next.sublist(next.length - keep) : next;
        final prefs = await SharedPreferences.getInstance();
        final ok = await prefs.setString(
          _key(result.studentId),
          jsonEncode(kept.map((item) => item.toJson()).toList(growable: false)),
        );
        if (!ok) {
          throw StateError('Schultest-Ergebnis konnte nicht gespeichert werden');
        }
      });
}
