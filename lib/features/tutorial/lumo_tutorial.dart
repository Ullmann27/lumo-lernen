import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_state.dart';
import '../../core/lumo_voice.dart';
import '../intro/lumo_start_intro.dart';

/// Stand der geführten ersten Runde für ein Profil.
enum LumoTutorialStatus { none, pending, running, completed, skipped }

/// Was die Tour in einem Augenblick von der laufenden App sieht.
abstract class LumoTutorialView {
  /// Bereich der App-Hülle (Start, Lernen, Spielen …).
  LumoSection? get section;

  /// Name der obersten Seite; leer auf der Startebene der App.
  String get route;

  /// Ob ein Bedienelement mit diesem Schlüssel gerade aufgebaut ist.
  /// Ein Stern am Ende steht für einen beliebigen Rest.
  bool has(String pattern);

  /// Ob ein sichtbarer Text diesen Teil enthält.
  bool text(String part);

  /// Ob eine Seite der Tour dieses Ereignis im laufenden Schritt gemeldet hat.
  bool signaled(String name);
}

typedef LumoTutorialTest = bool Function(LumoTutorialView view);

/// Ein Schritt der Tour. LUMO zeigt auf ein echtes Bedienelement und wartet,
/// bis [done] in der echten App eingetreten ist.
class LumoTutorialStep {
  const LumoTutorialStep({
    required this.id,
    required this.anchor,
    required this.station,
    required this.text,
    required this.here,
    this.say,
    this.targets = const [],
    this.done,
    this.button,
    this.lead,
    this.passive = false,
    this.points = const [],
    this.look,
  });

  final String id;

  /// Sicherer Wiedereinstieg nach einem Abbruch: ein Schritt, der von der
  /// Startseite aus erreichbar ist.
  final String anchor;

  /// Station 1–4 für die Fortschrittspunkte.
  final int station;
  final String text;

  /// Satz, für den es eine Aufnahme mit LUMOs Originalstimme gibt.
  final String? say;

  /// Schlüssel der echten Bedienelemente; das erste sichtbare wird markiert.
  final List<String> targets;

  /// Der Schritt passt zur aktuellen Stelle in der App.
  final LumoTutorialTest here;

  /// Das Kind ist am Ziel angekommen. Ohne [done] ist es ein Erklärschritt
  /// mit [button].
  final LumoTutorialTest? done;
  final String? button;

  /// Wohin LUMO führen darf, wenn das Ziel nicht zu sehen ist.
  final LumoSection? lead;

  /// Die Seite der Tour führt selbst; es bleibt nur „Überspringen“ sichtbar.
  final bool passive;

  /// Kurze Vergleichszeilen (Symbol, Text) unter dem Satz.
  final List<(IconData, String)> points;

  /// Worauf LUMO in einem Erklärschritt zeigt: wird eingerahmt, bleibt aber
  /// gesperrt, bis das Kind „Weiter“ tippt.
  final String? look;

  bool get explains => done == null;
}

/// Merkt sich die oberste Seite, damit die Tour nie durch eine fremde Seite
/// hindurch zeigt.
class LumoTutorialRouteObserver extends NavigatorObserver {
  final List<Route<dynamic>> _stack = [];

  Route<dynamic>? get topRoute => _stack.isEmpty ? null : _stack.last;

  String get top {
    if (_stack.isEmpty || _stack.last.isFirst) return '';
    return _stack.last.settings.name ?? '?';
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _stack.add(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _stack.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _stack.remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final at = oldRoute == null ? -1 : _stack.indexOf(oldRoute);
    if (at < 0) {
      if (newRoute != null) _stack.add(newRoute);
    } else if (newRoute != null) {
      _stack[at] = newRoute;
    } else {
      _stack.removeAt(at);
    }
  }
}

/// Die geführte erste Runde: LUMO zeigt, das Kind tippt in der echten App.
///
/// Die Tour schreibt nur ihren eigenen Stand (je Profil). Sterne, XP, Noten,
/// Lernfortschritt, Einstellungen und das Minutenkonto fasst sie nicht an.
class LumoTutorial extends ChangeNotifier {
  LumoTutorial._();

  static final LumoTutorial instance = LumoTutorial._();

  static const storePrefix = 'lumo_tutorial_v1.';
  static const practiceRoute = 'lumo-tutorial/uebung';
  static const tutoringRoute = 'lumo-tutorial/nachhilfe';
  static const callRoute = 'lumo-tutorial/anruf';

