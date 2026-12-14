import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_shell.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/core/user_profile.dart';
import 'package:lumo_lernen/features/tutorial/lumo_tutorial.dart';
import 'package:lumo_lernen/features/tutorial/lumo_tutorial_host.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lumos geführte erste Runde in der echten App-Hülle: Die Tour zeigt auf
/// echte Bedienelemente und geht nur weiter, wenn das Kind dort ankommt.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final tutorial = LumoTutorial.instance;
  const profileId = 'tutorial-kind';
  const storeKey = '${LumoTutorial.storePrefix}$profileId';
  final created = DateTime(2026, 12, 10);

  setUpAll(() async {
    final font = FontLoader('Nunito')
      ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Nunito-ExtraBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Nunito-Black.ttf'));
    await font.load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });

  Future<void> prepare({
    String? stored = '{"status":"pending","anchor":""}',
    bool calm = true,
    bool voice = false,
    Map<String, Object> more = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      'lumo_app_settings_v1': jsonEncode(AppSettings(
        voiceEnabled: voice,
        autoReadEnabled: false,
        microphoneEnabled: false,
        aiProxyEnabled: false,
        reduceAnimations: calm,
        calmMode: calm,
      ).toJson()),
      if (stored != null) storeKey: stored,
      ...more,
    });
    LumoVoice.instance.isEnabled = false;
    await RewardWalletRepository.instance.reset();
    LumoTutorial.enabledInTests = true;
    tutorial.debugReset();
  }

  tearDown(() {
    LumoTutorial.enabledInTests = false;
    tutorial.debugReset();
  });

  Future<void> ticks(WidgetTester tester, [int count = 8]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(LumoTutorial.tick);
    }
  }

  Future<void> start(WidgetTester tester,
      {Size size = const Size(412, 892), int grade = 1}) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: LumoAppTheme.light(),
      navigatorObservers: [tutorial.routes],
      builder: (context, child) => LumoTutorialHost(child: child!),
      home: AppShell(
        profile: UserProfile(
          id: profileId,
          name: 'Mia',
          age: grade + 5,
          grade: grade,
          createdAt: created,
          lastActiveAt: created,
        ),
      ),
    ));
    await ticks(tester, 14);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 300));
  }

  Finder key(String value) => find.byKey(ValueKey(value));

  /// Tippt das echte Bedienelement an – nur möglich, wenn die Tour genau
  /// dort eine Berührung durchlässt.
  Future<void> tapReal(WidgetTester tester, String value) async {
    await ticks(tester, 4);
    final target = key(value).hitTestable();
    expect(target, findsWidgets, reason: '$value ist nicht antippbar');
    await tester.tap(target.first);
    await ticks(tester);
  }

  Future<String> stored() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(storeKey) ?? '';
  }

  testWidgets('neues Profil: ganze Runde nur mit echten Berührungen',
      (tester) async {
    await prepare();
    await start(tester);
    expect(tutorial.step?.id, 'hello');
    expect(key('tutorial-bubble'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final before = {
      for (final k in prefs.getKeys())
        if (k != storeKey) k: prefs.get(k).toString()
    };

    // Ohne Berührung bleibt der Schritt stehen – kein Weiterzählen nach Zeit.
    await ticks(tester, 60);
    expect(tutorial.step?.id, 'hello');

    await tapReal(tester, 'tutorial-next');
    expect(tutorial.step?.id, 'learn');
    await tapReal(tester, 'home-learn');
    expect(tutorial.step?.id, 'subject');
    await tapReal(tester, 'learning-subject-Mathematik');
    expect(tutorial.step?.id, 'unit');
    final unit = find
        .byWidgetPredicate((w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>)
                .value
                .startsWith('learning-unit-Mathematik-'))
        .hitTestable();
    expect(unit, findsWidgets);
    await tester.tap(unit.first);
    await ticks(tester);
    expect(tutorial.step?.id, 'help');
    expect(find.text('9 + 4 = ?'), findsOneWidget);

    await tapReal(tester, 'tutorial-help-me');
    expect(tutorial.step?.id, 'hint');
    expect(key('tutorial-hint'), findsOneWidget);
    await tapReal(tester, 'tutorial-next');
    expect(tutorial.step?.id, 'board');
    await ticks(tester);
    await tapReal(tester, 'tutorial-board-step');
    expect(tutorial.step?.id, 'board-seen');
    await tapReal(tester, 'tutorial-next');
    expect(tutorial.step?.id, 'tutor');
    await ticks(tester);
    await tapReal(tester, 'nachhilfe-open');
    expect(tutorial.step?.id, 'tutor-next');
    await tapReal(tester, 'nachhilfe-weiter');
    expect(tutorial.step?.id, 'tutor-try');
    // Das Kind macht den Schritt selbst: die letzte Perle der ersten Reihe.
    await tapReal(tester, 'nachhilfe-perle-1-9');
    expect(tutorial.step?.id, 'tutor-back');
    await tapReal(tester, 'nachhilfe-zurueck');
    expect(tutorial.step?.id, 'compare');
    expect(find.text('9 + 4 = ?'), findsOneWidget);
    await tapReal(tester, 'tutorial-next');
    expect(tutorial.step?.id, 'answer');
    await ticks(tester);
    await tapReal(tester, 'tutorial-answer-12');
    expect(tutorial.step?.id, 'answer', reason: 'falsche Antwort bleibt');
    await tapReal(tester, 'tutorial-answer-13');
    expect(tutorial.step?.id, 'leave');
    await ticks(tester);
    await tapReal(tester, 'tutorial-practice-home');
    await ticks(tester);
    expect(tutorial.step?.id, 'call');

    await tapReal(tester, 'home-register-call');
    expect(tutorial.step?.id, 'call-demo');
    expect(key('tutorial-call-demo'), findsOneWidget);
    expect(key('tutorial-skip'), findsOneWidget);
    // Beispiel 1: LUMO wartet; falsch, unklar, dann richtig.
    expect(key('tutorial-call-waiting'), findsOneWidget);
    await ticks(tester, 40);
    expect(find.textContaining('Beispiel 1 von 2'), findsOneWidget);
    await tapReal(tester, 'tutorial-call-choice-4');
    expect(find.textContaining('Fast! Schau nochmal.'), findsOneWidget);
    await tester.enterText(key('tutorial-call-input'), 'weiß nicht');
    await tapReal(tester, 'tutorial-call-send');
    expect(find.textContaining('nicht verstanden'), findsOneWidget);
    expect(find.textContaining('Beispiel 1 von 2'), findsOneWidget);
    await tester.enterText(key('tutorial-call-input'), '3');
    await tapReal(tester, 'tutorial-call-send');
    await tapReal(tester, 'tutorial-call-choice-2');
    expect(find.textContaining('10 plus 2 ist 12'), findsOneWidget);
    await tester.ensureVisible(key('tutorial-call-continue'));
    await tapReal(tester, 'tutorial-call-continue');
    expect(find.textContaining('Beispiel 2 von 2'), findsOneWidget);
    await tester.ensureVisible(key('tutorial-call-continue'));
    await tapReal(tester, 'tutorial-call-continue');
    await tester.ensureVisible(key('tutorial-call-continue'));
    await tapReal(tester, 'tutorial-call-continue');
    expect(key('tutorial-call-waiting'), findsOneWidget);
    await tester.ensureVisible(key('tutorial-call-choice-12'));
    await tapReal(tester, 'tutorial-call-choice-12');
    expect(find.textContaining('Drei Reihen mit 4 Kugeln sind 12.'),
        findsOneWidget);
    await tester.ensureVisible(key('tutorial-call-continue'));
    await tapReal(tester, 'tutorial-call-continue');
    expect(key('tutorial-call-ended'), findsOneWidget);
    await tapReal(tester, 'tutorial-call-done');
    await ticks(tester);
    expect(tutorial.step?.id, 'games');

    await tapReal(tester, 'home-games');
    expect(tutorial.step?.id, 'games-seen');
    await tapReal(tester, 'tutorial-next');
    expect(tutorial.step?.id, 'tests');
    await ticks(tester);
    await tapReal(tester, 'lumo-nav-tests');
    expect(tutorial.step?.id, 'tests-seen');
    await tapReal(tester, 'tutorial-next');
    expect(tutorial.step?.id, 'home');
    await ticks(tester);
    await tapReal(tester, 'lumo-nav-start');
    expect(tutorial.step?.id, 'done');
    await tapReal(tester, 'tutorial-next');
    expect(tutorial.running, isFalse);
    expect(key('tutorial-bubble'), findsNothing);
    expect(await stored(), contains('"completed"'));

    // Sterne, XP, Erfolge, Tagesmission und Einstellungen sind unverändert.
    // Neu sind nur Einträge, die die echte Spieleübersicht beim Öffnen
    // selbst anlegt – kein Minutenkonto, kein Kauf, keine Note.
    for (final entry in before.entries) {
      if (entry.key == 'lumo_intro_tour_seen_v1') continue;
      expect(prefs.get(entry.key).toString(), entry.value,
          reason: '${entry.key} wurde verändert');
    }
    final added = prefs.getKeys().difference(before.keys.toSet())
      ..remove(storeKey)
      ..remove('lumo_intro_tour_seen_v1');
    expect(
        added.where((k) =>
            k != 'lumo_game_unlocks_v1' &&
            !k.startsWith('lumo.games.curriculum50.')),
        isEmpty);
    await close(tester);
  });

  Finder pattern(String value) => value.endsWith('*')
      ? find.byWidgetPredicate((w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>)
              .value
              .startsWith(value.substring(0, value.length - 1)))
      : key(value);

  /// Führt genau den laufenden Schritt aus, so wie ein Kind es täte.
  Future<void> act(WidgetTester tester) async {
    final step = tutorial.step!;
    await ticks(tester, 4);
    if (step.id == 'call-demo') {
      for (final value in const [
        'tutorial-call-choice-3',
        'tutorial-call-choice-2',
        'tutorial-call-continue',
        'tutorial-call-continue',
        'tutorial-call-continue',
        'tutorial-call-choice-12',
        'tutorial-call-continue',
        'tutorial-call-done',
      ]) {
        expect(key(value), findsOneWidget,
            reason: '$value fehlt in der Demo; Texte: '
                '${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).whereType<String>().take(30).toList()}');
        await tester.ensureVisible(key(value));
        await tapReal(tester, value);
      }
      await ticks(tester);
      return;
    }
    if (step.id == 'tutor-try') {
      await tapReal(tester, 'nachhilfe-perle-1-9');
      return;
    }
    if (step.id == 'answer') {
      await tapReal(tester, 'tutorial-answer-13');
      return;
    }
    if (step.explains) {
      await tapReal(tester, 'tutorial-next');
      return;
    }
    // Wie ein Kind: warten, bis das Ziel sichtbar ist (Lumo rollt notfalls
    // selbst dorthin), dann eine sichtbare Stelle des Ziels antippen.
    for (var wait = 0; wait < 14; wait++) {
      for (final target in step.targets) {
        for (final element in pattern(target).evaluate()) {
          final box = element.renderObject;
          if (box is! RenderBox || !box.hasSize) continue;
          for (final spot in const [
            Alignment.center,
            Alignment(0, -.6),
            Alignment(0, .6),
            Alignment(-.6, 0),
            Alignment(.6, 0),
          ]) {
            final at = box.localToGlobal(spot.alongSize(box.size));
            final result = HitTestResult();
            WidgetsBinding.instance
                .hitTestInView(result, at, tester.view.viewId);
            if (result.path.any((entry) => identical(entry.target, box))) {
              expect(tutorial.targetLost, isFalse,
                  reason: '${step.id}: Lumo hat das Ziel nicht gezeigt');
              await tester.tapAt(at);
              await ticks(tester);
              return;
            }
          }
        }
      }
      await ticks(tester, 4);
    }
    final seen = <String>[];
    for (final target in step.targets) {
      for (final element in pattern(target).evaluate()) {
        final rect = tester.getRect(find.byWidget(element.widget));
        final result = HitTestResult();
        WidgetsBinding.instance
            .hitTestInView(result, rect.center, tester.view.viewId);
        final path = result.path
            .take(6)
            .map((e) => e.target is RenderObject
                ? '${(e.target as RenderObject).debugCreator}'
                    .split(' ←')
                    .take(2)
                    .join('<')
                : '${e.target.runtimeType}')
            .join(' | ');
        final clips = <String>[];
        for (RenderObject? node = element.renderObject?.parent;
            node != null;
            node = node.parent) {
          if (node is RenderBox &&
              (node is RenderAbstractViewport ||
                  node is RenderClipRect ||
                  node is RenderClipRRect)) {
            clips.add(
                '${node.runtimeType}${node.localToGlobal(Offset.zero) & node.size}');
          }
        }
        seen.add('$target=$rect via $path clips $clips');
      }
    }
    final bubble = key('tutorial-bubble').evaluate().isEmpty
        ? 'keine'
        : '${tester.getRect(key('tutorial-bubble'))}';
    fail('Kein Ziel von ${step.id} ist antippbar: ${step.targets}; '
        'gefunden: $seen; Sprechblase: $bubble; '
        'verloren: ${tutorial.targetLost}; Bereich: ${tutorial.section}');
  }

  Future<void> goTo(WidgetTester tester, String id) async {
    for (var i = 0; i < 60 && tutorial.step?.id != id; i++) {
      expect(tutorial.running, isTrue, reason: 'Tour endete vor $id');
      await act(tester);
      await ticks(tester, 4);
    }
    expect(tutorial.step?.id, id);
  }

  testWidgets('bestehendes Profil: kein Start von selbst, Start über die Hilfe',
      (tester) async {
    await prepare(stored: null);
    await start(tester);
    expect(tutorial.running, isFalse);
    expect(key('tutorial-bubble'), findsNothing);
    expect(await stored(), isEmpty);

    await tester.tap(key('home-register-help'));
    await ticks(tester);
    await tester.ensureVisible(key('help-tutorial'));
    await tester.tap(key('help-tutorial'));
    await ticks(tester, 12);
    expect(tutorial.step?.id, 'hello');
    expect(key('help-tutorial'), findsNothing, reason: 'Hilfe ist geschlossen');
    // Wiederholen öffnet nur dieselbe Demo an der Anruf-Station.
    expect(tutorial.takesCall, isFalse);
    await goTo(tester, 'learn');
    await tapReal(tester, 'tutorial-skip');
    await tapReal(tester, 'tutorial-skip-yes');
    expect(tutorial.running, isFalse);
    expect(await stored(), contains('"skipped"'));
    await close(tester);
  });

  testWidgets('falsche Berührung und Doppeltipp überspringen nichts',
      (tester) async {
    await prepare();
    await start(tester);
    // Doppeltipp auf den goldenen Knopf: genau ein Schritt weiter.
    final next = tester.getCenter(key('tutorial-next'));
    await tester.tapAt(next);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tapAt(next);
    await ticks(tester);
    expect(tutorial.step?.id, 'learn');

    // Ein anderer echter Knopf ist gesperrt; LUMO zeigt erneut den Weg.
    await tester.tapAt(tester.getCenter(key('home-games')));
    await ticks(tester);
    expect(tutorial.step?.id, 'learn');
    expect(tutorial.section, LumoSection.home);
    expect(key('tutorial-wrong'), findsOneWidget);

    // Doppeltipp auf das Ziel: Lernen öffnet, das Fach wählt das Kind selbst.
    final learn = tester.getCenter(key('home-learn'));
    await tester.tapAt(learn);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tapAt(learn);
    await ticks(tester, 16);
    expect(tutorial.step?.id, 'subject');
    expect(tutorial.section, LumoSection.learn);
    await tapReal(tester, 'tutorial-skip');
    await tapReal(tester, 'tutorial-skip-yes');
    await close(tester);
  });

  testWidgets('Überspringen: Nein bleibt im Schritt, Ja schließt sauber',
      (tester) async {
    await prepare();
    await start(tester);
    await goTo(tester, 'board');
    await tapReal(tester, 'tutorial-skip');
    expect(key('tutorial-skip-question'), findsOneWidget);
    expect(find.text('Tutorial überspringen?'), findsOneWidget);
    expect(find.text('Ja, zur Startseite'), findsOneWidget);
    expect(find.text('Nein, weiterlernen'), findsOneWidget);
    await ticks(tester, 30);
    expect(tutorial.step?.id, 'board', reason: 'während der Frage steht alles');
    await tapReal(tester, 'tutorial-skip-no');
    expect(key('tutorial-skip-question'), findsNothing);
    expect(tutorial.step?.id, 'board');
    expect(key('tutorial-practice'), findsOneWidget);

    await tapReal(tester, 'tutorial-skip');
    await tapReal(tester, 'tutorial-skip-yes');
    await ticks(tester, 12);
    expect(tutorial.running, isFalse);
    expect(key('tutorial-bubble'), findsNothing);
    expect(key('tutorial-barrier'), findsNothing);
    expect(key('tutorial-practice'), findsNothing);
    expect(tutorial.section, LumoSection.home);
    expect(await stored(), contains('"skipped"'));
    // Danach ist die App normal bedienbar und fragt nicht erneut.
    await tester.tap(key('home-learn'));
    await ticks(tester);
    expect(tutorial.section, LumoSection.learn);
    expect(tutorial.running, isFalse);
    await close(tester);

    tutorial.debugReset();
    await start(tester);
    expect(tutorial.running, isFalse, reason: 'kein Neustart bei App-Start');
    await close(tester);
  });

  testWidgets('Überspringen im Demo-Anruf beendet die Demo', (tester) async {
    await prepare(stored: '{"status":"running","anchor":"call"}');
    await start(tester);
    expect(tutorial.step?.id, 'call', reason: 'Wiedereinstieg vor dem Anruf');
    expect(key('tutorial-call-demo'), findsNothing);
    await goTo(tester, 'call-demo');
    expect(key('tutorial-call-demo'), findsOneWidget);
    await tapReal(tester, 'tutorial-skip');
    await tapReal(tester, 'tutorial-skip-yes');
    await ticks(tester, 12);
    expect(key('tutorial-call-demo'), findsNothing);
    expect(tutorial.running, isFalse);
    expect(tutorial.takesCall, isFalse);
    await close(tester);
  });

  testWidgets(
      'Demo-Anruf: mehrdeutige Eingabe fragt nach, falsches Vorzeichen ist falsch',
      (tester) async {
    await prepare(stored: '{"status":"running","anchor":"call"}');
    await start(tester);
    await goTo(tester, 'call-demo');
    expect(key('tutorial-call-demo'), findsOneWidget);
    await ticks(tester, 40);
    expect(find.textContaining('Beispiel 1 von 2'), findsOneWidget);

    Future<void> type(String text) async {
      await tester.ensureVisible(key('tutorial-call-input'));
      await tester.enterText(key('tutorial-call-input'), text);
      await tapReal(tester, 'tutorial-call-send');
    }

    // Zwei Zahlen, Kommazahl und Bruch werden nicht still gekürzt.
    for (final unclear in ['3 oder 4', '3,5', '3/4']) {
      await type(unclear);
      expect(find.textContaining('Tippe genau eine Zahl'), findsOneWidget,
          reason: unclear);
      expect(find.textContaining('Fast! Schau nochmal.'), findsNothing,
          reason: unclear);
      expect(find.textContaining('Beispiel 1 von 2'), findsOneWidget);
      expect(key('tutorial-call-waiting'), findsOneWidget);
    }
    // Minus drei ist nicht drei: falsche Antwort, das Beispiel bleibt stehen.
    for (final wrong in ['−3', '-3']) {
      await type(wrong);
      expect(find.textContaining('Fast! Schau nochmal.'), findsOneWidget,
          reason: wrong);
      expect(find.textContaining('Tippe genau eine Zahl'), findsNothing,
          reason: wrong);
      expect(find.textContaining('10 plus 2 ist 12'), findsNothing);
    }
    // Die richtige Einzelantwort führt weiter bis zum Ende des Beispiels.
    await type('3');
    expect(find.textContaining('Fast! Schau nochmal.'), findsNothing);
    await tapReal(tester, 'tutorial-call-choice-2');
    expect(find.textContaining('10 plus 2 ist 12'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Zurück-Taste: Probe-Aufgabe und Demo-Anruf führen sicher weiter',
      (tester) async {
    await prepare();
    await start(tester);
    await goTo(tester, 'hint');
    // Systemtaste „Zurück“ in der Probe-Aufgabe.
    await tester.binding.handlePopRoute();
    await ticks(tester, 30);
    expect(key('tutorial-practice'), findsNothing);
    expect(tutorial.step?.id, 'unit', reason: 'LUMO zeigt wieder das Thema');
    await goTo(tester, 'call-demo');
    // „Zurück“ mitten im Anruf: LUMO legt auf, die Runde geht weiter.
    await tester.binding.handlePopRoute();
    await ticks(tester, 30);
    expect(key('tutorial-call-demo'), findsNothing);
    expect(tutorial.step?.id, 'games');
    await tapReal(tester, 'tutorial-skip');
    await tapReal(tester, 'tutorial-skip-yes');
    await close(tester);
  });

  testWidgets('App schließen und öffnen: weiter am letzten sicheren Schritt',
      (tester) async {
    await prepare();
    await start(tester);
    await goTo(tester, 'tutor-try');
    expect(await stored(), contains('"anchor":"learn"'));
    await close(tester);
    tutorial.debugReset();
    await start(tester);
    expect(tutorial.step?.id, 'learn');
    expect(key('tutorial-practice'), findsNothing);
    await goTo(tester, 'call-demo');
    expect(await stored(), contains('"anchor":"call"'));
    await close(tester);
    tutorial.debugReset();
    await start(tester);
    expect(tutorial.step?.id, 'call', reason: 'nie mitten im Anruf');
    expect(key('tutorial-call-demo'), findsNothing);
    await tapReal(tester, 'tutorial-skip');
    await tapReal(tester, 'tutorial-skip-yes');
    await close(tester);
  });

  testWidgets('Demo-Anruf: kein Mikrofon, keine Spracherkennung, kein Konto',
      (tester) async {
    final calls = <String>[];
    for (final name in const [
      'plugin.csdcorp.com/speech_to_text',
      'lumo_lernen/offline_speech',
    ]) {
      final channel = MethodChannel(name);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
          (call) async {
        calls.add('$name.${call.method}');
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
    }
    await prepare(stored: '{"status":"running","anchor":"call"}');
    await start(tester);
    await goTo(tester, 'call-demo');
    expect(find.textContaining('kein echter Anruf'), findsOneWidget);
    expect(find.textContaining('Das Mikrofon bleibt aus'), findsOneWidget);
    await goTo(tester, 'games');
    expect(calls, isEmpty, reason: 'die Demo hört nie zu');
    // Die Tour kennt weder Abrechnung noch Spracherkennung noch den
    // echten Anruf: Sie kann kein Minutenkonto belasten.
    for (final file
        in Directory('lib/features/tutorial').listSync().whereType<File>()) {
      final source = file.readAsStringSync();
      for (final banned in const [
        'billing',
        'speech_to_text',
        'lumo_speech_listener',
        'lumo_call_screen',
        'package:http',
        'HttpClient',
        'Socket',
      ]) {
        expect(source, isNot(contains(banned)),
            reason: '${file.path} darf $banned nicht verwenden');
      }
    }
    await tapReal(tester, 'tutorial-skip');
    await tapReal(tester, 'tutorial-skip-yes');
    await close(tester);
  });

  testWidgets('Ton an: Vorlesen wiederholen zählt keinen Schritt weiter',
      (tester) async {
    await prepare(voice: true);
    await start(tester);
    expect(tutorial.step?.id, 'hello');
    expect(key('tutorial-repeat'), findsOneWidget);
    await tapReal(tester, 'tutorial-repeat');
    await tapReal(tester, 'tutorial-repeat');
    expect(tutorial.step?.id, 'hello');
    await tapReal(tester, 'tutorial-skip');
    await tapReal(tester, 'tutorial-skip-yes');
    await close(tester);

    // Stumm: derselbe Schritt ohne Lautsprecher, der Text bleibt.
    await prepare();
    await start(tester);
    expect(key('tutorial-repeat'), findsNothing);
    expect(key('tutorial-text'), findsOneWidget);
    await tapReal(tester, 'tutorial-skip');
    await tapReal(tester, 'tutorial-skip-yes');
    await close(tester);
  });

  for (final (name, size) in const [
    ('kleines Handy', Size(320, 568)),
    ('Handy quer', Size(780, 360)),
    ('Tablet', Size(1280, 800)),
  ]) {
    testWidgets('$name: jedes Ziel ist sichtbar und antippbar', (tester) async {
      await prepare(calm: name != 'Tablet');
      await start(tester, size: size, grade: name == 'Tablet' ? 3 : 2);
      await goTo(tester, 'done');
      await tapReal(tester, 'tutorial-next');
      expect(tutorial.running, isFalse);
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }
}
