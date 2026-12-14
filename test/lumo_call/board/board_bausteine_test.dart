// Tafel-Ausbau 14.12.2026: Bruch, Zahlenstrahl, Geld, Balken.
// Prüfregeln (App-Prüfer) und Darstellung der neuen Bausteine.
//
// Bilder zur Sichtprüfung (nur auf Wunsch):
// LUMO_BAUSTEINE_BILDER=/pfad/zum/ordner flutter test test/lumo_call/board/board_bausteine_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';
import 'package:lumo_lernen/features/tutoring/lumo_board_bausteine.dart';
import 'package:lumo_lernen/features/tutoring/lumo_board_scene_view.dart';

final String? _bilder = Platform.environment['LUMO_BAUSTEINE_BILDER'];

Map<String, Object?> env(List<Object?> actions, {int seq = 1}) =>
    {'schema': 'lumo.board.v1', 'turnId': 't-$seq', 'seq': seq, 'actions': actions};

Map<String, Object?> w(String id, Map<String, Object?> content,
        {String slot = 'main', int cue = 0}) =>
    {'type': 'write', 'id': id, 'slot': slot, 'cue': cue, 'content': content};

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/home/user/tools/flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  if (!File('$dir/Roboto-Regular.ttf').existsSync()) return;
  final roboto = FontLoader('Roboto');
  for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']) {
    final file = File('$dir/$f');
    if (file.existsSync()) {
      roboto.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
  }
  await roboto.load();
}