  /// Ein Takt der Beobachtung. Wartezeiten zählen in Takten, damit sie in
  /// Prüfungen ohne echte Uhr gleich ablaufen.
  static const tick = Duration(milliseconds: 120);
  static const _settleTicks = 3;
  static const _lostTicks = 22;

  /// So lange darf ein Seitenwechsel dauern, bevor die Tour annimmt, dass das
  /// Kind woanders gelandet ist.
  static const _awayTicks = 12;

  /// In Widget-Prüfungen startet die Tour nur, wenn die Prüfung es verlangt.
  @visibleForTesting
  static bool enabledInTests = false;

  final LumoTutorialRouteObserver routes = LumoTutorialRouteObserver();

  LumoAppState? _appState;
  Future<void> Function(LumoSection section)? _navigate;
  String _profileId = '';
  LumoTutorialStatus _status = LumoTutorialStatus.none;
  int _index = -1;
  int _age = 0;
  int _doneFor = 0;
  int _awayFor = 0;
  int _missingFor = 0;
  int _nudge = 0;
  bool _asking = false;
  bool _starting = false;
  final Set<String> _signals = <String>{};

  LumoTutorialStatus get status => _status;
  bool get running => _index >= 0;
  LumoTutorialStep? get step => running ? steps[_index] : null;
  LumoAppState? get appState => _appState;
  LumoSection? get section => _appState?.state.section;

  /// Die Rückfrage „Tutorial überspringen?“ ist offen.
  bool get asking => _asking;

  /// Zählt falsche Berührungen; die Sprechblase zeigt dann erneut den Weg.
  int get nudge => _nudge;

  /// Das Ziel war länger nicht zu sehen: Das Kind darf die Seite frei
  /// verschieben, und LUMO bietet an, hinzuführen.
  bool get targetLost => _missingFor >= _lostTicks;

  /// Der Schritt ist eben erreicht; bis zur nächsten Markierung ist alles
  /// gesperrt, damit ein Doppeltipp nichts überspringt.
  bool get settling => _doneFor > 0;

  /// Der Schritt passt gerade nicht zur App (fremde Seite obenauf).
  bool get away => _awayFor > 0;

  bool get quiet {
    final settings = _appState?.state.settings;
    return settings == null || settings.reduceAnimations || settings.calmMode;
  }

  bool get _mayStart =>
      kIsWeb ||
      enabledInTests ||
      !Platform.environment.containsKey('FLUTTER_TEST');

  static String _key(String profileId) => '$storePrefix$profileId';

  /// Setzt die eine Tour der App zwischen zwei Prüfungen zurück.
  @visibleForTesting
  void debugReset() {
    _appState = null;
    _navigate = null;
    _profileId = '';
    _status = LumoTutorialStatus.none;
    _index = -1;
    _asking = false;
    _starting = false;
    _nudge = 0;
    _signals.clear();
    notifyListeners();
  }

  // ---------------------------------------------------------------- Anbindung

  void attach({
    required String profileId,
    required LumoAppState appState,
    required Future<void> Function(LumoSection section) navigate,
  }) {
    _profileId = profileId;
    _appState = appState;
    _navigate = navigate;
  }

  void detach(LumoAppState appState) {
    if (!identical(_appState, appState)) return;
    _stopVoice();
    _appState = null;
    _navigate = null;
    _index = -1;
    _asking = false;
    _signals.clear();
  }

