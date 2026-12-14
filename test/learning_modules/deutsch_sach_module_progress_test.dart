import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/native_storage_fixture.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/learning_profile_engine.dart';
import 'package:lumo_lernen/core/lumo_sound.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/progress_repository.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/features/learning_modules/learning_module_registry.dart';
import 'package:lumo_lernen/features/learning_modules/wort_diktat/wort_diktat_screen.dart';
import 'package:lumo_lernen/features/learning_modules/zeitformen/zeitformen_screen.dart';
import 'package:lumo_lernen/features/teacher_mode/topic_curriculum.dart';
import 'package:lumo_lernen/features/writing/widgets/lumo_ink_surface.dart';
import 'package:lumo_lernen/widgets/design/lumo_learning_module_frame.dart';

class _ControlledWallet extends RewardWalletRepository {
  bool reject = false;
  Completer<void>? gate;
  final transactions = <(int, int)>[];

  @override
  Future<RewardWallet> applyRewardDelta({
    int starsDelta = 0,
    int xpDelta = 0,
    String? ownerId,
  }) async {
    transactions.add((starsDelta, xpDelta));
    if (reject) throw StateError('Wallet storage unavailable');
    await gate?.future;
    return super.applyRewardDelta(
      starsDelta: starsDelta,
      xpDelta: xpDelta,
    );
  }
}

class _ControlledProgress extends ProgressRepository {
  bool reject = false;
  Completer<void>? gate;

  @override
  Future<void> saveSkills(Map<String, SkillRecord> skills) async {
    if (reject) throw StateError('Learning storage unavailable');
    await gate?.future;
    await super.saveSkills(skills);
  }
}

class _ModuleCase {
  const _ModuleCase(this.topicId, this.subject, this.unit, this.correctXp);

  final String topicId;
  final String subject;
  final String unit;
  final int correctXp;
}

const _modules = [
  _ModuleCase('d2_artikel', 'Deutsch', 'Der/Die/Das', 6),
  _ModuleCase('d2_mehrzahl', 'Deutsch', 'Mehrzahl', 7),
  _ModuleCase('d3_wortarten', 'Deutsch', 'Wortarten', 7),
  _ModuleCase('d3_zeitformen', 'Deutsch', 'Zeitformen', 7),
  _ModuleCase('d1_woerter', 'Deutsch', 'Erste Wörter', 8),
  _ModuleCase('s1_tiere', 'Sachunterricht', 'Tiere', 7),
  _ModuleCase('s1_farben', 'Sachunterricht', 'Farben', 7),
  _ModuleCase('s2_jahreszeiten', 'Sachunterricht', 'Jahreszeiten', 7),
  _ModuleCase('s2_wetter', 'Sachunterricht', 'Wetter', 7),
  _ModuleCase('s2_verkehr', 'Sachunterricht', 'Verkehr', 8),
];

// All current traffic quiz correct options (the green-light card has a
// distractor identical to the stop instruction on the red-light card).
const _trafficCorrect = {
  'Schauen und sicher überqueren',
  'Am Zebrastreifen',
  'Sichere Überquerung für Fußgänger',
  'Links, rechts, links',
  'Einen Helm',
  'Am Gehsteig',
  'Ein rotes Achteck',
  'Passend gesichert und angeschnallt',
  'In der Dunkelheit',
  'Achtung, mögliche Gefahr',
  'Bremsen und den Weg kontrollieren',
  'Dort können andere dich schlecht sehen',
  'Hinter dem Schranken warten',
  'Reflektierende Kleidung tragen',
  'Erst nach dem vollständigen Anhalten',
  'Die Fahrerin oder der Fahrer sieht dich womöglich nicht',
  'Anhalten und Erwachsene um Hilfe bitten',
  'Verkehr beobachten und sicheren Weg wählen',
  'Damit du sicher anhalten kannst',
  'Vorsichtig bleiben und die Bedeutung klären',
  'Langsam und besonders aufmerksam bewegen',
  'Warten und nicht losgehen',
  'Weiter aufmerksam schauen, dann sicher gehen',
  'Die Augen zumachen',
  'Auf Fahrzeuge aus mehreren Richtungen achten',
  'Eine vertrauenswürdige erwachsene Person fragen',
  'Absperrungen beachten und Abstand halten',
  'Andere rechtzeitig auf dich aufmerksam machen',
  'Man übersieht leicht den Verkehr',
};
String _trafficRight(WidgetTester tester, List<String> options) {
  if (find.text('Die Ampel ist rot. Was machst du?').evaluate().isNotEmpty) {
    return 'Stehen bleiben';
  }
  return options.singleWhere(_trafficCorrect.contains);
}

