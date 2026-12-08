// Widget- und Golden-Tests der universellen Anruf-Tafel.
// Golden-Bilder (nur auf Wunsch, plattformabhängige Schrift):
// LUMO_BOARD_GOLDENS=1 flutter test --update-goldens test/lumo_call/board/board_scene_view_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';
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

/// Spielt eine Folge von Kind-Eingaben durch und liefert die Szene.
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
    {ValueChanged<LumoBoardAnswer>? onAnswer, Size size = const Size(412, 915)}) async {
  tester.view.physicalSize = size * 2.625;
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(host(LumoCallBoardView(
      board: LumoCallBoard.scene(scene), quiet: true, onSceneAnswer: onAnswer)));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    if (_goldens) await _loadFonts();
  });

  final cases = <String, (String, List<Object>)>{
    '01_8plus7_zerlegung': ('8 + 7', [2]),
    '02_5mal4_gruppen': ('5 × 4', []),
    '03_18durch3_verteilung': ('18 ÷ 3', []),
    '04_unbekannt_34plus27': ('34 + 27', [51]),
    '05_silbe_tomate_falsch': ('Wie trennt man Tomate?', ['Tom-a-te']),
    '06_pflanze_kastanie': ('Wie wächst eine Pflanze?', ['!Ist eine Kastanie auch ein Samen?']),
    '07_baeume_nachfrage': ('Welche Bäume tragen Früchte?', []),
    '08_baeume_botanisch': ('Welche Bäume tragen Früchte?', ['Wie Forscher']),
  };

  for (final entry in cases.entries) {
    testWidgets('Abnahmefall ${entry.key} rendert ohne Fehler', (tester) async {
      final scene = play(entry.value.$1, entry.value.$2);
      await show(tester, scene);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('lumo-call-board')), findsOneWidget);
      expect(scene.elements, isNotEmpty);
      if (scene.arrows.isNotEmpty) {
        expect(find.byKey(const ValueKey('lumo-board-arrows')), findsOneWidget);
      }
      if (_goldens) {
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/${entry.key}.png'));
      }
    });
  }

  testWidgets('Tablet/Fold innen: Pflanze mit Kastanie', (tester) async {
    await show(tester, play('Wie wächst eine Pflanze?', ['!Ist eine Kastanie auch ein Samen?']),
        size: const Size(884, 800));
    expect(tester.takeException(), isNull);
    if (_goldens) {
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/09_pflanze_kastanie_fold_innen.png'));
    }
  });

  testWidgets('Inhalte sind sichtbar: Zerlegung, Silben, Gruppen, Bild', (tester) async {
    await show(tester, play('8 + 7', [2]));
    expect(find.text('Schritt 2 von 3'), findsOneWidget);
    expect(find.byKey(const ValueKey('lumo-board-math-split')), findsOneWidget);
    expect(find.text('Was ist 10 + 5?'), findsOneWidget);

    await show(tester, play('Trenn Tomate', ['Tom-a-te']));
    expect(find.byKey(const ValueKey('lumo-board-syllable-child-0')), findsOneWidget);
    expect(find.text('To'), findsOneWidget);
    expect(find.text('Tom'), findsOneWidget);

    await show(tester, play('5 × 4'));
    expect(find.byKey(const ValueKey('lumo-board-bowl-groups-4')), findsOneWidget);
    expect(find.text('5 Gruppen zu je 4'), findsWidgets);

    await show(tester, play('Wie wächst eine Pflanze?'));
    expect(find.byKey(const ValueKey('lumo-board-graphic-pic')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Samen in der Erde')), findsOneWidget);
  });

  testWidgets('Antwortkarten und Zahleingabe liefern LumoBoardAnswer', (tester) async {
    final answers = <LumoBoardAnswer>[];
    await show(tester, play('Welche Bäume tragen Früchte?'), onAnswer: answers.add);
    await tester.tap(find.byKey(const ValueKey('lumo-board-choice-1')));
    expect(answers.single.questionId, 'q-meaning');
    expect(answers.single.value, 'Wie Forscher');

    answers.clear();
    await show(tester, play('8 + 7'), onAnswer: answers.add);
    await tester.enterText(find.byKey(const ValueKey('lumo-board-input')), '2');
    await tester.tap(find.byKey(const ValueKey('lumo-board-submit')));
    expect(answers.single.toJson(), {'questionId': 'q-gap', 'answerKind': 'number', 'value': '2'});
  });

  testWidgets('ganzer Ablauf: Antwort des Kindes ändert die Tafel', (tester) async {
    final tutor = LumoBoardTutor();
    final player = LumoBoardPlayer();
    lumoApplyTurn(player, tutor.start('8 + 7'));
    late StateSetter set;
    tester.view.physicalSize = const Size(412, 915) * 2.625;
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(StatefulBuilder(builder: (context, setState) {
      set = setState;
      return LumoCallBoardView(
        board: LumoCallBoard.scene(player.scene),
        quiet: true,
        onSceneAnswer: (a) => set(() => lumoApplyTurn(player, tutor.respond(a))),
      );
    })));
    expect(find.byKey(const ValueKey('lumo-board-math-split')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('lumo-board-input')), '2');
    await tester.tap(find.byKey(const ValueKey('lumo-board-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lumo-board-math-split')), findsOneWidget);
    expect(find.text('Was ist 10 + 5?'), findsOneWidget);
  });

  testWidgets('Ohne onSceneAnswer (z. B. nach Sitzungsende) keine Eingabe', (tester) async {
    await show(tester, play('8 + 7'));
    expect(find.byKey(const ValueKey('lumo-board-input')), findsNothing);
    await show(tester, play('Welche Bäume tragen Früchte?'));
    final button = tester.widget<FilledButton>(find.byKey(const ValueKey('lumo-board-choice-0')));
    expect(button.onPressed, isNull);
  });
}
