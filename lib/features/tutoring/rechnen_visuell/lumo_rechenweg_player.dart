// „Rechnen visuell erklärt“ – Animations- und Stimm-Ebene (Lumo B, 01.12.2026).
//
// Eine eigene Komponente, die eine Liste abstrakter Schritte langsam und
// Schritt für Schritt abspielt: Aktion am vorhandenen Nachhilfe-Material
// (Rechenrahmen/Zehnerfeld, Punktefeld bzw. Reihen fürs Einmaleins,
// Zehnerstangen, Zahlenstrahl, Bildkarte), Sprechtext über die vorhandene
// LumoVoice (lokal/Geräte, kein Cloud-Zwang, kein Abo) und Mitmach-Fragen,
// deren Antwort per Callback nach außen geht.
//
// WICHTIG: Die Komponente erfindet KEINE Didaktik und bewertet NICHTS selbst.
// Rechenwege, Sprechtexte und Fragen kommen von außen – heute aus dem
// eingecheckten Nachhilfe-Schrittmodell (`NachhilfeSchritt`), später aus dem
// Schrittmodell von Bot A. Richtig/falsch entscheidet der Aufrufer über
// [LumoRechenwegPlayer.onAntwort].
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/lumo_voice.dart';
import '../../../domain/tutoring/lumo_nachhilfe.dart';
import '../../story/baby_lumo_reactions.dart';
import '../nachhilfe_material.dart';

/// Sprachausgabe: `true`, wenn der Text vollständig gesprochen wurde.
typedef LumoErklaerSprecher = Future<bool> Function(String text);

/// Bricht laufende Sprachausgabe ab (bei dispose und Schrittwechsel).
typedef LumoErklaerSprechStopp = Future<void> Function();

/// Mitmach-Frage eines Schritts. Der erwartete Wert steht bewusst NICHT hier:
/// die Komponente bewertet nicht; das macht der Aufrufer.
class LumoMitmachFrage {
  const LumoMitmachFrage({
    required this.frage,
    this.optionen = const <int>[],
    this.hilfe,
  });

  /// Kindgerechte Frage, wird angezeigt (und ist Teil des Sprechtexts).
  final String frage;

  /// Auswahlmöglichkeiten; leer = Ziffernblock (das Kind tippt eine Zahl).
  final List<int> optionen;

  /// Kleinere Hilfe, die nach „nochmal“ vorgelesen wird.
  final String? hilfe;
}

/// Ein abstrakter Erklär-Schritt: Aktion, Sprechtext, optionale Mitmach-Frage.
///
/// [aktion] nutzt das vorhandene Material-Vokabular [NachhilfeAktion]
/// (perlen, punkte, stangen, huepfen, bild, zeigen, zerlegen, ergebnis),
/// damit keine eigenen Aktionstypen entstehen.
class LumoErklaerSchritt {
  const LumoErklaerSchritt({
    required this.id,
    required this.sprechtext,
    required this.aktion,
    this.mitmachFrage,
    this.vomKind = false,
    this.platzhalter = false,
  });

  /// Übernimmt einen Schritt aus dem eingecheckten Nachhilfe-Schrittmodell
  /// unverändert (Text, Aktion, Frage, Hilfe) – keine eigene Didaktik.
  factory LumoErklaerSchritt.ausNachhilfe(NachhilfeSchritt s) {
    final kind = s.akteur == NachhilfeAkteur.kind;
    LumoMitmachFrage? frage;
    if (kind && s.frage != null) {
      frage = LumoMitmachFrage(frage: s.text, hilfe: s.hilfe);
    } else if (kind && s.aktion.art == 'ergebnis') {
      frage = LumoMitmachFrage(
          frage: s.text, optionen: s.aktion.optionen, hilfe: s.hilfe);
    }
    return LumoErklaerSchritt(
      id: s.id,
      sprechtext: s.text,
      aktion: s.aktion,
      mitmachFrage: frage,
      vomKind: kind,
    );
  }

  final String id;

  /// Satz, den Lumo spricht (und der angezeigt wird).
  final String sprechtext;