  /// Ein neu angelegtes Profil bekommt die Tour beim ersten Erreichen der
  /// Startseite. Bestehende Profile haben keinen Eintrag und werden nicht
  /// ungefragt geführt.
  static Future<void> markPending(String profileId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_key(profileId)) != null) return;
      await prefs.setString(
          _key(profileId), jsonEncode({'status': 'pending', 'anchor': ''}));
    } catch (_) {
      // Ohne Speicher gibt es keine automatische Tour; die Hilfe bleibt.
    }
  }

  static Future<(LumoTutorialStatus, String)> read(String profileId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(profileId));
      if (raw == null) return (LumoTutorialStatus.none, '');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final status = LumoTutorialStatus.values.firstWhere(
          (s) => s.name == data['status'],
          orElse: () => LumoTutorialStatus.none);
      return (status, (data['anchor'] as String?) ?? '');
    } catch (_) {
      return (LumoTutorialStatus.none, '');
    }
  }

  Future<void> _write(LumoTutorialStatus status, [String anchor = '']) async {
    _status = status;
    final id = _profileId;
    if (id.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _key(id), jsonEncode({'status': status.name, 'anchor': anchor}));
    } catch (_) {
      // Die Tour läuft auch ohne gespeicherten Stand weiter.
    }
  }

  // ------------------------------------------------------------------- Ablauf

  /// Startet die Tour für ein neues Profil oder setzt sie nach einem Abbruch
  /// am letzten sicheren Schritt fort. Nur von der Startseite aus.
  Future<bool> maybeAutoStart() async {
    if (!_mayStart || running || _starting || _appState == null) return false;
    if (_appState!.state.section != LumoSection.home || routes.top.isNotEmpty) {
      return false;
    }
    _starting = true;
    try {
      final (status, anchor) = await read(_profileId);
      _status = status;
      if (status != LumoTutorialStatus.pending &&
          status != LumoTutorialStatus.running) {
        return false;
      }
      if (_appState == null ||
          _appState!.state.section != LumoSection.home ||
          routes.top.isNotEmpty) {
        return false;
      }
      // Erst wenn Lumos Einstiegsfilm vorbei ist, beginnt die Runde.
      await _introOver();
      if (_appState == null ||
          running ||
          _appState!.state.section != LumoSection.home ||
          routes.top.isNotEmpty) {
        return false;
      }
      final at = steps.indexWhere((s) => s.id == anchor);
      _enter(at < 0 ? 0 : at);
      return true;
    } finally {
      _starting = false;
    }
  }

  static Future<void> _introOver() {
    final playing = LumoStartIntroGate.playing;
    if (!playing.value) return Future<void>.value();
    final done = Completer<void>();
    void listen() {
      if (playing.value) return;
      playing.removeListener(listen);
      done.complete();
    }

    playing.addListener(listen);
    return done.future;
  }

  /// „Hilfe → Tutorial erneut starten“. Schaltet nichts frei: dieselben
  /// Schritte, dieselbe Probe-Aufgabe, derselbe Demo-Anruf ohne Minuten.
  Future<void> restart() async {
    if (_appState == null || _navigate == null) return;
    _stopVoice();
    routes.navigator?.popUntil((route) => route.isFirst);
    _index = -1;
    notifyListeners();
    await _navigate!(LumoSection.home);
    if (_appState == null) return;
    _enter(0);
  }

  void _enter(int index) {
    _index = index;
    _age = 0;
    _doneFor = 0;
    _awayFor = 0;
    _missingFor = 0;
    _asking = false;
    _signals.clear();
    final current = steps[index];
    unawaited(_write(LumoTutorialStatus.running, current.anchor));
    _say(current.say);
    notifyListeners();
  }

  /// Wird von der Tour-Fläche in jedem Takt mit dem Blick auf die App
  /// aufgerufen. Nur hier geht es weiter – nie von allein nach Zeit.
  void observe(LumoTutorialView view, {required bool targetVisible}) {
    final current = step;
    if (current == null || _asking) return;
    _age++;
    final done = current.done;
    if (done != null && done(view)) {
      // Erst wenn das Ziel kurz stabil erreicht ist, kommt der nächste
      // Schritt. So überspringt schnelles Tippen nichts.
      if (++_doneFor >= _settleTicks) _next();
      if (_doneFor == 1) notifyListeners();
      return;
    }
    if (_doneFor != 0) {
      _doneFor = 0;
      notifyListeners();
    }
    if (!current.here(view)) {
      if (++_awayFor >= _awayTicks) _recover(view);
      if (_awayFor == 1) notifyListeners();
      return;
    }
    if (_awayFor != 0) {
      _awayFor = 0;
      notifyListeners();
    }
    if (current.targets.isEmpty || targetVisible) {
      if (_missingFor != 0) {
        final wasLost = targetLost;
        _missingFor = 0;
        if (wasLost) notifyListeners();
      }
    } else if (++_missingFor == _lostTicks) {
      notifyListeners();
    }
  }

  void _next() {
    if (_index + 1 >= steps.length) {
      unawaited(_finish(LumoTutorialStatus.completed));
    } else {
      _enter(_index + 1);
    }
  }

  /// Das Kind ist woanders gelandet (z. B. mit „Zurück“): zum nächsten
  /// früheren Schritt, der zur Stelle passt. Vorwärts springt die Tour nie.
  void _recover(LumoTutorialView view) {
    for (var i = _index - 1; i >= 0; i--) {
      if (steps[i].here(view)) {
        _enter(i);
        return;
      }
    }
  }

  /// Goldener Knopf eines Erklärschritts.
  void pressButton() {
    final current = step;
    if (current == null || !current.explains || _asking) return;
    if (_age < _settleTicks) return; // Doppeltipp vom vorigen Schritt.
    _next();
  }

  /// „LUMO bringt dich hin“, wenn das Ziel nicht zu sehen ist.
  void leadThere() {
    final target = step?.lead;
    if (target == null || !targetLost || _asking) return;
    _missingFor = 0;
    notifyListeners();
    unawaited(_navigate?.call(target));
  }

  /// Zurück zur Startseite der App; Seiten der Tour schließen sich.
  Future<void> goHome() async {
    routes.navigator?.popUntil((route) => route.isFirst);
    await _navigate?.call(LumoSection.home);
  }

  /// Eine Seite der Tour meldet ein Ereignis des laufenden Schritts.
  void signal(String name) {
    if (running) _signals.add(name);
  }

  bool hasSignal(String name) => _signals.contains(name);

  /// Berührung neben dem markierten Ziel: Der Schritt bleibt stehen.
  void wrongTap() {
    if (!running || _asking) return;
    _nudge++;
    if (_nudge % 3 == 1) _say('Schau noch einmal genau hin.');
    notifyListeners();
  }

  // -------------------------------------------------------------- Überspringen

  void askSkip() {
    if (!running || _asking) return;
    _asking = true;
    notifyListeners();
  }

  /// „Nein, weiterlernen“: Der aktuelle Schritt bleibt, wie er ist.
  void keepLearning() {
    if (!_asking) return;
    _asking = false;
    _age = 0;
    notifyListeners();
  }

  /// „Ja, zur Startseite“: Markierung, Ton und Demo sauber schließen.
  Future<void> skip() => _finish(LumoTutorialStatus.skipped);

  Future<void> _finish(LumoTutorialStatus status) async {
    if (!running) return;
    _index = -1;
    _asking = false;
    _signals.clear();
    if (status == LumoTutorialStatus.skipped) _stopVoice();
    notifyListeners();
    routes.navigator?.popUntil((route) => route.isFirst);
    await _write(status);
    final appState = _appState;
    if (appState != null && appState.state.section != LumoSection.home) {
      await _navigate?.call(LumoSection.home);
    }
  }

  // --------------------------------------------------------------------- Stimme

  int _spoken = -1;

  void _say(String? line) {
    final settings = _appState?.state.settings;
    if (line == null ||
        settings == null ||
        !settings.voiceEnabled ||
        !settings.soundEnabled) {
      return;
    }
    // Nur vorhandene Aufnahmen der Originalstimme; sonst bleibt es beim Text.
    final playback = LumoVoice.instance.speakBundledWebsiteRecording(line);
    _spoken = LumoVoice.instance.requestRevision;
    unawaited(playback.catchError((Object _) => false));
  }

  void _stopVoice() {
    if (_spoken == LumoVoice.instance.requestRevision) {
      unawaited(LumoVoice.instance.stop());
    }
    _spoken = -1;
  }

  /// Satz des laufenden Schritts noch einmal anhören.
  void repeat() => _say(step?.say);

  // ------------------------------------------------------------------ Schritte

  /// Übernimmt das Antippen eines Themas: statt der gewerteten Übung öffnet
  /// sich die Probe-Aufgabe der Tour.
  bool get takesUnitStart => step?.id == 'unit';

  /// Übernimmt „LUMO anrufen“ nur an der Anruf-Station: statt des echten
  /// Anrufs öffnet sich der gekennzeichnete Demo-Anruf.
  bool get takesCall => step?.id == 'call';

  static bool _home(LumoTutorialView v) =>
      v.route.isEmpty && v.section == LumoSection.home;
  static bool _learn(LumoTutorialView v) =>
      v.route.isEmpty && v.section == LumoSection.learn;
  static bool _practice(LumoTutorialView v) => v.route == practiceRoute;
  static bool _tutoring(LumoTutorialView v) => v.route == tutoringRoute;

  static final List<LumoTutorialStep> steps = List.unmodifiable([
    // Station 1: Startseite und Lernen.
    const LumoTutorialStep(
      id: 'hello',
      anchor: 'hello',
      station: 1,
      text: 'Hallo! Ich bin Lumo. Ich zeige dir die App. '
          'Du tippst – ich warte auf dich.',
      say: 'Hallo! Schön, dass du da bist. Ich bin Lumo. '
          'Komm, wir entdecken zusammen etwas Neues!',
      here: _home,
      button: 'Los geht’s',
    ),
    LumoTutorialStep(
      id: 'learn',
      anchor: 'learn',
      station: 1,
      text: 'Tippe auf „Lernen“.',
      targets: const ['home-learn', 'lumo-nav-lernen', 'lumo-nav-learn'],
      here: _home,
      done: _learn,
      lead: LumoSection.learn,
    ),
    LumoTutorialStep(
      id: 'subject',
      anchor: 'learn',
      station: 1,
      text: 'Das sind deine Fächer. Tippe auf „Mathematik“.',
      targets: const [
        'learning-subject-Mathematik',
        'learning-back-to-subjects'
      ],
      here: _learn,
      done: (v) => _learn(v) && v.has('learning-unit-Mathematik-*'),
    ),
    LumoTutorialStep(
      id: 'unit',
      anchor: 'learn',
      station: 1,
      text: 'Hier sind die Übungen. Tippe auf die, die leuchtet.',
      targets: const ['learning-unit-Mathematik-*'],
      here: (v) => _learn(v) && v.has('learning-unit-Mathematik-*'),
      done: _practice,
    ),
    // Station 2: Hinweis, Tafel und Nachhilfe an derselben Probe-Aufgabe.
    LumoTutorialStep(
      id: 'help',
      anchor: 'learn',
      station: 2,
      text: 'Das ist eine Probe-Aufgabe. Sie zählt nicht. '
          'Tippe auf „Hilf mir“.',
      targets: const ['tutorial-help-me'],
      here: _practice,
      done: (v) => _practice(v) && v.has('tutorial-hint'),
    ),
    const LumoTutorialStep(
      id: 'hint',
      anchor: 'learn',
      station: 2,
      text: 'Das ist der kleine Hinweis. Er hilft dir beim ersten Schritt.',
      say: 'Hier ist ein kleiner Tipp:',
      here: _practice,
      button: 'Weiter',
      look: 'tutorial-hint',
    ),
    LumoTutorialStep(
      id: 'board',
      anchor: 'learn',
      station: 2,
      text: 'Das ist die Tafel. Tippe auf „Zeig den Weg“.',
      targets: const ['tutorial-board-step'],
      here: _practice,
      done: (v) => _practice(v) && v.signaled('board-step'),
    ),
    const LumoTutorialStep(
      id: 'board-seen',
      anchor: 'learn',
      station: 2,
      text: 'Die Tafel zeigt den Weg: erst bis 10, dann 3 dazu.',
      here: _practice,
      button: 'Weiter',
      look: 'tutorial-board',
    ),
    LumoTutorialStep(
      id: 'tutor',
      anchor: 'learn',
      station: 2,
      text: 'Jetzt üben wir zusammen. '
          'Tippe auf „Schritt für Schritt mit Lumo“.',
      say: 'Komm, wir machen das zusammen!',
      targets: const ['nachhilfe-open'],
      here: _practice,
      done: _tutoring,
    ),
    LumoTutorialStep(
      id: 'tutor-next',
      anchor: 'learn',
      station: 2,
      text: 'Ich fange an. Tippe auf „Weiter“.',
      targets: const ['nachhilfe-weiter'],
      here: _tutoring,
      done: (v) => _tutoring(v) && v.text('Du bist dran'),
    ),
    LumoTutorialStep(
      id: 'tutor-try',
      anchor: 'learn',
      station: 2,
      text: 'Du bist dran! Tippe auf die letzte Perle. '
          'Dann ist die Reihe voll.',
      targets: const ['nachhilfe-reihe-1'],
      here: (v) => _tutoring(v) && v.has('nachhilfe-reihe-1'),
      done: (v) => _tutoring(v) && v.text('10 + 0 Perlen'),
    ),
    LumoTutorialStep(
      id: 'tutor-back',
      anchor: 'learn',
      station: 2,
      text: 'Stark! Das hast du selbst gemacht. '
          'Tippe auf den Pfeil. Dann bist du wieder bei der Aufgabe.',
      say: 'Super!',
      targets: const ['nachhilfe-zurueck'],
      here: _tutoring,
      done: _practice,
    ),
    const LumoTutorialStep(
      id: 'compare',
      anchor: 'learn',
      station: 2,
      text: 'Drei Hilfen – du wählst:',
      points: [
        (Icons.lightbulb_rounded, 'Hinweis: hilft beim ersten Schritt.'),
        (Icons.co_present_rounded, 'Tafel: zeigt den Weg.'),
        (Icons.school_rounded, 'Nachhilfe: du übst selbst.'),
      ],
      here: _practice,
      button: 'Weiter',
    ),
    LumoTutorialStep(
      id: 'answer',
      anchor: 'learn',
      station: 2,
      text: 'Jetzt du: Wie viel ist 9 + 4? Tippe die Zahl an.',
      targets: const ['tutorial-answers'],
      here: _practice,
      done: (v) => _practice(v) && v.signaled('solved'),
    ),
    LumoTutorialStep(
      id: 'leave',
      anchor: 'learn',
      station: 2,
      text: 'Richtig! Das war nur zum Üben: keine Sterne, keine Note. '
          'Tippe auf „Zur Startseite“.',
      say: 'Genau richtig!',
      targets: const ['tutorial-practice-home'],
      here: (v) => _practice(v) || _learn(v),
      done: _home,
    ),
    // Station 3: LUMO anrufen – nur als gekennzeichnete Demo.
    LumoTutorialStep(
      id: 'call',
      anchor: 'call',
      station: 3,
      text: 'Hier rufst du mich an. Tippe auf „LUMO anrufen“. '
          'Jetzt ist es nur eine Probe.',
      targets: const ['home-register-call'],
      here: _home,
      done: (v) => v.route == callRoute,
    ),
    LumoTutorialStep(
      id: 'call-demo',
      anchor: 'call',
      station: 3,
      text: 'Demo-Anruf',
      here: (v) => v.route == callRoute,
      done: (v) => v.signaled('call-ended') && v.route != callRoute,
      passive: true,
    ),
    // Station 4: Spielen und Tests – nur zeigen, nichts starten.
    LumoTutorialStep(
      id: 'games',
      anchor: 'games',
      station: 4,
      text: 'Aufgelegt! Jetzt zeige ich dir die Spiele. '
          'Tippe auf „Spielen“.',
      targets: const ['home-games', 'lumo-nav-spielen', 'lumo-nav-games'],
      here: _home,
      done: (v) => v.route.isEmpty && v.section == LumoSection.games,
      lead: LumoSection.games,
    ),
    LumoTutorialStep(
      id: 'games-seen',
      anchor: 'games',
      station: 4,
      text: 'Das sind deine Spiele. Du suchst dir später selbst eins aus.',
      here: (v) => v.route.isEmpty && v.section == LumoSection.games,
      button: 'Weiter',
    ),
    LumoTutorialStep(
      id: 'tests',
      anchor: 'tests',
      station: 4,
      text: 'Jetzt die Tests. Tippe auf „Tests“.',
      targets: const ['lumo-nav-tests', 'home-secondary-tests'],
      here: (v) =>
          v.route.isEmpty &&
          (v.section == LumoSection.games || v.section == LumoSection.home),
      done: (v) => v.route.isEmpty && v.section == LumoSection.tests,
      lead: LumoSection.tests,
    ),
    LumoTutorialStep(
      id: 'tests-seen',
      anchor: 'tests',
      station: 4,
      text: 'Hier sind die Tests. Du startest sie selbst, '
          'wenn du bereit bist.',
      here: (v) => v.route.isEmpty && v.section == LumoSection.tests,
      button: 'Weiter',
    ),
    LumoTutorialStep(
      id: 'home',
      anchor: 'done',
      station: 4,
      text: 'Tippe auf „Start“. Dann bist du wieder auf der Startseite.',
      targets: const ['lumo-nav-start', 'lumo-nav-home'],
      here: (v) => v.route.isEmpty && v.section == LumoSection.tests,
      done: _home,
      lead: LumoSection.home,
    ),
    const LumoTutorialStep(
      id: 'done',
      anchor: 'done',
      station: 4,
      text: 'Geschafft! Jetzt kennst du die App. '
          'Unter „Hilfe“ zeige ich dir alles noch einmal.',
      say: 'Super! Das hast du toll gemacht!',
      here: _home,
      button: 'Fertig',
    ),
  ]);
}
