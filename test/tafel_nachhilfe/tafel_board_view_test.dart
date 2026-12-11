// Widget- und Golden-Tests der Tafel-Nachhilfe auf der bestehenden Anruf-Tafel.
// Golden-Bilder (nur auf Wunsch, plattformabhängige Schrift, kein Gerätebeleg):
// LUMO_BOARD_GOLDENS=1 flutter test --update-goldens test/tafel_nachhilfe/tafel_board_view_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_tutor.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_lesson.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_board_view.dart';

final bool _goldens = Platform.environment.containsKey('LUMO_BOARD_GOLDENS');

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/home/box/sdk/flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']) {
    roboto.addFont(Future.value(ByteData.sublistView(File('$dir/$f').readAsBytesSync())));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(
        ByteData.sublistView(File('$dir/MaterialIcons-Regular.otf').readAsBytesSync())));
  await icons.load();
}

LumoBoardScene play(String question, [List<Object> steps = const []]) {
  final tutor = LumoBoardTutor();
  final player = LumoBoardPlayer();
  lumoApplyTurn(player, tutor.start(question));
  for (final s in steps) {
    if (s is String && s.startsWith('!')) {
      lumoApplyTurn(player, tutor.childSays(s.substring(1)));
      continue;
    }
    final ask = player.scene.ask!;
    lumoApplyTurn(player,
        tutor.respond(LumoBoardAnswer(questionId: ask.id, kind: ask.answerKind, value: s)));
  }
  return player.scene;
}

Widget host(Widget board) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Roboto', brightness: Brightness.dark),
      home: Scaffold(
        backgroundColor: const Color(0xFF0B1F2A),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: board,
          ),
        ),
      ),
    );

Future<void> show(WidgetTester tester, LumoBoardScene scene,
    {Size size = const Size(412, 915)}) async {
  tester.view.physicalSize = size * 2.625;
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(host(LumoCallBoardView(
      board: LumoCallBoard.scene(scene), quiet: true, onSceneAnswer: (_) {})));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    if (_goldens) await _loadFonts();
  });

  final cases = <String, (String, List<Object>, String)>{
    't1_schriftlich_347plus285': ('347 + 285', [12], 'lumo-board-column-col'),
    't2_einmaleins_7mal8_punktefeld': ('Wie merke ich mir 7 mal 8?', [40], 'lumo-board-array-feld'),
    't3_adjektiv_gefunden': ('Finde das Adjektiv: Der kleine Hund bellt.', ['kleine'], 'lumo-board-words-satz'),
    't4_subjekt_hilfe': ('Finde das Subjekt: Der Hund bellt laut.', ['laut'], 'lumo-board-words-satz'),
    't5_silbenboegen_rakete': ('Wie trennt man Rakete?', ['Ra-ke-te'], 'lumo-board-bow-right-0'),
    't6_siebenerreihe': ('Wie lerne ich die Siebenerreihe?', [], 'lumo-board-times-reihe'),
  };

  for (final entry in cases.entries) {
    testWidgets('Tafel ${entry.key} rendert ohne Fehler', (tester) async {
      final (q, steps, key) = entry.value;
      await show(tester, play(q, steps));
      expect(tester.takeException(), isNull);
      expect(find.byKey(ValueKey(key)), findsOneWidget);
      if (_goldens) {
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/${entry.key}.png'));
      }
    });
  }

  testWidgets('Stellenwerttafel zeigt Stellen, Merkzahl und offene Stelle', (tester) async {
    await show(tester, play('347 + 285', [12]));
    for (final s in ['E', 'Z', 'H']) {
      expect(find.text(s), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('lumo-board-carry-col-1')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const ValueKey('lumo-board-carry-col-1'))).data, '1');
    expect(find.text('?'), findsWidgets);
  });

  testWidgets('Punktefeld mit Trennlinie nach dem Anker', (tester) async {
    await show(tester, play('Wie merke ich mir 7 mal 8?', [40]));
    expect(find.byKey(const ValueKey('lumo-board-array-split-feld')), findsOneWidget);
    expect(find.text('5 · 8'), findsWidgets); // Reihe und Punktefeld
    expect(find.text('2 · 8'), findsWidgets);
  });

  testWidgets('Wortarten tragen ihre Bezeichnung', (tester) async {
    await show(tester, play('Finde das Adjektiv: Der kleine Hund bellt.', ['kleine']));
    expect(find.text('Adjektiv'), findsOneWidget);
    expect(find.byKey(const ValueKey('lumo-board-word-satz-1-adjektiv')), findsOneWidget);
  });

  testWidgets('Fold innen: schriftlich fertig', (tester) async {
    await show(tester, play('347 + 285', [12, 13, 6]), size: const Size(884, 800));
    expect(tester.takeException(), isNull);
    if (_goldens) {
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/t7_schriftlich_fertig_fold_innen.png'));
    }
  });
}