  /// Zielzustand am Material. Bei [mitmachFrage] wird er erst gezeigt, wenn
  /// der Aufrufer die Antwort als [LumoMitmachRueckmeldung.richtig] meldet.
  final NachhilfeAktion aktion;
  final LumoMitmachFrage? mitmachFrage;

  /// Das Kind führt den Schritt aus (ohne Frage: Tipp auf „Ich mach's!“).
  final bool vomKind;

  /// Nur für Tests/Vorschau: klar markierter Beispielschritt, KEIN Rechenweg.
  final bool platzhalter;
}

/// Antwort des Kindes auf eine Mitmach-Frage.
class LumoMitmachAntwort {
  const LumoMitmachAntwort({
    required this.schrittId,
    required this.schrittIndex,
    required this.wert,
    required this.versuch,
  });

  final String schrittId;
  final int schrittIndex;
  final int wert;

  /// 1 beim ersten Versuch dieses Schritts.
  final int versuch;
}

/// Entscheidung des Aufrufers über eine Antwort.
enum LumoMitmachRueckmeldung {
  /// Richtig: Material bewegt sich, Baby-LUMO freut sich, weiter.
  richtig,

  /// Noch nicht: Baby-LUMO ermutigt, Hilfe wird vorgelesen, neue Eingabe.
  nochmal,

  /// Ohne Wertung weiter (z. B. Aufrufer zeigt selbst die Lösung).
  weiter,
}

typedef LumoMitmachAuswertung = FutureOr<LumoMitmachRueckmeldung> Function(
    LumoMitmachAntwort antwort);

enum _Phase { spricht, wartetWeiter, wartetAntwort, fertig }

/// Spielt [schritte] langsam ab. Bewertet nichts selbst.
class LumoRechenwegPlayer extends StatefulWidget {
  const LumoRechenwegPlayer({
    super.key,
    required this.schritte,
    required this.onAntwort,
    this.aufgabe,
    this.einleitung,
    this.abschluss,
    this.babyLumo,
    this.reduceMotion = false,
    this.sprecher,
    this.sprechStopp,
    this.onSchritt,
    this.onFertig,
    this.zeigeBabyLumo = true,
  });

  final List<LumoErklaerSchritt> schritte;
  final LumoMitmachAuswertung onAntwort;

  /// Nötig für Zehnerstangen (Zahlenraum 100); sonst optional.
  final NachhilfeAufgabe? aufgabe;
  final String? einleitung;
  final String? abschluss;

  /// Baby-LUMO-Anbindung; ohne Controller legt die Komponente einen an.
  final BabyLumoReactionController? babyLumo;
  final bool zeigeBabyLumo;
  final bool reduceMotion;

  /// Standard: `LumoVoice.instance.speakAndWaitCompleted`.
  final LumoErklaerSprecher? sprecher;

  /// Standard: `LumoVoice.instance.stop`.
  final LumoErklaerSprechStopp? sprechStopp;
  final ValueChanged<int>? onSchritt;
  final VoidCallback? onFertig;

  @override
  State<LumoRechenwegPlayer> createState() => LumoRechenwegPlayerState();
}

class LumoRechenwegPlayerState extends State<LumoRechenwegPlayer> {
  BabyLumoReactionController? _eigenerBaby;
  BabyLumoReactionController get _baby => widget.babyLumo ?? _eigenerBaby!;

  int _index = 0;
  _Phase _phase = _Phase.spricht;
  int _generation = 0;
  int _versuch = 0;
  String _eingabe = '';
  bool _wertet = false;
  String? _hilfeText;

  // Sichtbarer Materialzustand (wird schrittweise angenähert).
  NachhilfeAktion? _perlen;
  NachhilfeAktion? _punkte;
  NachhilfeAktion? _stangen;
  NachhilfeAktion? _bild;
  final List<(int, int)> _spruenge = <(int, int)>[];
  int _position = 0;
  String? _materialArt;

  /// Abstand der Einzelbewegungen (eine Perle, eine Punktreihe).
  static const Duration takt = Duration(milliseconds: 420);

