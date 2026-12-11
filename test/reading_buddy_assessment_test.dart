import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/progress_repository.dart';
import 'package:lumo_lernen/core/reading_progress_repository.dart';
import 'package:lumo_lernen/core/lumo_speech_listener.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_learning_session_contract.dart';
import 'package:lumo_lernen/core/reading_v2_pronunciation_analyzer.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/features/reading/lumo_reading_buddy_screen.dart';
import 'package:lumo_lernen/features/reading/reading_comprehension.dart';
import 'package:lumo_lernen/features/reading/reading_text_library.dart';
import 'package:lumo_lernen/features/reading/reading_content.dart';
import 'package:lumo_lernen/features/reading/widgets/reading_active_sentence_view.dart';
import 'package:lumo_lernen/widgets/fox/lumo_companion_requests.dart';

class _Speech extends LumoSpeechListener {
  ValueChanged<String>? result;
  ValueChanged<String>? finalResult;
  VoidCallback? noMatch;
  int starts = 0, stops = 0;
  LumoSpeechRecognition? evidence;
  @override
  LumoSpeechRecognition? get lastRecognition => evidence;
  bool active = false;
  @override
  bool get listening => active;
  @override
  bool get available => true;
  @override
  bool get initialized => true;
  @override
  Future<void> startListening(
      {ValueChanged<String>? onResult,
      ValueChanged<String>? onFinalResult,
      VoidCallback? onNoMatch}) async {
    starts++;
    evidence = null;
    active = true;
    result = onResult;
    finalResult = onFinalResult;
    noMatch = onNoMatch;
    notifyListeners();
  }

  void emit(String text) {
    result?.call(text);
    notifyListeners();
  }

  void finish(String text,
      {double? confidence = .95, List<String> alternatives = const []}) {
    evidence = LumoSpeechRecognition(
        captureId: starts,
        text: text,
        isFinal: true,
        confidence: confidence,
        alternatives: alternatives);
    active = false;
    finalResult?.call(text);
    notifyListeners();
  }

  @override
  Future<void> cancel() async {
    active = false;
  }

  @override
  Future<void> stopListening() {
    stops++;
    return cancel();
  }
}

class _ReadingState extends LumoAppState {
  _ReadingState() : super(walletRepository: RewardWalletRepository());
  @override
  Future<void> ensureSettingsLoaded() async {}
}

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

Future<_ReadingState> _mount(WidgetTester tester, _Speech speech,
    {bool microphone = true, String title = 'Mama und Tom'}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1100));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  late final _ReadingState app;
  await tester.runAsync(() async {
    app = _ReadingState();
    await app.school.setActiveStudent('reader-a');
    await app.hydrateFromWallet();
    await app.loadLearningProfile();
  });
  app.state.settings = AppSettings(
      voiceEnabled: false,
      autoReadEnabled: false,
      reduceAnimations: true,
      microphoneEnabled: microphone);
  addTearDown(app.dispose);
  await tester.pumpWidget(MaterialApp(
      home: LumoReadingBuddyScreen(appState: app, speechListener: speech)));
  await tester.ensureVisible(find.text(title));
  await tester.tap(find.text(title));
  await _frames(tester);
  return app;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await _frames(tester);
}