List<String> _trafficOptions(WidgetTester tester) => tester
    .widgetList<LumoLessonAnswerTap>(find.byType(LumoLessonAnswerTap))
    .map((tap) => ((tap.child as AnimatedContainer).child! as Text).data!)
    .toList();

// Grammar expectations come from the visible noun, independently of the
// screen's answer closures, private state, and persisted correctness flag.
const _articles = {
  'Hund': 'der',
  'Apfel': 'der',
  'Ball': 'der',
  'Baum': 'der',
  // The module shows a chair picture and therefore asks for "Sessel".
  'Sessel': 'der',
  'Vogel': 'der',
  'Schuh': 'der',
  'Bus': 'der',
  'Mond': 'der',
  'Katze': 'die',
  'Blume': 'die',
  'Sonne': 'die',
  'Banane': 'die',
  'Maus': 'die',
  'Tasche': 'die',
  'Uhr': 'die',
  'Lampe': 'die',
  'Tür': 'die',
  'Auto': 'das',
  'Haus': 'das',
  'Kind': 'das',
  'Buch': 'das',
  'Brot': 'das',
  'Pferd': 'das',
  'Wasser': 'das',
  'Bett': 'das',
  'Fahrrad': 'das',
};

Future<void> _frames(WidgetTester tester, [int count = 200]) async {
  // UI/feedback use the fake clock, while _open loads cached storage Futures
  // in runAsync. Give that real event loop a turn between frames so an awaited
  // profile selection/save can finish before advancing the feedback clock.
  for (var frame = 0; frame < count; frame++) {
    await tester.pump(const Duration(microseconds: 16667));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

Future<Type> _open(
  WidgetTester tester,
  LumoAppState app,
  String topicId, {
  Widget? instrumentedModule,
  AppSettings settings = const AppSettings(
    soundEnabled: false,
    voiceEnabled: false,
    autoReadEnabled: false,
  ),
}) async {
  await tester.binding.setSurfaceSize(const Size(840, 1000));
  app.updateSettings(settings);
  final ready = await tester.runAsync(() async {
    await app.hydrateFromWallet().timeout(const Duration(seconds: 15));
    await app.loadLearningProfile().timeout(const Duration(seconds: 15));
    return true;
  });
  expect(ready, isTrue,
      reason: 'The real wallet and learning profile must load');
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(MaterialApp(
    navigatorKey: navigator,
    home: const Scaffold(body: Text('Modulauswahl')),
  ));
  final module =
      instrumentedModule ?? LearningModuleRegistry.builderFor(topicId, app);
  expect(module, isNotNull);
  unawaited(navigator.currentState!.push(MaterialPageRoute<void>(
    builder: (_) => module!,
  )));
  await _frames(tester, 50);
  expect(find.byType(module!.runtimeType), findsOneWidget);
  expect(_taskLabel(tester), matches(RegExp(r'^(Aufgabe|Wort) 1 / \d+$')));
  return module.runtimeType;
}

String _taskLabel(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((text) => text.data ?? '')
    .singleWhere(
        (text) => RegExp(r'^(Aufgabe|Wort) \d+ / \d+$').hasMatch(text));

void _expectTask(WidgetTester tester, String initialLabel, int task) {
  expect(
      _taskLabel(tester), initialLabel.replaceFirst(RegExp(r'\d+'), '$task'));
}

String _visibleNoun(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((text) => text.data ?? '')
    .singleWhere(_articles.containsKey);

Future<void> _tapText(
  WidgetTester tester,
  String text, {
  int frames = 200,
}) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await _frames(tester, frames);
}

Finder _firstVisibleAnswer() => find
    .byWidgetPredicate((widget) =>
        (widget is LumoLessonAnswerTap && widget.onTap != null) ||
        (widget is GestureDetector &&
            widget.onTap != null &&
            widget.child is AnimatedContainer))
    .first;

Future<void> _revealWrittenWord(WidgetTester tester) async {
  expect(find.text('Das richtige Wort war:'), findsNothing);
  final screen = find.byType(WortDiktatScreen);
  expect(screen, findsOneWidget);
  final rows = find.descendant(
    of: screen,
    matching: find.byType(LumoInkSurface),
  );
  expect(rows, findsNWidgets(4));
  final canvas = rows.at(0);
  await tester.ensureVisible(canvas);
  await tester.pump();
  expect(canvas.hitTestable(), findsOneWidget);
  await tester.drag(canvas, const Offset(70, 20));
  await tester.pump();
  await _tapText(tester, 'Fertig ✓', frames: 40);
  expect(find.text('Das richtige Wort war:'), findsOneWidget);
  expect(find.text('Wie war dein Wort?'), findsOneWidget);
}

String _revealedWord(WidgetTester tester) {
  final word = find.byKey(const ValueKey('diktat-revealed-word'));
  expect(word, findsOneWidget);
  final text = tester.widget<Text>(word).data!;
  expect(text, matches(RegExp(r'^[A-ZÄÖÜ]{2,}$')));
  return text;
}

Future<void> _assertStored(
  WidgetTester tester, {
  required _ModuleCase module,
  required int correct,
  required int wrong,
  required int stars,
  required int xp,
  int hints = 0,
}) async {
  await tester.runAsync(() async {
    final restored = LumoAppState(walletRepository: RewardWalletRepository());
    try {
      await restored.hydrateFromWallet();
      await restored.loadLearningProfile();
      final id = SkillRecord.makeId(module.subject, module.unit);
      expect(restored.learningSkills().keys, [id]);
      final skill = restored.learningSkills()[id]!;
      expect(skill.subject, module.subject);
      expect(skill.unit, module.unit);
      expect(skill.correct, correct);
      expect(skill.wrong, wrong);
      expect(skill.attempts, correct + wrong);
      expect(skill.hintCount, hints);
      expect(
          restored.learningProfile.lastTopics, {module.subject: module.unit});
      expect(restored.learningDailyDone(), correct);
      expect(
          restored
              .learningProfileDailyMap()
              .values
              .fold<int>(0, (total, daily) => total + daily),
          correct);
      expect(restored.state.stars, stars);
      expect(restored.state.xp, xp);
    } finally {
      restored.dispose();
    }
  });
}

Future<void> _dispose(WidgetTester tester, LumoAppState app) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  app.dispose();
  await tester.binding.setSurfaceSize(null);
  expect(tester.takeException(), isNull);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final fonts =
        '${File(Platform.resolvedExecutable).parent.parent.parent.path}/material_fonts';
    for (final entry in {
      'Nunito': 'Roboto-Regular.ttf',
      'MaterialIcons': 'MaterialIcons-Regular.otf',
    }.entries) {
      final file = File('$fonts/${entry.value}');
      if (!file.existsSync()) continue;
      final loader = FontLoader(entry.key);
      loader.addFont(
          Future.value(ByteData.sublistView(await file.readAsBytes())));
      await loader.load();
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LumoVoice.instance.isEnabled = false;
    LumoSound.instance.muted = true;
  });

  for (final module in _modules) {
    testWidgets(
        '${module.topicId} real registry answer persists its exact subject and topic',
        (tester) async {
      expect(TopicCurriculum.of(module.topicId)!.title, module.unit);
      final wallet = await nativeStorageFixture(tester, _ControlledWallet.new);
      final app = await nativeStorageFixture(
          tester, () => LumoAppState(walletRepository: wallet));
      await _open(tester, app, module.topicId);
      final initialTask = _taskLabel(tester);
      if (module.topicId == 'd1_woerter') {
        await _revealWrittenWord(tester);
        await _tapText(tester, 'Nochmal\nüben');
      } else if (module.topicId == 's2_verkehr') {
        final right = _trafficRight(tester, _trafficOptions(tester));
        await _tapText(tester, right);
      } else {
        final answer = _firstVisibleAnswer();
        await tester.ensureVisible(answer);
        await tester.pump();
        await tester.tap(answer);
        await _frames(tester);
      }
      _expectTask(tester, initialTask, 2);
      // This matrix checks persistence and topic routing. Correctness for a
      // random first option is inferred from the module's actual star award.
      // The dedicated article test below checks answer quality independently.
      expect(app.state.stars, anyOf(0, 1));
      final correct = app.state.stars;
      expect(wallet.transactions,
          correct == 1 ? [(1, module.correctXp)] : isEmpty);
      await _assertStored(tester,
          module: module,
          correct: correct,
          wrong: 1 - correct,
          stars: correct,
          xp: correct * module.correctXp);
      await _dispose(tester, app);
    });
  }

  for (final secondCorrect in [true, false]) {
    testWidgets(
        'traffic retry stays on the task, then second correct=$secondCorrect',
        (tester) async {
      final wallet = await nativeStorageFixture(tester, _ControlledWallet.new);
      final app = await nativeStorageFixture(
          tester, () => LumoAppState(walletRepository: wallet));
      await _open(tester, app, 's2_verkehr');
      final initialTask = _taskLabel(tester);
      final options = _trafficOptions(tester);
      expect(options, hasLength(4));
      final right = _trafficRight(tester, options);
      final wrong = options.where((option) => option != right).toList();
      await _tapText(tester, wrong.first);
      _expectTask(tester, initialTask, 1);
      expect(find.byKey(const ValueKey('verkehr-retry-hint')), findsOneWidget);
      expect(find.byKey(const ValueKey('verkehr-continue')), findsNothing);
      expect(app.state.stars, 0);
      await _tapText(tester, wrong.first, frames: 10);
      await _assertStored(tester,
          module: _modules.last, correct: 0, wrong: 1, stars: 0, xp: 0);
      await _tapText(tester, secondCorrect ? right : wrong[1]);
      if (!secondCorrect) {
        _expectTask(tester, initialTask, 1);
        expect(find.textContaining('Passende Antwort:'), findsOneWidget);
        await _tapText(tester, 'Weiter zur nächsten Frage');
      }
      _expectTask(tester, initialTask, 2);
      final correct = secondCorrect ? 1 : 0;
      expect(wallet.transactions, secondCorrect ? [(1, 8)] : isEmpty);
      await _assertStored(tester,
          module: _modules.last,
          correct: correct,
          wrong: 2 - correct,
          stars: correct,
          xp: correct * 8,
          hints: 1);
      await _dispose(tester, app);
    });
  }

  testWidgets('tense narration reads the displayed sentence or all choices',
      (tester) async {
    final app = await nativeStorageFixture(tester, LumoAppState.new);
    final prompts = <String>[];
    await _open(tester, app, 'd3_zeitformen',
        instrumentedModule:
            ZeitformenScreen(appState: app, narratePrompt: prompts.add),
        settings: const AppSettings(soundEnabled: false));
    final observedModes = <int>{};
    for (var index = 1; index <= 20; index++) {
      expect(prompts, hasLength(index));
      final prompt = prompts.last;
      final options = tester
          .widgetList<LumoLessonAnswerTap>(find.byType(LumoLessonAnswerTap))
          .toList();
      observedModes.add(options.length);
      if (options.length == 3) {
        final visible = tester
            .widgetList<Text>(find.byType(Text))
            .map((item) => item.data ?? '')
            .singleWhere((text) => text.startsWith('"') && text.endsWith('"'));
        expect(prompt, contains(visible.substring(1, visible.length - 1)));
        expect(prompt, endsWith('In welcher Zeit steht der Satz?'));
      } else {
        expect(options, hasLength(4));
        final visible = options
            .map((tap) =>
                ((tap.child as AnimatedContainer).child! as Text).data!)
            .join(' ');
        expect(prompt, startsWith('Welcher Satz steht in der '));
        expect(prompt, endsWith(visible));
      }
      if (index == 20) break;
      final first = _firstVisibleAnswer();
      await tester.ensureVisible(first);
      await tester.pump();
      await tester.tap(first);
      await _frames(tester, 115);
      if (index == 10) {
        await _tapText(tester, 'Weiter mit Runde 2', frames: 40);
      }
    }
    expect(observedModes, {3, 4});
    await _dispose(tester, app);
  });

  for (final (label, settings) in [
    ('voice disabled', const AppSettings(voiceEnabled: false)),
    ('automatic reading disabled', const AppSettings(autoReadEnabled: false)),
    ('calm mode', const AppSettings(calmMode: true)),
  ]) {
    testWidgets('tense narration honors $label', (tester) async {
      final app = await nativeStorageFixture(tester, LumoAppState.new);
      final prompts = <String>[];
      await _open(tester, app, 'd3_zeitformen',
          instrumentedModule:
              ZeitformenScreen(appState: app, narratePrompt: prompts.add),
          settings: settings.copyWith(soundEnabled: false));
      expect(prompts, isEmpty);
      await _dispose(tester, app);
    });
  }

  testWidgets('traffic runs all 30 distinct cards across three rounds',
      (tester) async {
    final wallet = await nativeStorageFixture(tester, _ControlledWallet.new);
    final app = await nativeStorageFixture(
        tester, () => LumoAppState(walletRepository: wallet));
    await _open(tester, app, 's2_verkehr');
    final seen = <String>{};
    for (var index = 1; index <= 30; index++) {
      expect(_taskLabel(tester), 'Aufgabe $index / 30');
      final right = _trafficRight(tester, _trafficOptions(tester));
      expect(seen.add(right), isTrue, reason: 'No repeated card this session');
      await _tapText(tester, right, frames: 152);
      if (index == 10 || index == 20) {
        expect(
            find.byKey(const ValueKey('module-round-break')), findsOneWidget);
        await _tapText(tester, 'Weiter mit Runde ${index ~/ 10 + 1}',
            frames: 50);
      }
    }
    expect(find.text('30 / 30 richtig!'), findsOneWidget);
    expect(
        wallet.transactions.where((entry) => entry == (1, 8)), hasLength(30));
    expect(wallet.transactions.last, (5, 360));
    await _assertStored(tester,
        module: _modules.last, correct: 30, wrong: 0, stars: 35, xp: 600);
    await _dispose(tester, app);
  });

  testWidgets(
      'visible noun determines right and wrong articles and only right advances Daily',
      (tester) async {
    final wallet = await nativeStorageFixture(tester, _ControlledWallet.new);
    final app = await nativeStorageFixture(
        tester, () => LumoAppState(walletRepository: wallet));
    await _open(tester, app, 'd2_artikel');
    final initialTask = _taskLabel(tester);
    final firstWord = _visibleNoun(tester);
    await _tapText(tester, _articles[firstWord]!);
    _expectTask(tester, initialTask, 2);
    await _assertStored(tester,
        module: _modules.first, correct: 1, wrong: 0, stars: 1, xp: 6);
    final nextWord = _visibleNoun(tester);
    final wrong = ['der', 'die', 'das']
        .firstWhere((article) => article != _articles[nextWord]);
    await _tapText(tester, wrong);
    _expectTask(tester, initialTask, 3);
    expect(wallet.transactions, [(1, 6)]);
    await _assertStored(tester,
        module: _modules.first, correct: 1, wrong: 1, stars: 1, xp: 6);
    await _dispose(tester, app);
  });

  testWidgets(
      'article wallet rejection blocks Back and task change; duplicate retries save one answer',
      (tester) async {
    final wallet = await nativeStorageFixture(tester, _ControlledWallet.new);
    final app = await nativeStorageFixture(
        tester, () => LumoAppState(walletRepository: wallet));
    final screen = await _open(tester, app, 'd2_artikel');
    final initialTask = _taskLabel(tester);
    final word = _visibleNoun(tester);
    wallet.reject = true;
    final answer = tester.getCenter(find.text(_articles[word]!));
    await tester.tapAt(answer);
    await tester.tapAt(answer);
    await _frames(tester);
    expect(find.text('Erneut versuchen'), findsOneWidget);
    expect(_taskLabel(tester), initialTask);
    expect(_visibleNoun(tester), word);
    expect(wallet.transactions, [(1, 6)]);
    await tester.binding.handlePopRoute();
    await _frames(tester, 20);
    expect(find.byType(screen), findsOneWidget);
    // The pending scope intentionally absorbs the toolbar's pointer event.
    await tester.tapAt(
        tester.getCenter(find.byKey(const ValueKey('learning-module-back'))));
    await _frames(tester, 20);
    expect(find.byType(screen), findsOneWidget);
    wallet.reject = false;
    wallet.gate = Completer<void>();
    final retry = tester.getCenter(find.text('Erneut versuchen'));
    await tester.tapAt(retry);
    await tester.tapAt(retry);
    await _frames(tester);
    expect(_taskLabel(tester), initialTask);
    expect(_visibleNoun(tester), word);
    wallet.gate!.complete();
    await _frames(tester);
    _expectTask(tester, initialTask, 2);
    expect(wallet.transactions, [(1, 6), (1, 6)]);
    await _assertStored(tester,
        module: _modules.first, correct: 1, wrong: 0, stars: 1, xp: 6);
    await tester.binding.handlePopRoute();
    await _frames(tester, 40);
    expect(find.byType(screen), findsNothing);
    await _dispose(tester, app);
  });

  testWidgets(
      'article learning-save rejection retries existing counters without another reward',
      (tester) async {
    final progress =
        await nativeStorageFixture(tester, _ControlledProgress.new);
    final wallet = await nativeStorageFixture(tester, _ControlledWallet.new);
    final app = await nativeStorageFixture(
        tester,
        () => LumoAppState(
            walletRepository: wallet,
            learningProfile: LearningProfileEngine(repository: progress)));
    final screen = await _open(tester, app, 'd2_artikel');
    final initialTask = _taskLabel(tester);
    final word = _visibleNoun(tester);
    progress.reject = true;
    await _tapText(tester, _articles[word]!);
    expect(find.text('Erneut versuchen'), findsOneWidget);
    expect(_taskLabel(tester), initialTask);
    expect(_visibleNoun(tester), word);
    expect(app.learningDailyDone(), 1);
    expect(app.learningSkills().values.single.correct, 1);
    expect(wallet.transactions, [(1, 6)]);
    final storedDaily =
        await tester.runAsync(() => ProgressRepository().loadDaily());
    expect(storedDaily!.values.fold<int>(0, (a, b) => a + b), 0);
    await tester.binding.handlePopRoute();
    await _frames(tester, 20);
    expect(find.byType(screen), findsOneWidget);
    progress.reject = false;
    progress.gate = Completer<void>();
    final retry = tester.getCenter(find.text('Erneut versuchen'));
    await tester.tapAt(retry);
    await tester.tapAt(retry);
    await _frames(tester);
    expect(_taskLabel(tester), initialTask);
    expect(app.learningSkills().values.single.correct, 1);
    progress.gate!.complete();
    await _frames(tester);
    _expectTask(tester, initialTask, 2);
    expect(wallet.transactions, [(1, 6)]);
    await _assertStored(tester,
        module: _modules.first, correct: 1, wrong: 0, stars: 1, xp: 6);
    await _dispose(tester, app);
  });

  testWidgets(
      'pending wrong article rejects a second answer until learning storage finishes',
      (tester) async {
    final progress =
        await nativeStorageFixture(tester, _ControlledProgress.new);
    final wallet = await nativeStorageFixture(tester, _ControlledWallet.new);
    final app = await nativeStorageFixture(
        tester,
        () => LumoAppState(
            walletRepository: wallet,
            learningProfile: LearningProfileEngine(repository: progress)));
    await _open(tester, app, 'd2_artikel');
    final initialTask = _taskLabel(tester);
    final word = _visibleNoun(tester);
    final correct = _articles[word]!;
    final wrong = ['der', 'die', 'das'].firstWhere((value) => value != correct);
    progress.gate = Completer<void>();
    await _tapText(tester, wrong, frames: 2);
    // This is intentionally aimed at an answer behind the pending save scope.
    await tester.tapAt(tester.getCenter(find.text(correct)));
    await _frames(tester);
    expect(_taskLabel(tester), initialTask);
    expect(_visibleNoun(tester), word);
    expect(wallet.transactions, isEmpty);
    progress.gate!.complete();
    await _frames(tester);
    _expectTask(tester, initialTask, 2);
    await _assertStored(tester,
        module: _modules.first, correct: 0, wrong: 1, stars: 0, xp: 0);
    await _tapText(tester, _articles[_visibleNoun(tester)]!);
    await _assertStored(tester,
        module: _modules.first, correct: 1, wrong: 1, stars: 1, xp: 6);
    await _dispose(tester, app);
  });

  testWidgets(
      'saved article feedback waits for foreground before showing the next word',
      (tester) async {
    final app = await nativeStorageFixture(
        tester, () => LumoAppState(walletRepository: RewardWalletRepository()));
    await _open(tester, app, 'd2_artikel');
    final initialTask = _taskLabel(tester);
    final word = _visibleNoun(tester);
    await _tapText(tester, _articles[word]!, frames: 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    try {
      await _frames(tester);
      expect(_taskLabel(tester), initialTask);
      expect(_visibleNoun(tester), word);
      await _assertStored(tester,
          module: _modules.first, correct: 1, wrong: 0, stars: 1, xp: 6);
    } finally {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }
    await _frames(tester);
    _expectTask(tester, initialTask, 2);
    await _dispose(tester, app);
  });

  testWidgets(
      'actual Diktat canvas and duplicate self-ratings persist one correct and one wrong word',
      (tester) async {
    final wallet = await nativeStorageFixture(tester, _ControlledWallet.new);
    final app = await nativeStorageFixture(
        tester, () => LumoAppState(walletRepository: wallet));
    final screen = await _open(tester, app, 'd1_woerter');
    final initialTask = _taskLabel(tester);
    await _revealWrittenWord(tester);
    final word = _revealedWord(tester);
    wallet.gate = Completer<void>();
    final right = tester.getCenter(find.text('Ich hatte\nes richtig!'));
    await tester.tapAt(right);
    await tester.tapAt(right);
    await _frames(tester);
    expect(_taskLabel(tester), initialTask);
    expect(_revealedWord(tester), word);
    expect(wallet.transactions, [(1, 8)]);
    await tester.binding.handlePopRoute();
    await _frames(tester, 20);
    expect(find.byType(screen), findsOneWidget);
    wallet.gate!.complete();
    await _frames(tester);
    _expectTask(tester, initialTask, 2);
    expect(find.text('Das richtige Wort war:'), findsNothing);
    await _revealWrittenWord(tester);
    final wrong = tester.getCenter(find.text('Nochmal\nüben'));
    await tester.tapAt(wrong);
    await tester.tapAt(wrong);
    await _frames(tester);
    _expectTask(tester, initialTask, 3);
    expect(wallet.transactions, [(1, 8)]);
    await _assertStored(tester,
        module: _modules[4], correct: 1, wrong: 1, stars: 1, xp: 8);
    await _dispose(tester, app);
  });

  testWidgets(
      'two complete actual Diktat sessions show twenty words and award each earned bonus without extra Daily',
      (tester) async {
    final wallet = await nativeStorageFixture(tester, _ControlledWallet.new);
    final app = await nativeStorageFixture(
        tester, () => LumoAppState(walletRepository: wallet));
    for (var session = 1; session <= 2; session++) {
      final screen = await _open(tester, app, 'd1_woerter');
      for (var word = 1; word <= 20; word++) {
        expect(find.text('Wort $word / 20'), findsOneWidget);
        await _revealWrittenWord(tester);
        await _tapText(tester, 'Ich hatte\nes richtig!', frames: 70);
      }
      expect(find.text('🎉 Diktat fertig!'), findsOneWidget);
      expect(find.text('20 / 20 richtig geschrieben!'), findsOneWidget);
      expect(wallet.transactions.where((reward) => reward == (1, 8)),
          hasLength(session * 20));
      expect(wallet.transactions.where((reward) => reward == (5, 240)),
          hasLength(session));
      await _assertStored(tester,
          module: _modules[4],
          correct: session * 20,
          wrong: 0,
          stars: session * 25,
          xp: session * 400);
      await _tapText(tester, 'Fertig', frames: 40);
      expect(find.byType(screen), findsNothing);
      expect(find.text('Modulauswahl'), findsOneWidget);
    }
    await _dispose(tester, app);
  });
}
