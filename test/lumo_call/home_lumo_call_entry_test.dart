import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/parent_lock.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_lesson.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_board_view.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_internal_premium.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_offline_preview.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_motion.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_stage.dart';
import 'package:lumo_lernen/features/home/home_content.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const capture = String.fromEnvironment('LUMO_GATE_CAPTURE');
  setUp(() => SharedPreferences.setMockInitialValues({}));
  if (capture.isNotEmpty) {
    setUpAll(() async {
      expect((await BabyTutorMesh.load()).texture, isNotNull);
      expect((await BabyTutorMotion.load(TutorAct.set)).clips,
          contains('tafel_show'));
    });
  }

  const internalBuild = bool.fromEnvironment('LUMO_INTERNAL_PREMIUM_TEST') &&
      bool.fromEnvironment('LUMO_SIDE_BY_SIDE');
  testWidgets('privater Anruf ab Hauptmenü bindet wechselnde Aufgaben lokal',
      (t) async {
    await t.binding.setSurfaceSize(const Size(412, 980));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final app = LumoAppState();
    addTearDown(app.dispose);
    app.updateSettings(app.state.settings.copyWith(
      voiceEnabled: false,
      autoReadEnabled: false,
      reduceAnimations: true,
    ));
    final premium = LumoCallInternalPremium.forBuild()!;
    final repo = LumoCallPolicyRepository(internalTest: true);
    await t.runAsync(() async {
      await ParentLock.instance.enable('4826');
      final owner = await app.captureLearningProfile();
      await premium.simulatePurchase(owner.studentId);
      await repo.save(
          owner.studentId,
          const LumoCallParentPolicy(
            approved: true,
            micApproved: false,
            externalProcessingApproved: false,
          ));
      await LumoVoiceClips.ensureFreeLoaded();
    });
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HomeContent(
      appState: app,
      onSection: (_) {},
      drawBackground: false,
    ))));
    await t.pump(const Duration(milliseconds: 400));
    Future<void> tap(Finder target) async {
      await t.ensureVisible(target);
      await t.pump();
      expect(target.hitTestable(), findsOneWidget);
      await t.tap(target);
      await t.pump(const Duration(milliseconds: 450));
      await t.pump();
    }

    await tap(find.byKey(const ValueKey('home-register-call')));
    expect(find.byType(LumoCallScreen), findsOneWidget);
    final start = find.byKey(const ValueKey('lumo-call-start'));
    for (var frame = 0; frame < 12 && start.evaluate().isEmpty; frame++) {
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(milliseconds: 120));
    }
    expect(start, findsOneWidget,
        reason: (t
                .widgetList<Text>(find.byType(Text))
                .map((text) => text.data)
                .whereType<String>()
                .toList())
            .toString());
    await tap(start);
    expect(find.text('Sprechen'), findsNothing);
    expect(find.byKey(const ValueKey('lumo-call-openai-test')), findsNothing);
    final input = find.byKey(const ValueKey('lumo-call-input'));
    final boardView = find.byType(LumoCallBoardView);
    LumoCallBoard board() => t.widget<LumoCallBoardView>(boardView).board;
    Future<void> say(String inputText) async {
      await t.ensureVisible(input);
      await t.pump();
      await t.enterText(input, inputText);
      await t.testTextInput.receiveAction(TextInputAction.send);
      await t.pump();
      t.testTextInput.hide();
      await t.pump(const Duration(seconds: 9));
      await t.pump();
    }

    await say('Kannst du mir acht plus sieben erklären?');
    expect(find.text('8 + 7'), findsOneWidget);
    expect((board().kind, board().a, board().b, board().moved),
        (LumoCallBoardKind.bridgeTen, 8, 7, 0));
    await say('zwei');
    expect(board().moved, 2);
    expect(find.byKey(const ValueKey('lumo-call-ten-rod')), findsOneWidget);

    await say('Ich habe eine Frage: Wie viel ist fünf mal vier?');
    expect(find.text('5 × 4'), findsOneWidget);
    expect((board().rows, board().cols), (5, 4));
    await say('Ich rechne fünf plus vier');
    expect(board().arrayMode, LumoCallArrayMode.separateRows);
    expect((board().rows, board().cols), (5, 4));
    await say('neun');
    expect((board().rows, board().cols), (5, 4));
    await say('zwanzig');
    expect(board().rotated, isTrue);

    await say('Ich möchte achtzehn geteilt rechnen.');
    expect(
        find.text('Welche zweite Zahl gehört zur Rechnung?'), findsOneWidget);
    await say('durch drei');
    expect(find.text('18 ÷ 3'), findsOneWidget);
    expect((board().a, board().rows, board().moved), (18, 3, 0));
    await say('drei');
    expect(board().moved, 3);
    await say('eins');
    expect(board().moved, 18);
    expect(find.byKey(const ValueKey('lumo-call-division-groups')),
        findsOneWidget);
    await say('sechs');
    expect(board().moved, 18);

    await say('Rechne bitte achtundzwanzig minus neun.');
    expect(find.text('28 − 9'), findsOneWidget);
    expect((board().a, board().b), (28, 9));
    await tap(find.byKey(const ValueKey('lumo-call-next')));
    expect(board().moved, 8);
    await say('eins');
    expect(board().moved, 9);
    await say('8 + 7 oder 5 mal 4');
    expect(find.textContaining('Welche einzelne Aufgabe'), findsOneWidget);
    expect((board().a, board().b), (28, 9));
    expect(find.byKey(const ValueKey('lumo-call-openai-test')), findsNothing);
    await say('Wie viele Silben hat das Wort?');
    expect(
        find.text('Welches Wort soll ich in Silben zeigen?'), findsOneWidget);
    expect((board().a, board().b), (28, 9));
    await say('Regenschirm');
    expect(board().kind, LumoCallBoardKind.syllables);
    expect(board().parts, ['Re', 'gen', 'schirm']);
    final syllable = find.byKey(const ValueKey('lumo-call-syllable-1'));
    expect(t.getSize(syllable).shortestSide, greaterThanOrEqualTo(48));
    await tap(syllable);
    expect(board().activePart, 1);
    await say('Ich höre zwei Silben');
    expect(find.textContaining('Klatsche einmal'), findsOneWidget);
    expect(board().parts, ['Re', 'gen', 'schirm']);

    await say('Wie kommt Wasser in die Wolken?');
    expect((board().kind, board().activePart),
        (LumoCallBoardKind.waterCycle, LumoWaterStage.vapor.index));
    expect(find.text('Verdunsten'), findsOneWidget);
    expect(find.text('Abkühlen und Kondensieren'), findsOneWidget);
    await say('Ich dachte, die Wolke saugt das Wasser hoch.');
    expect(board().activePart, LumoWaterStage.lake.index);
    expect(find.text('Was erwärmt das Wasser im See?'), findsOneWidget);
    await say('Die Sonne erwärmt das Wasser.');
    expect(board().activePart, LumoWaterStage.lake.index);
    expect(find.textContaining('Wasser verdunstet'), findsOneWidget);
    await tap(find.byKey(const ValueKey('lumo-call-water-rain')));
    expect(board().activePart, LumoWaterStage.rain.index);
    expect(find.text('Wasser fließt zurück zum See'), findsOneWidget);
    expect(find.byKey(const ValueKey('lumo-call-openai-test')), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
    // Allow the interrupted text display delay to expire after disposal.
    await t.pump(const Duration(seconds: 12));
  },
      variant: const TargetPlatformVariant({TargetPlatform.android}),
      skip: !internalBuild);

  for (final (width, scale) in [(320.0, 2.0), (412.0, 1.0), (720.0, 1.0)]) {
    testWidgets(
      'main menu opens the existing call at width $width, scale $scale',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 915));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final app = LumoAppState();
        addTearDown(app.dispose);
        final frame = GlobalKey();
        if (capture.isNotEmpty) {
          final font = FontLoader('Nunito')
            ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'));
          final icons = FontLoader('MaterialIcons')
            ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
          await tester.runAsync(() async {
            await font.load();
            await icons.load();
          });
        }
        await ParentLock.instance.enable('4826');
        final owner = await app.captureLearningProfile();
        final repo = LumoCallPolicyRepository();
        await tester.pumpWidget(
          RepaintBoundary(
            key: frame,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(fontFamily: capture.isEmpty ? null : 'Nunito'),
              home: MediaQuery(
                data: MediaQueryData(
                  size: Size(width, 915),
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: true,
                ),
                child: Scaffold(
                  body: HomeContent(
                    appState: app,
                    onSection: (_) {},
                    drawBackground: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const ValueKey('home-learn')), findsOneWidget);
        expect(find.byKey(const ValueKey('home-games')), findsOneWidget);

        // The call is the second register tile, right after the help tile, so
        // it needs no sideways swipe and adds no height to the main menu.
        final call = find.byKey(const ValueKey('home-register-call'));
        if (call.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            call,
            160,
            scrollable: find.byType(Scrollable).first,
          );
        }
        final before = tester.getRect(call);
        expect(before.left, greaterThanOrEqualTo(0));
        expect(before.right, lessThanOrEqualTo(width));
        expect(
          tester
              .getRect(find.byKey(const ValueKey('home-register-help')))
              .right,
          lessThan(before.left),
        );
        await tester.ensureVisible(call);
        await tester.pump(const Duration(milliseconds: 100));
        expect(call.hitTestable(), findsOneWidget);
        expect(tester.getSize(call).shortestSide, greaterThanOrEqualTo(48));

        await tester.tap(call);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(LumoCallScreen), findsOneWidget);
        expect(
          find.textContaining('kein Minutenkonto verbunden'),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);
        if (width == 412) {
          Future<void> tap(Finder finder) async {
            await tester.ensureVisible(finder);
            await tester.pump();
            await tester.tap(finder);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
          }

          await tap(find.text('Eltern: Einstellungen'));
          await tap(find.text('Abbrechen'));
          expect(find.text('Abgebrochen. Nichts geändert.'), findsOneWidget);
          expect((await repo.load(owner.studentId)).approved, isFalse);
          await tap(find.text('Eltern: Einstellungen'));
          await tester.enterText(find.byType(TextField), '4826');
          await tap(find.text('Öffnen'));
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.textContaining('kein Guthaben'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('lumo-call-parent-account')),
            findsOneWidget,
          );
          await tap(find.byKey(const ValueKey('lumo-call-approve')));
          await tap(find.text('Fertig'));
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump();
          expect(find.byKey(const ValueKey('lumo-call-parent-account')),
              findsNothing);
          expect((await repo.load(owner.studentId)).approved, isTrue);
          expect(
            find.textContaining('Elterneinstellungen gespeichert'),
            findsOneWidget,
          );
          expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);

          Future<void> snapshot(String name) async {
            if (capture.isEmpty) return;
            await tester.runAsync(() async {
              final boundary = frame.currentContext!.findRenderObject()
                  as RenderRepaintBoundary;
              final shot = await boundary.toImage(pixelRatio: 1.5);
              final bytes = await shot.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await File(
                capture + '/' + name + '.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
              shot.dispose();
            });
          }

          await snapshot('nach-elterneinstellungen');
          final offline =
              find.byKey(const ValueKey('lumo-call-offline-preview'));
          expect(tester.widget<FilledButton>(offline).onPressed, isNotNull);
          await tap(offline);
          await tester.pump(const Duration(milliseconds: 500));
          expect(tester.takeException(), isNull);
          expect(find.byType(LumoCallOfflinePreview), findsOneWidget);
          expect(find.byType(LumoCallBoardView), findsOneWidget);
          expect(find.byType(BabyTutorModelView), findsOneWidget);
          if (capture.isNotEmpty) {
            await tester.pump(const Duration(milliseconds: 450));
            await snapshot('offline-tafel');
          }

          expect(find.byType(TextField), findsNothing);
          expect(find.text('Sprechen'), findsNothing);
          LumoVoiceClips.useWebsiteVoice();
          await tester.runAsync(() => LumoVoiceClips.ensureFreeLoaded());
          final clips = LumoVoiceClips.freeLessonSequence(
            'Eine Reihe mit 5 Kugeln. Einmal 5 ist 5.',
          );
          expect(clips, isNotEmpty);
          for (final clip in clips) {
            expect(clip.id, startsWith('web_'));
            expect(
              (await tester.runAsync(
                () => rootBundle.load('assets/' + clip.assetSource),
              ))!
                  .lengthInBytes,
              greaterThan(0),
            );
          }
          await tap(find.text('Weiter'));
          await tap(find.text('Weiter'));
          await tap(find.text('15'));
          expect(find.textContaining('Genau richtig!'), findsOneWidget);
          await tap(find.text('20'));
          await tap(find.text('Vorschau beenden'));
          expect(find.byType(LumoCallOfflinePreview), findsNothing);
          expect(await repo.usedToday(owner.studentId), Duration.zero);
          expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
