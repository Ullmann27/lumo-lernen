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
import 'package:lumo_lernen/features/tutoring/lumo_call_board_view.dart';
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