  int get index => _index;
  bool get wartetAufAntwort => _phase == _Phase.wartetAntwort;
  bool get fertig => _phase == _Phase.fertig;

  LumoErklaerSchritt? get _aktuell =>
      _index < widget.schritte.length ? widget.schritte[_index] : null;

  LumoErklaerSprecher get _sprecher =>
      widget.sprecher ?? LumoVoice.instance.speakAndWaitCompleted;
  LumoErklaerSprechStopp get _stopp =>
      widget.sprechStopp ?? LumoVoice.instance.stop;

  @override
  void initState() {
    super.initState();
    if (widget.babyLumo == null) {
      _eigenerBaby = BabyLumoReactionController(BabyLumoReaction.greet);
    }
    _spruenge.clear();
    _startpunktZahlenstrahl();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_starte());
    });
  }

  @override
  void didUpdateWidget(covariant LumoRechenwegPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Aufgabenwechsel: Stimme stoppen und von vorn beginnen.
    if (!identical(oldWidget.schritte, widget.schritte) ||
        oldWidget.aufgabe != widget.aufgabe) {
      neuStarten();
    }
  }

  @override
  void dispose() {
    _generation++;
    unawaited(_stopp());
    _eigenerBaby?.dispose();
    super.dispose();
  }

  /// Von vorn (z. B. neue Aufgabe). Stoppt laufende Stimme.
  void neuStarten() {
    _generation++;
    unawaited(_stopp());
    setState(() {
      _index = 0;
      _phase = _Phase.spricht;
      _perlen = _punkte = _stangen = _bild = null;
      _materialArt = null;
      _spruenge.clear();
      _startpunktZahlenstrahl();
      _eingabe = '';
      _hilfeText = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_starte());
    });
  }

  void _startpunktZahlenstrahl() {
    for (final s in widget.schritte) {
      if (s.aktion.art == 'huepfen') {
        _position = s.aktion.wert('von');
        return;
      }
    }
    _position = 0;
  }

  Future<void> _starte() async {
    final gen = _generation;
    _baby.report(BabyLumoEvent.missionStarted);
    final einleitung = widget.einleitung;
    if (einleitung != null && einleitung.trim().isNotEmpty) {
      await _sprich(einleitung, gen);
      if (gen != _generation || !mounted) return;
    }
    await _betrete(gen);
  }

  Future<bool> _sprich(String text, int gen) async {
    if (gen != _generation || !mounted) return false;
    try {
      return await _sprecher(text);
    } catch (_) {
      return false; // Stumm weiter: Text bleibt sichtbar.
    }
  }

  Future<void> _betrete(int gen) async {
    final s = _aktuell;
    if (s == null) {
      setState(() => _phase = _Phase.fertig);
      _baby.report(BabyLumoEvent.missionCompleted);
      final abschluss = widget.abschluss;
      widget.onFertig?.call();
      if (abschluss != null && abschluss.trim().isNotEmpty) {
        await _sprich(abschluss, gen);
      }
      return;
    }
    widget.onSchritt?.call(_index);
    setState(() {
      _phase = _Phase.spricht;
      _versuch = 0;
      _eingabe = '';
      _hilfeText = null;
    });
    _baby.report(BabyLumoEvent.taskShown);
    // Lumo-Schritt: Material bewegt sich langsam, während Lumo spricht.
    final bewegung = s.vomKind ? Future<void>.value() : _zeige(s.aktion, gen);
    await Future.wait([bewegung, _sprich(s.sprechtext, gen)]);
    if (gen != _generation || !mounted) return;
    if (s.mitmachFrage != null) {
      setState(() => _phase = _Phase.wartetAntwort);
      _baby.report(BabyLumoEvent.childInteracting);
    } else {
      setState(() => _phase = _Phase.wartetWeiter);
    }
  }

  /// Kind tippt „Weiter“ bzw. „Ich mach's!“.
  Future<void> weiter() async {
    final s = _aktuell;
    if (s == null || _phase != _Phase.wartetWeiter) return;
    final gen = ++_generation;
    unawaited(_stopp());
    if (s.vomKind) {
      _baby.report(BabyLumoEvent.childInteracting);
      await _zeige(s.aktion, gen);
      if (gen != _generation || !mounted) return;
    }
    setState(() => _index++);
    await _betrete(gen);
  }

  /// Sprechtext (bzw. Hilfe) erneut vorlesen.
  Future<void> nochmalHoeren() async {
    final s = _aktuell;
    // Kein Generationswechsel: der laufende Schritt geht nach dem Stopp
    // regulär in „Weiter“/„Antwort“ über, nur die Stimme beginnt neu.
    await _stopp();
    final text = s == null
        ? (widget.abschluss ?? '')
        : (_hilfeText ?? s.sprechtext);
    if (text.isNotEmpty) await _sprich(text, _generation);
  }

  Future<void> antworte(int wert) async {
    final s = _aktuell;
    if (s == null || _phase != _Phase.wartetAntwort || _wertet) return;
    final gen = ++_generation;
    unawaited(_stopp());
    _versuch++;
    setState(() => _wertet = true);
    _baby.report(BabyLumoEvent.answerSubmitted);
    LumoMitmachRueckmeldung r;
    try {
      r = await widget.onAntwort(LumoMitmachAntwort(
          schrittId: s.id,
          schrittIndex: _index,
          wert: wert,
          versuch: _versuch));
    } finally {
      if (mounted) setState(() => _wertet = false);
    }
    if (gen != _generation || !mounted) return;
    switch (r) {
      case LumoMitmachRueckmeldung.nochmal:
        _baby.report(BabyLumoEvent.answerIncorrect);
        final hilfe = s.mitmachFrage?.hilfe;
        setState(() {
          _eingabe = '';
          _hilfeText = hilfe;
        });
        if (hilfe != null) await _sprich(hilfe, gen);
        return;
      case LumoMitmachRueckmeldung.richtig:
        _baby.report(BabyLumoEvent.answerCorrect);
        await _zeige(s.aktion, gen);
      case LumoMitmachRueckmeldung.weiter:
        await _zeige(s.aktion, gen);
    }
    if (gen != _generation || !mounted) return;
    setState(() => _index++);
    await _betrete(gen);
  }

  Future<void> _warte(int gen) async {
    if (widget.reduceMotion) return;
    await Future<void>.delayed(takt);
  }

  /// Wendet den Zielzustand an – langsam, eine Perle bzw. Reihe pro Takt.
  Future<void> _zeige(NachhilfeAktion ziel, int gen) async {
    bool aktiv() => gen == _generation && mounted;
    switch (ziel.art) {
      case 'perlen':
        final von = _perlen ?? NachhilfeAktion.perlen(0, 0);
        var r1 = von.wert('reihe1'), r2 = von.wert('reihe2');
        final z1 = ziel.wert('reihe1'), z2 = ziel.wert('reihe2');
        setState(() => _materialArt = 'perlen');
        while (!widget.reduceMotion && (r1 != z1 || r2 != z2)) {
          if (r1 != z1) {
            r1 += r1 < z1 ? 1 : -1;
          } else {
            r2 += r2 < z2 ? 1 : -1;
          }
          setState(() => _perlen = NachhilfeAktion.perlen(r1, r2));
          await _warte(gen);
          if (!aktiv()) return;
        }
        setState(() => _perlen = ziel);
      case 'punkte':
        final von = _punkte;
        final gleichesFeld = von != null &&
            von.wert('zeilen') == ziel.wert('zeilen') &&
            von.wert('spalten') == ziel.wert('spalten') &&
            von.wert('gedreht') == ziel.wert('gedreht');
        var sichtbar = gleichesFeld ? von.wert('sichtbar') : 0;
        final zielSichtbar = ziel.wert('sichtbar');
        setState(() => _materialArt = 'punkte');
        // Reihen fürs Einmaleins: eine Reihe nach der anderen erscheint.
        while (!widget.reduceMotion && sichtbar < zielSichtbar) {
          sichtbar++;
          setState(() => _punkte = NachhilfeAktion.punkte(
                zeilen: ziel.wert('zeilen'),
                spalten: ziel.wert('spalten'),
                sichtbar: sichtbar,
                markiert: math.min(ziel.wert('markiert'), sichtbar),
                geister: ziel.wert('geister'),
                gedreht: ziel.wert('gedreht') == 1,
              ));
          await _warte(gen);
          if (!aktiv()) return;
        }
        setState(() => _punkte = ziel);
      case 'stangen':
        setState(() {
          _materialArt = 'stangen';
          _stangen = ziel;
        });
        await _warte(gen);
      case 'huepfen':
        setState(() {
          _materialArt = 'huepfen';
          _spruenge.add((ziel.wert('von'), ziel.wert('nach')));
          _position = ziel.wert('nach');
        });
        await _warte(gen);
      case 'bild':
        setState(() {
          _materialArt = 'bild';
          _bild = ziel;
        });
        await _warte(gen);
      default:
        // zeigen, zerlegen, ergebnis: Material bleibt stehen, Lumo zeigt.
        await _warte(gen);
    }
  }

  (int, int) _strahlBereich() {
    var lo = 1 << 30, hi = 0;
    for (final s in widget.schritte) {
      if (s.aktion.art != 'huepfen') continue;
      lo = math.min(lo, math.min(s.aktion.wert('von'), s.aktion.wert('nach')));
      hi = math.max(hi, math.max(s.aktion.wert('von'), s.aktion.wert('nach')));
    }
    if (hi == 0) return (0, 20);
    final von = (lo ~/ 10) * 10;
    final bis = math.max(von + 10, ((hi + 9) ~/ 10) * 10);
    return (von, bis);
  }

  Widget _material() {
    final reduce = widget.reduceMotion;
    switch (_materialArt) {
      case 'perlen':
        return LumoZehnerfeld(
            reihe1: _perlen?.wert('reihe1') ?? 0,
            reihe2: _perlen?.wert('reihe2') ?? 0,
            reduceMotion: reduce);
      case 'punkte':
        return NachhilfePunktefeld(zustand: _punkte!, reduceMotion: reduce);
      case 'stangen':
        final aufgabe = widget.aufgabe;
        if (aufgabe == null) return const SizedBox.shrink();
        return NachhilfeStangenFeld(
            aufgabe: aufgabe, zustand: _stangen!, reduceMotion: reduce);
      case 'huepfen':
        final (von, bis) = _strahlBereich();
        return NachhilfeZahlenstrahl(
            von: von,
            bis: bis,
            position: _position,
            spruenge: List.unmodifiable(_spruenge),
            reduceMotion: reduce);
      case 'bild':
        return NachhilfeBildkarte(bild: _bild!, reduceMotion: reduce);
    }
    return const SizedBox(height: 24);
  }

  @override
  Widget build(BuildContext context) {
    final s = _aktuell;
    final text = s == null
        ? (widget.abschluss ?? 'Geschafft!')
        : (_hilfeText ?? s.sprechtext);
    final schmal = MediaQuery.sizeOf(context).width < 520;
    return Semantics(
      container: true,
      label: 'Rechnen Schritt für Schritt',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s?.platzhalter ?? false)
            const Text('BEISPIEL – Platzhalter, kein Rechenweg',
                key: ValueKey('rechenweg-platzhalter'),
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Color(0xFFFFC94A), fontWeight: FontWeight.w800)),
          Text(
            s == null
                ? 'Fertig'
                : 'Schritt ${_index + 1} von ${widget.schritte.length}',
            key: const ValueKey('rechenweg-fortschritt'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Color(0xFFB4D7E9),
                fontSize: 16,
                fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (widget.zeigeBabyLumo)
                ValueListenableBuilder<BabyLumoReaction>(
                  valueListenable: _baby,
                  builder: (context, reaktion, _) => BabyLumoReactionAvatar(
                    key: const ValueKey('rechenweg-baby-lumo'),
                    reaction: reaktion,
                    size: schmal ? 72 : 96,
                    reducedMotion: widget.reduceMotion,
                  ),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F9FF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: _phase == _Phase.wartetAntwort
                            ? const Color(0xFFFFC94A)
                            : const Color(0xFF73D4ED),
                        width: 3),
                  ),
                  child: Text(text,
                      key: const ValueKey('rechenweg-text'),
                      style: const TextStyle(
                          color: Color(0xFF12366A),
                          fontSize: 19,
                          height: 1.3,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RepaintBoundary(child: _material()),
          const SizedBox(height: 12),
          _bedienung(s, schmal),
        ],
      ),
    );
  }

  Widget _bedienung(LumoErklaerSchritt? s, bool schmal) {
    final hoeren = OutlinedButton.icon(
      key: const ValueKey('rechenweg-nochmal-hoeren'),
      onPressed: () => unawaited(nochmalHoeren()),
      icon: const Icon(Icons.volume_up_rounded),
      label: const Text('Nochmal hören'),
    );
    if (s == null) return Center(child: hoeren);
    final frage = s.mitmachFrage;
    if (_phase == _Phase.wartetAntwort && frage != null) {
      if (frage.optionen.isNotEmpty) {
        return Column(children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final o in frage.optionen)
                FilledButton(
                  key: ValueKey('rechenweg-option-$o'),
                  onPressed: _wertet ? null : () => unawaited(antworte(o)),
                  child: Text('$o', style: const TextStyle(fontSize: 22)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          hoeren,
        ]);
      }
      return Column(children: [
        Text(_eingabe.isEmpty ? '?' : _eingabe,
            key: const ValueKey('rechenweg-eingabe'),
            style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800)),
        NachhilfeZiffernblock(
          kompakt: schmal,
          eingabe: _eingabe,
          onZiffer: (z) {
            if (_eingabe.length < 3) setState(() => _eingabe += '$z');
          },
          onLoeschen: () {
            if (_eingabe.isNotEmpty) {
              setState(
                  () => _eingabe = _eingabe.substring(0, _eingabe.length - 1));
            }
          },
          onFertig: () {
            final wert = int.tryParse(_eingabe);
            if (wert != null) unawaited(antworte(wert));
          },
        ),
        hoeren,
      ]);
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        hoeren,
        FilledButton.icon(
          key: const ValueKey('rechenweg-weiter'),
          onPressed: _phase == _Phase.wartetWeiter
              ? () => unawaited(weiter())
              : null,
          icon: Icon(s.vomKind
              ? Icons.touch_app_rounded
              : Icons.arrow_forward_rounded),
          label: Text(s.vomKind ? "Ich mach's!" : 'Weiter'),
        ),
      ],
    );
  }
}