SkillRecord? _record(LumoAppState app) =>
    app.learningSkills()[SkillRecord.makeId('Lesen', 'Leseverständnis')];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('all 24 actual stories have a bounded question tied to their exact text',
      () {
    expect(ReadingTextLibrary.all, hasLength(24));
    final positions = <int>{};
    for (final text in ReadingTextLibrary.all) {
      final question = ReadingComprehension.forText(text);
      expect(question, isNotNull, reason: text.id);
      expect(question!.answers.toSet(), hasLength(3));
      expect(question.correctIndex, inInclusiveRange(0, 2));
      expect(text.lines, contains(question.evidenceLine));
      positions.add(question.correctIndex);
      final changed = ReadingText(
          id: text.id,
          grade: text.grade,
          title: text.title,
          lines: const ['Eine andere Geschichte.'],
          emoji: text.emoji);
      expect(ReadingComprehension.forText(changed), isNull);
    }
    expect(positions, {0, 1, 2});
  });

  for (final transcript in [
    '',
    'falsches Geräusch ohne Bezug zum Text',
    ReadingTextLibrary.all.first.lines.join(' ')
  ]) {
    testWidgets(
        'recognition never grades: ${transcript.isEmpty ? "empty" : transcript}',
        (tester) async {
      final speech = _Speech();
      final app = await _mount(tester, speech);
      await _tap(tester, find.byIcon(Icons.mic_rounded));
      expect(speech.starts, 1);
      speech.emit(transcript);
      await _frames(tester);
      expect(_record(app), isNull);
      expect(app.learningDailyDone(), 0);
      expect(app.state.stars, 0);
      if (find.byKey(const ValueKey('reading-finish')).evaluate().isNotEmpty) {
        await _tap(tester, find.byKey(const ValueKey('reading-finish')));
      }
      expect(find.text('Was backt Mama?'), findsOneWidget);
      expect(_record(app), isNull);
      expect(find.textContaining('% richtig'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final correct in [true, false]) {
    testWidgets(
        'explicit ${correct ? "correct" : "wrong"} comprehension persists exactly once without microphone',
        (tester) async {
      final speech = _Speech();
      final app = await _mount(tester, speech, microphone: false);
      await _tap(tester, find.byKey(const ValueKey('reading-finish')));
      final choice = find.byKey(ValueKey('reading-answer-${correct ? 0 : 1}'));
      expect(tester.getSize(choice).height, greaterThanOrEqualTo(48));
      await _tap(tester, choice);
      await _tap(tester, choice);
      expect(speech.starts, 0);
      expect(_record(app)!.correct, correct ? 1 : 0);
      expect(_record(app)!.wrong, correct ? 0 : 1);
      expect(app.state.stars, 0);
      expect(find.textContaining('Mama backt einen Kuchen.'), findsWidgets);
      await tester.runAsync(() async {
        final reopened = _ReadingState();
        await reopened.school.setActiveStudent('reader-a');
        await reopened.loadLearningProfile();
        expect(_record(reopened)!.correct, correct ? 1 : 0);
        expect(_record(reopened)!.wrong, correct ? 0 : 1);
        reopened.dispose();
      });
      expect(tester.takeException(), isNull);
    });
  }

  for (final showLine in [false, true]) {
    testWidgets(
        'grade two reader can repair an answer without regrading (showLine=$showLine)',
        (tester) async {
      final speech = _Speech();
      final app =
          await _mount(tester, speech, microphone: false, title: 'Im Winter');
      Finder key(String value) => find.byKey(ValueKey(value));
      expect(find.byIcon(Icons.mic_rounded), findsNothing);
      expect(find.textContaining('vom Mikrofon zugeordnet'), findsNothing);
      expect(find.textContaining('Lies in deinem Tempo.'), findsOneWidget);
      await _tap(tester, key('reading-finish'));
      await _tap(tester, key('reading-answer-2'));
      expect(_record(app)!.wrong, 1);
      final bus = LumoCompanionRequests.instance;
      expect(bus.taskContext.value!.answerChoices,
          ReadingTextLibrary.forGrade(2).first.lines);
      expect(bus.taskContext.value!.prompt, contains('Welcher Satz'));
      expect(find.textContaining('Hier steht es:'), findsNothing);
      await _tap(tester, key('reading-line-0'));
      expect(find.textContaining('genau diese Auskunft'), findsOneWidget);
      final evidenceIdentity = bus.learningIdentity.value!;
      for (final size in [const Size(344, 882), const Size(690, 829)]) {
        await tester.binding.setSurfaceSize(size);
        await _frames(tester);
        expect(evidenceIdentity.matches(bus.learningIdentity.value), isTrue);
        expect(find.textContaining('genau diese Auskunft'), findsOneWidget);
        expect(_record(app)!.wrong, 1);
      }
      await _tap(tester,
          showLine ? find.text('Zeig mir den Satz') : key('reading-line-2'));
      expect(
          find.textContaining(
              'Hier steht es: Sie geben ihm eine Karotte als Nase.'),
          findsOneWidget);
      await _tap(tester, key('reading-answer-1'));
      expect(find.textContaining('Vergleiche deine Antwort'), findsOneWidget);
      expect(
          bus.requestLearningAction(LumoLearningAction.proposeAnswer,
              identity: evidenceIdentity, candidate: 'Eine Karotte'),
          isFalse);
      if (showLine) {
        expect(
            bus.requestLearningAction(LumoLearningAction.proposeAnswer,
                identity: bus.learningIdentity.value!,
                candidate: 'Eine Karotte'),
            isTrue);
        await _frames(tester);
        await _tap(tester, key('reading-lumo-confirm'));
      } else {
        await _tap(tester, key('reading-answer-0'));
      }
      expect(bus.taskContext.value!.lastCorrect, isTrue);
      expect(bus.taskContext.value!.lastAnswer, 'Eine Karotte');

      expect(
          find.text(
              'Genau! Im Text steht: Sie geben ihm eine Karotte als Nase.'),
          findsOneWidget);
      expect(_record(app)!.wrong, 1);
      expect(_record(app)!.correct, 0);
      expect(app.state.stars, 0);
      await _tap(tester, key('reading-next-story'));
      expect(find.text('In der Bäckerei'), findsOneWidget);
      expect(find.textContaining('Karotte als Nase.'), findsNothing);
      expect(key('reading-answer-feedback'), findsNothing);
      await _tap(tester, key('reading-finish'));
      expect(find.text('Was backt die Bäckerin?'), findsOneWidget);
      expect(key('reading-line-0'), findsNothing);
      await _tap(tester, key('reading-answer-1'));
      expect(_record(app)!.wrong, 1);
      expect(_record(app)!.correct, 1);
      expect(speech.starts, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('profile switch cancels old reading and rejects late recognition',
      (tester) async {
    final speech = _Speech();
    final app = await _mount(tester, speech);
    await _tap(tester, find.byIcon(Icons.mic_rounded));
    final stale = speech.result!;
    await tester.runAsync(() async {
      await app.school.setActiveStudent('reader-b');
      await app.loadLearningProfile();
    });
    await _frames(tester);
    expect(find.text('Reading Buddy'), findsOneWidget);
    await _tap(tester, find.text('Mama und Tom'));
    stale(ReadingTextLibrary.all.first.lines.join(' '));
    speech.notifyListeners();
    await _frames(tester);
    expect(find.text('Was backt Mama?'), findsNothing);
    expect(_record(app), isNull);
    expect(app.learningDailyDone(), 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'sentence coach treats confident mismatches as hints, never negative evidence',
      (tester) async {
    final speech = _Speech();
    final app = await _mount(tester, _Speech());
    LumoVoice.instance.isEnabled = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReadingContent(
                appState: app, onBack: () {}, speechListener: speech))));
    await _frames(tester);
    final sentence = LumoCompanionRequests.instance.taskContext.value!.prompt;
    final words = sentence.split(RegExp(r'\s+'));
    expect(words.length, greaterThanOrEqualTo(3));
    for (var index = 1; index <= (words.length / 2).floor(); index++) {
      words[index] = index.isEven ? 'Zitrone' : 'Rakete';
    }
    final mismatch = words.join(' ');
    final analysis = const ReadingV2PronunciationAnalyzer()
        .analyze(expectedSentence: sentence, spokenTranscript: mismatch);
    expect(analysis.correctEnough, isFalse,
        reason:
            'Exercise must reach the former confidently-wrong assessment branch.');
    expect(analysis.alignmentScore, greaterThanOrEqualTo(.28));
    expect(analysis.problemWord, isNotNull);
    final id = SkillRecord.makeId('Lesen', 'Sätze vorlesen');
    for (var attempt = 0; attempt < 2; attempt++) {
      await _tap(tester, find.byIcon(Icons.mic_rounded));
      speech.finish(mismatch);
      await _frames(tester);
      expect(app.learningSkills()[id], isNull);
      expect(app.learningDailyDone(), 0);
    }
    await _tap(tester, find.byIcon(Icons.mic_rounded));
    speech.finish(sentence);
    await _frames(tester);
    expect(app.learningSkills()[id]!.correct, 1);
    expect(app.learningSkills()[id]!.wrong, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'reading dialogue proposes an editable answer and requires confirmation',
      (tester) async {
    final app = await _mount(tester, _Speech(), microphone: false);
    await _tap(tester, find.byKey(const ValueKey('reading-finish')));
    final bus = LumoCompanionRequests.instance;
    final task = bus.taskContext.value!;
    expect(task.prompt, 'Was backt Mama?');
    expect(task.profileGeneration, app.profileGeneration);
    expect(task.objectIds, ['reading-task']);
    expect(task.allowedActions, contains(LumoLearningAction.proposeAnswer));
    expect(
        bus.requestLearningAction(LumoLearningAction.proposeAnswer,
            identity: bus.learningIdentity.value!,
            candidate: 'Ich bin nicht sicher'),
        isTrue);
    await _frames(tester);
    expect(_record(app), isNull);
    final correct = ReadingComprehension.forText(ReadingTextLibrary.all.first)!;
    await tester.enterText(find.byKey(const ValueKey('reading-lumo-candidate')),
        correct.answers[correct.correctIndex]);
    await _tap(tester, find.byKey(const ValueKey('reading-lumo-confirm')));
    expect(_record(app)!.correct, 1);
    expect(_record(app)!.wrong, 0);
    expect(app.state.stars, 0);
    expect(find.byKey(const ValueKey('reading-lumo-candidate')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'reading stop, background and resize preserve task and reject old proposals',
      (tester) async {
    final app = await _mount(tester, _Speech(), microphone: false);
    await _tap(tester, find.byKey(const ValueKey('reading-finish')));
    final bus = LumoCompanionRequests.instance;
    final original = bus.learningIdentity.value!;
    final prompt = bus.taskContext.value!.prompt;
    expect(
        bus.requestLearningAction(LumoLearningAction.proposeAnswer,
            identity: original, candidate: 'Kuchen'),
        isTrue);
    await _frames(tester);
    await _tap(tester, find.byKey(const ValueKey('reading-lumo-stop')));
    expect(find.byKey(const ValueKey('reading-lumo-candidate')), findsNothing);
    expect(
        bus.requestLearningAction(LumoLearningAction.proposeAnswer,
            identity: original, candidate: 'Kuchen'),
        isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await _frames(tester);
    expect(bus.taskContext.value, isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _frames(tester);
    for (final size in [const Size(344, 882), const Size(690, 829)]) {
      await tester.binding.setSurfaceSize(size);
      await _frames(tester);
      expect(bus.taskContext.value!.prompt, prompt);
      expect(bus.learningIdentity.value!.taskId, original.taskId);
      expect(_record(app), isNull);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'partial sentence followed by no-match never becomes an accepted answer',
      (tester) async {
    final speech = _Speech();
    final app = await _mount(tester, _Speech());
    LumoVoice.instance.isEnabled = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReadingContent(
                appState: app, onBack: () {}, speechListener: speech))));
    await _frames(tester);
    final bus = LumoCompanionRequests.instance;
    final original = bus.learningIdentity.value!;
    final sentence = bus.taskContext.value!.prompt;
    await _tap(tester, find.byIcon(Icons.mic_rounded));
    speech.emit(sentence);
    speech.noMatch!();
    await _frames(tester);
    expect(bus.taskContext.value!.prompt, sentence);
    expect(bus.learningIdentity.value!.taskId, original.taskId);
    expect(app.learningSkills()[SkillRecord.makeId('Lesen', 'Sätze vorlesen')],
        isNull);
    expect(app.learningDailyDone(), 0);
    expect(find.textContaining('Das war kein Fehler.'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Satzcoach wartet trotz vollständiger Vorschau auf das Satzende',
      (tester) async {
    final speech = _Speech();
    final app = await _mount(tester, _Speech());
    LumoVoice.instance.isEnabled = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReadingContent(
      appState: app,
      onBack: () {},
      speechListener: speech,
    ))));
    await _frames(tester);
    final task = LumoCompanionRequests.instance.taskContext.value!;
    expect(task.prompt, matches(RegExp(r'[.!?]$')));
    expect(find.textContaining(RegExp(r'[.!?]$'), findRichText: true),
        findsWidgets);
    await _tap(tester, find.byIcon(Icons.mic_rounded));
    speech.emit(task.prompt);
    await _frames(tester);
    expect(speech.stops, 0);
    expect(
        find.byKey(const ValueKey('reading-lumo-listening')), findsOneWidget);
    speech.emit('Zitrone');
    await _frames(tester);
    expect(
        tester
            .widget<ReadingActiveSentenceView>(
                find.byType(ReadingActiveSentenceView))
            .problemWord,
        isNull);
    // The revised preview lost the sentence, so the microphone stays open.
    await tester.pump(ReadingContent.sentenceHeardGrace * 2);
    expect(speech.stops, 0);
    // A final the recognizer itself rates as unsure never becomes a mistake.
    final words = task.prompt.split(' ');
    for (var index = 1; index < words.length; index += 2) {
      words[index] = 'Zitrone';
    }
    speech.finish(words.join(' '), confidence: .37);
    await _frames(tester);
    expect(
        LumoCompanionRequests.instance.taskContext.value!.prompt, task.prompt);
    expect(app.learningDailyDone(), 0);
    expect(find.textContaining('Das war kein Fehler.'), findsWidgets);
    expect(find.textContaining('Lesesicherheit:'), findsNothing);
    expect(find.byKey(const ValueKey('reading-lumo-listening')), findsNothing);
  });
  testWidgets('Unklarer Satz verfälscht gespeicherten Lesefortschritt nicht',
      (tester) async {
    final speech = _Speech();
    final app = await _mount(tester, _Speech());
    LumoVoice.instance.isEnabled = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReadingContent(
      appState: app,
      onBack: () {},
      speechListener: speech,
    ))));
    await _frames(tester);
    final bus = LumoCompanionRequests.instance;
    Future<void> read(String text) async {
      await _tap(tester, find.byIcon(Icons.mic_rounded));
      speech.finish(text);
      await _frames(tester);
    }

    await read(bus.taskContext.value!.prompt);
    final repo = ReadingProgressRepository();
    final before = (await tester.runAsync(repo.loadReadingSummaries))!.single;
    expect(before.completedSentences, 1);
    expect(before.averageAlignmentScore, 1);
    final current = bus.taskContext.value!.prompt;
    final words = RegExp(r'[A-Za-zÄÖÜäöüß]+')
        .allMatches(current)
        .map((match) => match[0]!)
        .toList();
    expect(words.length, greaterThanOrEqualTo(3));
    await read(words.first);
    expect(bus.taskContext.value!.prompt, current);
    expect(find.textContaining('Das war kein Fehler.'), findsWidgets);
    final after = (await tester.runAsync(repo.loadReadingSummaries))!.single;
    expect(after.completedSentences, before.completedSentences);
    expect(after.averageAlignmentScore, before.averageAlignmentScore);
    expect(after.updatedAt, before.updatedAt);
    expect(after.interventionCount, before.interventionCount);
    expect(after.problemWords, before.problemWords);
    await read(current);
    final confirmed =
        (await tester.runAsync(repo.loadReadingSummaries))!.single;
    expect(confirmed.completedSentences, 2);
    expect(confirmed.averageAlignmentScore, 1);
  });

  testWidgets('Satz lässt sich ohne Mikrofon und ohne Bewertung weiterlesen',
      (tester) async {
    final speech = _Speech();
    final app = await _mount(tester, _Speech(), microphone: false);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReadingContent(
      appState: app,
      onBack: () {},
      speechListener: speech,
    ))));
    await _frames(tester);
    final bus = LumoCompanionRequests.instance;
    final original = bus.learningIdentity.value!.taskId;
    await _tap(tester, find.text('Ohne Mikro weiter'));
    expect(bus.learningIdentity.value!.taskId, isNot(original));
    expect(speech.starts, 0);
    expect(app.learningDailyDone(), 0);
    expect(app.learningSkills(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  group('Lesemodus hört wirklich zu (Heinz, 11.12.2026)', () {
    Future<(_Speech, _ReadingState)> mountReading(WidgetTester tester) async {
      final speech = _Speech();
      final app = await _mount(tester, _Speech());
      LumoVoice.instance.isEnabled = false;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ReadingContent(
                  appState: app, onBack: () {}, speechListener: speech))));
      await _frames(tester);
      return (speech, app);
    }

    ReadingActiveSentenceView view(WidgetTester tester) =>
        tester.widget<ReadingActiveSentenceView>(
            find.byType(ReadingActiveSentenceView));

    testWidgets('Markierung folgt jedem gelesenen Wort sofort',
        (tester) async {
      final (speech, _) = await mountReading(tester);
      final sentence =
          LumoCompanionRequests.instance.taskContext.value!.prompt;
      final words = sentence.split(' ');
      expect(words.length, greaterThanOrEqualTo(3));
      await _tap(tester, find.byIcon(Icons.mic_rounded));
      for (var count = 1; count < words.length; count++) {
        speech.emit(words.take(count).join(' '));
        await tester.pump();
        expect(view(tester).readCount, count, reason: words[count - 1]);
        expect(view(tester).activeWordIndex, count, reason: words[count]);
      }
      // A word the recognizer did not catch does not freeze the trail.
      speech.emit('${words.first} ähm ${words.skip(1).join(' ')}');
      await tester.pump();
      expect(view(tester).readCount, words.length);
      // A revised, shorter preview does not pull the trail back.
      speech.emit(words.first);
      await tester.pump();
      expect(view(tester).readCount, words.length);
    });

    testWidgets(
        'erkannter Satz ohne Konfidenzwert wird angenommen und Lumo fragt '
        'nach dem letzten Wort sofort das Ergebnis ab', (tester) async {
      final (speech, app) = await mountReading(tester);
      final bus = LumoCompanionRequests.instance;
      final sentence = bus.taskContext.value!.prompt;
      await _tap(tester, find.byIcon(Icons.mic_rounded));
      speech.emit(sentence);
      await tester.pump(ReadingContent.sentenceHeardGrace ~/ 2);
      expect(speech.stops, 0);
      await tester.pump(ReadingContent.sentenceHeardGrace);
      expect(speech.stops, 1);
      // Android's on-device recognizer reports no confidence (-1 -> null).
      speech.finish('$sentence ', confidence: null);
      await _frames(tester);
      final id = SkillRecord.makeId('Lesen', 'Sätze vorlesen');
      expect(app.learningSkills()[id]!.correct, 1);
      expect(app.learningSkills()[id]!.wrong, 0);
      expect(find.textContaining('Das war kein Fehler.'), findsNothing);
      expect(bus.taskContext.value!.prompt, isNot(sentence));
      expect(app.state.stars, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('niedrige Konfidenz bei richtig gelesenem Satz zählt',
        (tester) async {
      final (speech, app) = await mountReading(tester);
      final sentence =
          LumoCompanionRequests.instance.taskContext.value!.prompt;
      await _tap(tester, find.byIcon(Icons.mic_rounded));
      speech.finish(sentence, confidence: .37);
      await _frames(tester);
      final id = SkillRecord.makeId('Lesen', 'Sätze vorlesen');
      expect(app.learningSkills()[id]!.correct, 1);
      expect(find.textContaining('Das war kein Fehler.'), findsNothing);
    });

    testWidgets('falsch gelesenes Wort bekommt einen echten Hinweis statt '
        '„nicht verstanden“', (tester) async {
      final (speech, app) = await mountReading(tester);
      final sentence =
          LumoCompanionRequests.instance.taskContext.value!.prompt;
      final words = sentence.split(' ');
      // Long sentences tolerate one off word; half the words are clearly off.
      final misread = [...words];
      for (var index = 1; index <= words.length ~/ 2; index++) {
        misread[index] = index.isEven ? 'Zitrone' : 'Rakete';
      }
      await _tap(tester, find.byIcon(Icons.mic_rounded));
      speech.finish(misread.join(' '), confidence: null);
      await _frames(tester);
      expect(find.textContaining('Das war kein Fehler.'), findsNothing);
      expect(
          find.textContaining(RegExp('Schau auf|Lies den Satz')), findsWidgets);
      final id = SkillRecord.makeId('Lesen', 'Sätze vorlesen');
      expect(app.learningSkills()[id], isNull);
      expect(LumoCompanionRequests.instance.taskContext.value!.prompt,
          sentence);
    });

    testWidgets('eine Alternative der Erkennung rettet ein verhörtes Wort',
        (tester) async {
      final (speech, app) = await mountReading(tester);
      final sentence =
          LumoCompanionRequests.instance.taskContext.value!.prompt;
      final words = sentence.split(' ');
      final misheard = [...words]..[words.length - 1] = 'Zitrone.';
      await _tap(tester, find.byIcon(Icons.mic_rounded));
      speech.finish(misheard.join(' '),
          confidence: null, alternatives: [sentence]);
      await _frames(tester);
      final id = SkillRecord.makeId('Lesen', 'Sätze vorlesen');
      expect(app.learningSkills()[id]!.correct, 1);
    });

    testWidgets('fremdes Gerede wird weder angenommen noch als Fehler gezählt',
        (tester) async {
      final (speech, app) = await mountReading(tester);
      final sentence =
          LumoCompanionRequests.instance.taskContext.value!.prompt;
      await _tap(tester, find.byIcon(Icons.mic_rounded));
      speech.finish('ja', confidence: null);
      await _frames(tester);
      expect(find.textContaining('Das war kein Fehler.'), findsWidgets);
      expect(app.learningSkills(), isEmpty);
      expect(LumoCompanionRequests.instance.taskContext.value!.prompt,
          sentence);
    });
  });
}
