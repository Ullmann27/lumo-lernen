import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/core/parent_lock.dart';
import 'package:lumo_lernen/domain/tutoring/guided_lesson_catalog.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_syllable_trial.dart';
import 'package:lumo_lernen/domain/tutoring/tutoring_session_planner.dart';
import 'package:lumo_lernen/features/tutoring/guided_lesson_screen.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_board_view.dart';
import 'package:lumo_lernen/widgets/fox/lumo_companion_requests.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AdultVoiceFake implements LumoVoice {
  static const question = 'Wie viele Silben hat das Wort Regenbogen?';
  final spoken = <String>[];
  final heldQuestion = Completer<bool>();
  int stops = 0;

  @override
  final status = ValueNotifier<VoiceStatus>(VoiceStatus.idle);
  @override
  final lastError = ValueNotifier<String?>(null);
  @override
  int get requestRevision => stops;

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  Future<bool> speakBundledWebsiteRecording(
    String text, {
    double speedFactor = 1,
  }) {
    spoken.add(text);
    return text == question ? heldQuestion.future : Future.value(true);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('synthetic adult: active guided task, syllable board and stop', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    LumoVoiceClips.useWebsiteVoice();
    final voice = _AdultVoiceFake();
    late LumoAppState app;
    await t.runAsync(() async {
      // Exercise interruption with synthetic playback metadata, not by
      // granting the real call permission to generate a replacement voice.
      const lines = [
        'Wir sprechen Regenbogen in Silben. Re.',
        'gen.',
        'bo.',
        _AdultVoiceFake.question,
        'Genau richtig!',
      ];
      LumoVoiceClips.debugSetFreeCatalog({
        for (final (index, line) in lines.indexed)
          LumoVoiceClips.keyFor(line): LumoVoiceClip(
            id: 'web_adult_test_$index',
            text: line,
            duration: const Duration(milliseconds: 100),
            envelope: const [],
            fps: 25,
          ),
      });
      addTearDown(() => LumoVoiceClips.debugSetFreeCatalog(null));
      app = LumoAppState();
      app.update(app.state.copyWith(grade: 1, section: LumoSection.learn));
      final owner = await app.captureLearningProfile();
      await app.prepareLearningLease(owner);
      app.updateSettings(
        const AppSettings(
          voiceEnabled: true,
          autoReadEnabled: false,
          localVoiceLicenseAccepted: true,
          reduceAnimations: true,
        ),
      );
      await ParentLock.instance.enable('4826');
      await LumoCallPolicyRepository().save(
        owner.studentId,
        const LumoCallParentPolicy(approved: true),
      );
    });
    await t.binding.setSurfaceSize(const Size(600, 1100));
    addTearDown(() => t.binding.setSurfaceSize(null));

    Future<void> frames([int count = 20]) async {
      for (var i = 0; i < count; i++) {
        await t.pump(const Duration(milliseconds: 16));
        await t.runAsync(() => Future<void>.delayed(Duration.zero));
      }
    }

    Finder key(String name) => find.byKey(ValueKey(name));
    Future<void> tap(Finder target) async {
      await t.ensureVisible(target);
      await t.pump();
      await t.tap(target);
      await frames();
    }

    final submitted = <LumoCallSyllableTask>[];
    final response = Completer<String?>();
    await t.pumpWidget(
      MaterialApp(
        home: GuidedLessonScreen(
          appState: app,
          discovery: false,
          voice: voice,
          adultSyllableVerifier: (task) {
            submitted.add(task);
            return response.future;
          },
          lesson: const GuidedLesson(
            id: 'adult-syllable-fixture',
            title: 'Synthetische Silbenübung',
            description: 'Fiktive Übung für den Erwachsenentest',
            grade: 1,
            schoolUnit: 'Silben',
            subject: 'Deutsch',
            concept: GuidedLessonConcept.syllables,
            steps: [
              GuidedLessonStep(
                type: TutoringStepType.guidedTask,
                title: 'Silben zählen',
                instruction: 'Wie viele Silben hat Regenbogen?',
                answerKind: GuidedAnswerKind.syllableCount,
                word: 'Regenbogen',
                syllables: ['Re', 'gen', 'bo', 'gen'],
              ),
            ],
          ),
        ),
      ),
    );
    await frames(40);
    final source = LumoCompanionRequests.instance.taskContext.value!;
    expect(source.answering, isTrue);
    expect(source.taskId, startsWith('guided-'));
    await tap(key('lumo-call-open'));
    expect(submitted.single.taskId, source.taskId);
    expect(submitted.single.word, 'Regenbogen');
    final board = find.byType(LumoCallBoardView);
    expect(board, findsNothing);

    response.complete(source.taskId);
    await frames();
    expect(t.widget<LumoCallBoardView>(board).board.parts, [
      'Re',
      'gen',
      'bo',
      'gen',
    ]);
    expect(voice.spoken.first, contains('Regenbogen in Silben'));
    for (var part = 0; part < 4; part++) {
      expect(t.widget<LumoCallBoardView>(board).board.activePart, part);
      await tap(key('lumo-call-next'));
    }
    expect(t.widget<LumoCallBoardView>(board).board.activePart, -1);
    expect(voice.spoken.last, _AdultVoiceFake.question);
    final answer = key('lumo-call-answer-4');
    expect(t.widget<FilledButton>(answer).onPressed, isNull);
    expect(find.textContaining('LUMO erklärt'), findsOneWidget);

    final stopsBefore = voice.stops;
    final spokenBefore = List<String>.of(voice.spoken);
    await tap(find.text('Unterbrechen'));
    expect(voice.stops, greaterThan(stopsBefore));
    voice.heldQuestion.complete(true); // Late completion cannot resume speech.
    await frames();
    expect(voice.spoken, spokenBefore);
    expect(
      find.textContaining('LUMO wartet auf deine Antwort'),
      findsOneWidget,
    );
    expect(t.widget<FilledButton>(answer).onPressed, isNotNull);
    expect(find.textContaining('Genau richtig'), findsNothing);
    await tap(answer);
    expect(voice.spoken, contains('Genau richtig!'));
    expect(submitted, hasLength(1));

    await tap(key('lumo-call-hangup'));
    await tap(find.text('Zurück zur Aufgabe'));
    expect(
      LumoCompanionRequests.instance.taskContext.value?.taskId,
      source.taskId,
    );
    expect(LumoCompanionRequests.instance.taskContext.value?.answering, isTrue);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
    app.dispose();
    voice.status.dispose();
  });
}
