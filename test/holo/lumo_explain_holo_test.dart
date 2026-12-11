import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/explain/lumo_task_explainer.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_explain_panel.dart';
import 'package:lumo_lernen/widgets/holo/lumo_explain_holo.dart';

import '../explain/explain_catalog.dart';

/// Je Einheit die ersten Aufgaben, deren Erklärung ein Bild mitbringt.
List<(ExplainInput, LumoTaskExplanation)> _withPicture(String subject,
    {int perUnit = 2}) {
  final explainer = LumoTaskExplainer();
  final seen = <String, int>{};
  final out = <(ExplainInput, LumoTaskExplanation)>[];
  for (final task in catalogSample(subject)) {
    final key = '${task.grade} ${task.unit}';
    if ((seen[key] ?? 0) >= perUnit) continue;
    final e = explainer.explain(task);
    if (e?.model == null) continue;
    seen[key] = (seen[key] ?? 0) + 1;
    out.add((task, e!));
  }
  return out;
}

Future<void> _show(WidgetTester tester, Widget child,
    {required Size size, double textScale = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  ));
  await tester.pump();
}

void main() {
  testWidgets('jedes Mathematik-Bild zeichnet ohne Fehler, auch schmal und groß',
      (tester) async {
    final sample = _withPicture('Mathematik');
    expect(sample.length, greaterThan(100));
    final kinds = {for (final (_, e) in sample) e.model.runtimeType};
    expect(kinds.length, greaterThanOrEqualTo(8), reason: '$kinds');
    for (final (size, scale) in [
      (const Size(412, 915), 1.0),
      (const Size(280, 740), 2.0),
    ]) {
      for (final (task, e) in sample) {
        await _show(
          tester,
          Padding(
            padding: const EdgeInsets.all(12),
            child: LumoExplainHolo(model: e.model!, quiet: true),
          ),
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull,
            reason: '${task.unit}: ${task.prompt} bei $size');
        expect(find.byKey(const ValueKey('lumo-explain-holo')), findsOneWidget);
      }
    }
  });

  testWidgets(
      'Zahlenvergleich bis 999 wird mit Platten, Stangen und Würfeln gelegt',
      (tester) async {
    double pictureHeight() => tester
        .getSize(find.descendant(
            of: find.byKey(const ValueKey('lumo-explain-holo')),
            matching: find.byType(CustomPaint)).last)
        .height;
    final heights = <String, double>{};
    for (final (left, right) in const [
      ('343', '362'),
      ('47', '52'),
      ('7', '12'),
      ('999', '99'),
      ('3', '8'),
      ('48 + 37', '86'),
      ('1200', '999'),
    ]) {
      for (final (size, scale) in [
        (const Size(412, 915), 1.0),
        (const Size(280, 740), 2.0),
      ]) {
        await _show(
          tester,
          Padding(
            padding: const EdgeInsets.all(12),
            child: LumoExplainHolo(
                model: CompareModel(left, right), quiet: true),
          ),
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull,
            reason: '$left und $right bei $size');
        heights['$left|$right'] = pictureHeight();
      }
    }
    // Mit Material braucht das Bild mehr Höhe als die reine Zahlenkarte.
    final plain = heights['3|8']!;
    expect(heights['48 + 37|86'], plain);
    expect(heights['1200|999'], plain);
    for (final pair in ['343|362', '47|52', '7|12', '999|99']) {
      expect(heights[pair], greaterThan(plain + 40), reason: pair);
    }
    expect(LumoExplainHolo.describe(const CompareModel('343', '362')),
        contains('Hunderter, Zehner und Einer'));
    expect(LumoExplainHolo.describe(const CompareModel('3', '8')),
        'Vergleich: 3 und 8');
  });

  test('die Bildbeschreibung für Vorleser nennt nie die Lösung', () {
    for (final subject in ['Mathematik']) {
      for (final (task, e) in _withPicture(subject, perUnit: 6)) {
        final answer = task.answer.trim();
        if (answer.length < 2 || task.prompt.contains(answer)) continue;
        final label = LumoExplainHolo.describe(e.model!);
        final named = RegExp('(?<![\\d,])${RegExp.escape(answer)}(?![\\d,])')
            .hasMatch(label);
        // Stehen alle Antwortkarten im Bild, darf die richtige dabei sein.
        final amongCards = task.choices
            .any((card) => card.trim() != answer && label.contains(card.trim()));
        expect(named && !amongCards, isFalse,
            reason: '${task.unit}: ${task.prompt} → $label');
      }
    }
  });

  testWidgets('Erklärfeld: Weg, Tipp, Anker und Bild; die Probe erst in Stufe 3',
      (tester) async {
    final (task, e) = _withPicture('Mathematik')
        .firstWhere((pair) => pair.$1.unit == 'Flächeninhalt');
    for (final (size, scale) in [
      (const Size(412, 915), 1.0),
      (const Size(280, 740), 2.0),
    ]) {
      for (var level = 1; level <= 3; level++) {
        await _show(
          tester,
          Padding(
            padding: const EdgeInsets.all(12),
            child: LumoExplainPanel(
                text: e.step(level), level: level, explanation: e, quiet: true),
          ),
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull,
            reason: '${task.prompt} Stufe $level bei $size');
        expect(find.text('Lumos Weg: ${e.way}'), findsOneWidget);
        expect(
            tester
                .widget<Text>(
                    find.byKey(const ValueKey('lumo-explain-panel-text')))
                .data,
            e.step(level));
        for (final anchor in e.anchors) {
          expect(find.text(anchor), findsOneWidget);
        }
        expect(find.byKey(const ValueKey('lumo-explain-holo')), findsOneWidget);
        expect(find.byKey(const ValueKey('lumo-explain-panel-check')),
            level == 3 ? findsOneWidget : findsNothing);
      }
    }
  });

  testWidgets('ein bewährter Tipp bekommt keine Weg-Überschrift',
      (tester) async {
    final (_, e) = _withPicture('Mathematik').first;
    await _show(
      tester,
      LumoExplainPanel(
          text: 'Ein anderer Tipp.', level: 1, explanation: e, quiet: true),
      size: const Size(412, 915),
    );
    expect(find.text('Lumo erklärt'), findsOneWidget);
    expect(find.textContaining('Lumos Weg'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