void main() {
  final v = LumoBoardValidator();

  LumoBoardContent ok(Map<String, Object?> content) {
    final r = v.parse(env([w('x', content)]));
    expect(r.status, LumoBoardBatchStatus.ok, reason: '${r.issues}');
    return (r.envelope!.actions.single as LumoBoardWrite).content;
  }

  LumoBoardIssueCode bad(Map<String, Object?> content) {
    final r = v.parse(env([w('ok', {'kind': 'text', 'text': 'Hallo'}), w('x', content)]));
    expect(r.status, LumoBoardBatchStatus.partial, reason: '${r.issues}');
    return r.issues.single.code;
  }

  group('Prüfregeln', () {
    test('Bruch: gültig, Voreinstellungen, Teile', () {
      final f = ok({'kind': 'fraction', 'num': 3, 'den': 8}) as LumoBoardFraction;
      expect(f.shape, LumoBoardFractionShape.circle);
      expect(f.away, 0);
      expect(f.cut, 1);
      expect(f.pick, isFalse);
      expect(f.label, isTrue);
      expect(f.color, LumoBoardColor.blue);
      expect(f.partCount, 8);
      final g = ok({
        'kind': 'fraction', 'num': 1, 'den': 4, 'shape': 'bar', 'cut': 2,
        'away': 1, 'pick': true, 'label': false, 'color': 'green'
      }) as LumoBoardFraction;
      expect(g.shape, LumoBoardFractionShape.bar);
      expect(g.cut, 2);
      expect(g.away, 1);
      expect(g.pick, isTrue);
      expect(g.label, isFalse);
      expect(ok({'kind': 'fraction', 'num': 0, 'den': 1}), isA<LumoBoardFraction>());
    });

    test('Bruch: Grenzen', () {
      expect(bad({'kind': 'fraction', 'num': 1}), LumoBoardIssueCode.missingField);
      expect(bad({'kind': 'fraction', 'den': 4}), LumoBoardIssueCode.missingField);
      expect(bad({'kind': 'fraction', 'num': 5, 'den': 4}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'fraction', 'num': 1, 'den': 13}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'fraction', 'num': 1, 'den': 0}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'fraction', 'num': 2, 'den': 4, 'away': 3}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'fraction', 'num': 2, 'den': 8, 'cut': 4}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'fraction', 'num': 2, 'den': 4, 'cut': 5}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'fraction', 'num': 2, 'den': 4, 'pick': 'ja'}), LumoBoardIssueCode.badType);
      expect(bad({'kind': 'fraction', 'num': 2, 'den': 4, 'label': 1}), LumoBoardIssueCode.badType);
      expect(bad({'kind': 'fraction', 'num': 2, 'den': 4, 'shape': 'stern'}), isNot(isNull));
      expect(bad({'kind': 'fraction', 'num': 2, 'den': 4, 'farbe': 'rot'}), LumoBoardIssueCode.unknownField);
    });

    test('Zahlenstrahl: Stopps und Grenzen', () {
      final l = ok({'kind': 'numberLine', 'from': 30, 'to': 70, 'start': 37, 'hops': [3, 20, 2]})
          as LumoBoardNumberLine;
      expect(l.stops, [37, 40, 60, 62]);
      expect(l.partCount, 4);
      expect(l.color, LumoBoardColor.orange);
      final m = ok({'kind': 'numberLine', 'from': 0, 'to': 20}) as LumoBoardNumberLine;
      expect(m.stops, [0]);
      expect(ok({'kind': 'numberLine', 'from': 20, 'to': 70, 'start': 62, 'hops': [-2, -20, -3]}),
          isA<LumoBoardNumberLine>());
      expect(bad({'kind': 'numberLine', 'from': 10, 'to': 10}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'numberLine', 'from': 0, 'to': 101}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'numberLine', 'from': 0, 'to': 1001}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'numberLine', 'from': 0, 'to': 20, 'start': 21}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'numberLine', 'from': 0, 'to': 20, 'start': 18, 'hops': [5]}),
          LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'numberLine', 'from': 0, 'to': 20, 'hops': [0]}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'numberLine', 'from': 0, 'to': 20, 'hops': [1, 1, 1, 1, 1, 1, 1]}),
          LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'numberLine', 'from': 0, 'to': 20, 'hops': ['2']}), LumoBoardIssueCode.badType);
      expect(bad({'kind': 'numberLine', 'from': 0, 'to': 20, 'hops': 2}), LumoBoardIssueCode.badType);
    });

    test('Geld: nur echte Euro-Werte', () {
      final g = ok({'kind': 'money', 'cents': [200, 50, 20, 5]}) as LumoBoardMoney;
      expect(g.total, 275);
      expect(g.partCount, 4);
      expect(bad({'kind': 'money', 'cents': [3]}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'money', 'cents': [20000]}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'money', 'cents': []}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'money', 'cents': List.filled(13, 1)}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'money', 'cents': ['1 €']}), LumoBoardIssueCode.badType);
      expect(bad({'kind': 'money'}), LumoBoardIssueCode.missingField);
    });

    test('Balken: Beschriftung, Werte, Einheit', () {
      final b = ok({
        'kind': 'bars', 'labels': ['Schule', 'Straßen', 'Spital'],
        'values': [40, 35, 25], 'unit': '%', 'style': 'pie'
      }) as LumoBoardBars;
      expect(b.style, LumoBoardBarStyle.pie);
      expect(b.partCount, 3);
      expect(b.unit, '%');
      expect((ok({'kind': 'bars', 'labels': ['A', 'B'], 'values': [1, 2]}) as LumoBoardBars).style,
          LumoBoardBarStyle.bars);
      expect(bad({'kind': 'bars', 'labels': ['A'], 'values': [1]}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'bars', 'labels': ['A', 'B'], 'values': [1]}), LumoBoardIssueCode.badType);
      expect(bad({'kind': 'bars', 'labels': ['A', 'B'], 'values': [0, 0]}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'bars', 'labels': ['A', 'B'], 'values': [1, 1001]}), LumoBoardIssueCode.outOfRange);
      expect(bad({'kind': 'bars', 'labels': ['A', 'B'], 'values': [1, 2], 'unit': 'Euro!'}),
          isNot(isNull));
      expect(bad({'kind': 'bars', 'labels': ['Sehr langer Name', 'B'], 'values': [1, 2]}),
          LumoBoardIssueCode.textTooLong);
      expect(bad({'kind': 'bars', 'labels': ['https://x', 'B'], 'values': [1, 2]}),
          LumoBoardIssueCode.forbiddenContent);
    });

    test('Markierung und Zeigen auf Teile der neuen Bausteine', () {
      final r = v.parse(env([
        w('f', {'kind': 'fraction', 'num': 3, 'den': 8}),
        {'type': 'highlight', 'target': 'f', 'part': 2, 'color': 'green'},
        {'type': 'pointAt', 'target': 'f', 'part': 1},
      ]));
      expect(r.status, LumoBoardBatchStatus.ok, reason: '${r.issues}');
    });
  });

  group('Darstellung', () {
    setUpAll(() async {
      if (_bilder != null) await _loadFonts();
    });

    LumoBoardScene scene(List<Object?> actions) {
      final p = LumoBoardPlayer();
      final r = p.load(env(actions));
      expect(r.status, LumoBoardBatchStatus.ok, reason: '${r.issues}');
      p.playAll();
      return p.scene;
    }

    final shotKey = GlobalKey();

    Future<void> show(WidgetTester tester, LumoBoardScene s,
        {bool quiet = true, bool settle = true, ValueChanged<LumoBoardAnswer>? onAnswer}) async {
      tester.view.physicalSize = const Size(412, 915) * 2.0;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Roboto', brightness: Brightness.dark),
        home: Scaffold(
          backgroundColor: const Color(0xFF0B1F2A),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: RepaintBoundary(
              key: shotKey,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E3B33),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: LumoBoardSceneView(scene: s, quiet: quiet, onAnswer: onAnswer),
              ),
            ),
          ),
        ),
      ));
      if (settle) await tester.pumpAndSettle();
    }

    Future<void> shot(WidgetTester tester, String name) async {
      final dir = _bilder;
      if (dir == null) return;
      final boundary = shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory(dir).createSync(recursive: true);
        File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    testWidgets('Bruch als Kreis, Riegel, mit weggenommenen Stücken und Unterteilung',
        (tester) async {
      await show(tester, scene([
        w('k', {'kind': 'fraction', 'num': 3, 'den': 8}),
        w('r', {'kind': 'fraction', 'num': 1, 'den': 4, 'shape': 'bar', 'cut': 2, 'color': 'green'}, slot: 'work'),
        w('a', {'kind': 'fraction', 'num': 3, 'den': 4, 'away': 1, 'color': 'orange'}, slot: 'side'),
        {'type': 'highlight', 'target': 'k', 'part': 1, 'color': 'yellow'},
      ]));
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 8; i++) {
        expect(find.byKey(ValueKey('lumo-board-fraction-k-$i')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('lumo-board-fraction-r-3')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^3 von 8 gleich großen Teilen markiert')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^2 von 4 gleich großen Teilen markiert')), findsOneWidget);
      await shot(tester, '01_bruch_kreis_riegel_weg');
    });

    testWidgets('Bruch: Stücke fliegen animiert weg (im selben Bild)', (tester) async {
      final p = LumoBoardPlayer();
      p.load(env([w('k', {'kind': 'fraction', 'num': 3, 'den': 4})]));
      p.playAll();
      await show(tester, p.scene, quiet: false);
      final before = tester.element(find.byType(LumoBoardBruchBild));
      p.load(env([w('k', {'kind': 'fraction', 'num': 3, 'den': 4, 'away': 2})], seq: 2));
      p.playAll();
      await show(tester, p.scene, quiet: false, settle: false);
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      // Dasselbe Bild bleibt stehen; die Stücke bewegen sich darin.
      expect(identical(tester.element(find.byType(LumoBoardBruchBild)), before), isTrue);
      await shot(tester, '02_bruch_weg_mitte');
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('^1 von 4 gleich großen Teilen markiert')), findsOneWidget);
      await shot(tester, '03_bruch_weg_ende');
    });

    testWidgets('Bruch selbst bauen: Stücke antippen, Fertig beantwortet die Frage',
        (tester) async {
      final answers = <LumoBoardAnswer>[];
      await show(
          tester,
          scene([
            w('bau', {'kind': 'fraction', 'num': 0, 'den': 4, 'pick': true, 'label': false}),
            {'type': 'ask', 'id': 'q-bau', 'question': 'Färbe drei Viertel.', 'answerKind': 'number'},
          ]),
          onAnswer: answers.add);
      expect(tester.takeException(), isNull);
      final tap = find.byKey(const ValueKey('lumo-board-fraction-tap-bau'));
      expect(tap, findsOneWidget);
      for (final i in [0, 1, 2]) {
        await tester.tapAt(tester.getCenter(find.byKey(ValueKey('lumo-board-fraction-bau-$i'))));
        await tester.pumpAndSettle();
      }
      expect(find.bySemanticsLabel(RegExp('^3 von 4 gleich großen Teilen markiert')), findsOneWidget);
      await shot(tester, '04_bruch_selbst_bauen');
      final done = find.byKey(const ValueKey('lumo-board-fraction-done-bau'));
      expect(tester.getSize(done).height, greaterThanOrEqualTo(48));
      await tester.tap(done);
      expect(answers.single.questionId, 'q-bau');
      expect(answers.single.value, '3');
    });

    testWidgets('Zahlenstrahl: Sprünge 37 + 3 + 20 + 2 und Minus über den Zehner',
        (tester) async {
      await show(tester, scene([
        w('plus', {'kind': 'numberLine', 'from': 30, 'to': 70, 'start': 37, 'hops': [3, 20, 2]}),
        w('minus', {'kind': 'numberLine', 'from': 30, 'to': 70, 'start': 62, 'hops': [-2, -20, -3], 'color': 'purple'},
            slot: 'work'),
        {'type': 'pointAt', 'target': 'plus', 'part': 3},
      ]));
      expect(tester.takeException(), isNull);
      for (var k = 0; k < 4; k++) {
        expect(find.byKey(ValueKey('lumo-board-line-plus-$k')), findsOneWidget);
      }
      expect(find.bySemanticsLabel(RegExp('Zahlenstrahl von 30 bis 70, Sprünge bis 62')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Sprünge bis 37')), findsOneWidget);
      await shot(tester, '05_zahlenstrahl');
    });

    testWidgets('Geld und Balken/Anteile', (tester) async {
      await show(tester, scene([
        w('geld', {'kind': 'money', 'cents': [1000, 500, 200, 100, 50, 20, 10, 5, 2, 1]}),
        w('balken', {'kind': 'bars', 'labels': ['Lena', 'Tom', 'Mia'], 'values': [12, 7, 9], 'unit': '€'},
            slot: 'work'),
        w('torte', {'kind': 'bars', 'labels': ['Schule', 'Straßen', 'Spital', 'Rest'],
          'values': [30, 20, 35, 15], 'unit': '%', 'style': 'pie'}, slot: 'side'),
        {'type': 'highlight', 'target': 'geld', 'part': 2, 'color': 'green'},
      ]));
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 10; i++) {
        expect(find.byKey(ValueKey('lumo-board-money-geld-$i')), findsOneWidget);
      }
      expect(find.text('10 €'), findsOneWidget);
      expect(find.text('50 ct'), findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-board-bars-balken-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-board-bars-torte-3')), findsOneWidget);
      expect(find.text('Schule  30 %'), findsOneWidget);
      await shot(tester, '06_geld_balken_anteile');
    });

    testWidgets('Schmale Breite (Fold außen): nichts läuft über', (tester) async {
      tester.view.physicalSize = const Size(320, 900) * 2.0;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LumoBoardSceneView(
              quiet: true,
              scene: scene([
                w('k', {'kind': 'fraction', 'num': 5, 'den': 12, 'shape': 'bar'}),
                w('l', {'kind': 'numberLine', 'from': 0, 'to': 100, 'start': 0, 'hops': [50, 25, 25]}),
                w('g', {'kind': 'money', 'cents': [5000, 2000, 1000, 500, 200, 100]}),
                w('b', {'kind': 'bars', 'labels': ['A', 'B', 'C', 'D', 'E', 'F'],
                  'values': [1, 2, 3, 4, 5, 6]}),
              ]),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