/// Einfaches Zehnerfeld (Zwanziger-Rechenrahmen, Fünferstruktur) zum
/// Anschauen. Nur leichte Widgets (keine Schatten, keine Shader), damit es
/// auf dem Fold7 flüssig bleibt.
class LumoZehnerfeld extends StatelessWidget {
  const LumoZehnerfeld({
    super.key,
    required this.reihe1,
    required this.reihe2,
    this.reduceMotion = false,
  });

  final int reihe1;
  final int reihe2;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final dauer =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 320);
    Widget reihe(int nummer, int an) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 10; i++) ...[
                if (i == 5) const SizedBox(width: 10),
                AnimatedContainer(
                  key: ValueKey('zehnerfeld-$nummer-$i'),
                  duration: dauer,
                  width: 24,
                  height: 24,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < an
                        ? (i < 5
                            ? const Color(0xFFD32F2F)
                            : const Color(0xFF1E88E5))
                        : const Color(0x33FFFFFF),
                    border: Border.all(color: const Color(0xFFB7C7D6)),
                  ),
                ),
              ],
            ],
          ),
        );
    return Semantics(
      label: 'Rechenrahmen: oben $reihe1, unten $reihe2 Perlen',
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${reihe1 + reihe2}',
            key: const ValueKey('zehnerfeld-summe'),
            style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(children: [reihe(1, reihe1), reihe(2, reihe2)]),
        ),
      ]),
    );
  }
}
