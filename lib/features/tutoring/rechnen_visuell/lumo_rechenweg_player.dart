// „Rechnen visuell erklärt“ – Animations- und Stimm-Ebene (Lumo B, 01.12.2026).
//
// Spielt eine [Erklaerung] aus Bot A's Schrittmodell (`erklaer_schritte.dart`,
// PR #599) langsam und Schritt für Schritt ab:
// - Bild jedes Schritts als Animation (AnimationController + CustomPainter,
//   `lumo_erklaer_bild_animation.dart`),
// - Sprechtext als Daten über eine austauschbare [LumoErklaerStimme]
//   (Audiodateien per audioplayers, sonst Text-only; KEIN Geräte-TTS),
// - Mitmach-Frage: wartet auf die Eingabe des Kindes und meldet sie per
//   [LumoRechenwegPlayer.onAntwort] nach außen.
//
// Die Komponente erfindet KEINE Didaktik und bewertet NICHTS selbst:
// richtig/falsch entscheidet der Aufrufer (z. B. mit `MitmachFrage.pruefe`).
// Baby-LUMO wird über [BabyLumoReactionController] angebunden.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/tutoring/erklaer_schritte.dart';
import '../../../domain/tutoring/lumo_nachhilfe.dart';
import '../../story/baby_lumo_reactions.dart';
import '../nachhilfe_material.dart';
import 'lumo_erklaer_audio.dart';
import 'lumo_erklaer_bild_animation.dart';

/// Antwort des Kindes auf eine Mitmach-Frage (ungeprüft).
class LumoMitmachAntwort {
  const LumoMitmachAntwort({
    required this.schritt,
    required this.schrittIndex,
    required this.wert,
    required this.versuch,
  });

  final ErklaerSchritt schritt;
  final int schrittIndex;
  final int wert;

  /// 1 beim ersten Versuch dieses Schritts.
  final int versuch;
}

/// Entscheidung des Aufrufers über eine Antwort.
enum LumoMitmachRueckmeldung {
  /// Richtig: Bild bewegt sich (Kind-Schritt), Baby-LUMO freut sich, weiter.
  richtig,

  /// Noch nicht: Baby-LUMO ermutigt, Hilfe wird gezeigt/gesprochen.
  nochmal,

  /// Ohne Wertung weiter.
  weiter,
}

typedef LumoMitmachAuswertung = FutureOr<LumoMitmachRueckmeldung> Function(
    LumoMitmachAntwort antwort);

/// Wartet der Schritt auf eine Eingabe? Mitmach-Frage aus A's Modell oder
/// (bestehende Nachhilfe) ein Kind-Schritt „Ergebnis wählen“ mit Optionen.
bool lumoSchrittFragt(ErklaerSchritt s) =>
    s.mitmachFrage != null || lumoSchrittOptionen(s).isNotEmpty;

/// Auswahlmöglichkeiten (nur bestehende Nachhilfe-Aktion „ergebnis“).
List<int> lumoSchrittOptionen(ErklaerSchritt s) {
  final bild = s.bild;
  if (s.akteur == NachhilfeAkteur.kind &&
      s.mitmachFrage == null &&
      bild is BestehendeAktion &&
      bild.aktion.art == 'ergebnis') {
    return bild.aktion.optionen;
  }
  return const <int>[];
}

enum _Phase { spricht, wartetWeiter, wartetAntwort, fertig }

class LumoRechenwegPlayer extends StatefulWidget {
  const LumoRechenwegPlayer({
    super.key,
    required this.erklaerung,
    required this.onAntwort,
    this.stimme = const LumoErklaerStimmeStumm(),
    this.babyLumo,
    this.zeigeBabyLumo = true,
    this.reduceMotion = false,
    this.platzhalter = false,
    this.onSchritt,
    this.onFertig,
  });

  final Erklaerung erklaerung;
  final LumoMitmachAuswertung onAntwort;

  /// Sprachausgabe; Standard Text-only (keine Datei, keine TTS).
  final LumoErklaerStimme stimme;
  final BabyLumoReactionController? babyLumo;
  final bool zeigeBabyLumo;
  final bool reduceMotion;

  /// Zeigt ein deutliches „BEISPIEL – Platzhalter“-Etikett.
  final bool platzhalter;
  final ValueChanged<int>? onSchritt;
  final VoidCallback? onFertig;

  @override
  State<LumoRechenwegPlayer> createState() => LumoRechenwegPlayerState();
}

class LumoRechenwegPlayerState extends State<LumoRechenwegPlayer> {
  BabyLumoReactionController? _eigenerBaby;
  BabyLumoReactionController get _baby => widget.babyLumo ?? _eigenerBaby!;

  late List<ErklaerSchritt> _schritte = widget.erklaerung.geordnet;
  int _index = 0;
  _Phase _phase = _Phase.spricht;
  int _generation = 0;
  int _versuch = 0;
  String _eingabe = '';
  bool _wertet = false;
  String? _hilfeText;
  BabyLumoReaction? _reaktionRueckmeldung;
  Timer? _reaktionTimer;
  LumoErklaerSzene _szene = LumoErklaerSzene.start;
  int _revision = 0;

  /// Dauer einer Bildbewegung (ohne Reduced Motion).
  static const Duration bewegung = Duration(milliseconds: 1400);

  int get index => _index;
  bool get wartetAufAntwort => _phase == _Phase.wartetAntwort;
  bool get wartetAufWeiter => _phase == _Phase.wartetWeiter;
  bool get fertig => _phase == _Phase.fertig;
  LumoErklaerSzene get szene => _szene;

  ErklaerSchritt? get _aktuell =>
      _index < _schritte.length ? _schritte[_index] : null;

  String _schluessel(ErklaerSchritt s) => '${widget.erklaerung.id}/${s.id}';

  @override
  void initState() {
    super.initState();
    if (widget.babyLumo == null) _eigenerBaby = BabyLumoReactionController();
    _spaeterStarten();
  }

  @override
  void didUpdateWidget(covariant LumoRechenwegPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.erklaerung != widget.erklaerung) neuStarten();
  }

  @override
  void dispose() {
    _generation++;
    _reaktionTimer?.cancel();
    unawaited(widget.stimme.stopp());
    _eigenerBaby?.dispose();
    super.dispose();
  }

  void _zeigeReaktionKurz(BabyLumoReaction reaktion,
      {required Duration dauer, bool danachZuhoeren = false}) {
    _reaktionTimer?.cancel();
    setState(() => _reaktionRueckmeldung = reaktion);
    _reaktionTimer = Timer(dauer, () {
      _reaktionTimer = null;
      if (!mounted) return;
      if (danachZuhoeren && _phase == _Phase.wartetAntwort) {
        _baby.report(BabyLumoEvent.childInteracting);
      }
      setState(() => _reaktionRueckmeldung = null);
    });
  }

  void _beendeKurzreaktion() {
    _reaktionTimer?.cancel();
    _reaktionTimer = null;
    _reaktionRueckmeldung = null;
  }

  void _spaeterStarten() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_starte());
    });
  }

  /// Aufgabenwechsel: Stimme stoppen und von vorn beginnen.
  void neuStarten() {
    _generation++;
    unawaited(widget.stimme.stopp());
    setState(() {
      _schritte = widget.erklaerung.geordnet;
      _index = 0;
      _phase = _Phase.spricht;
      _szene = LumoErklaerSzene.start;
      _revision++;
      _eingabe = '';
      _hilfeText = null;
    });
    _spaeterStarten();
  }

  Future<void> _starte() async {
    final gen = _generation;
    _baby.report(BabyLumoEvent.missionStarted);
    final einleitung = widget.erklaerung.einleitung;
    if (einleitung != null && einleitung.trim().isNotEmpty) {
      await _sprich('${widget.erklaerung.id}/einleitung', einleitung, gen);
      if (!_aktiv(gen)) return;
    }
    await _betrete(gen);
  }

  bool _aktiv(int gen) => gen == _generation && mounted;

  Future<bool> _sprich(String schluessel, String text, int gen) async {
    if (!_aktiv(gen)) return false;
    try {
      return await widget.stimme.sprich(schluessel, text);
    } catch (_) {
      return false; // Text-only.
    }
  }

  void _zeigeBild(ErklaerBild bild) {
    setState(() {
      _szene = _szene.weiter(bild);
      _revision++;
    });
  }

  Future<void> _warteBewegung(int gen) async {
    if (widget.reduceMotion) return;
    await Future<void>.delayed(bewegung);
  }

  Future<void> _betrete(int gen) async {
    final s = _aktuell;
    if (s == null) {
      setState(() => _phase = _Phase.fertig);
      _baby.report(BabyLumoEvent.missionCompleted);
      widget.onFertig?.call();
      final e = widget.erklaerung;
      final ende = [e.lob, e.abschluss]
          .whereType<String>()
          .where((t) => t.trim().isNotEmpty)
          .join(' ');
      if (ende.isNotEmpty) await _sprich('${e.id}/abschluss', ende, gen);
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
    final lumoZeigt = s.akteur == NachhilfeAkteur.lumo;
    // Lumo-Schritt: Bild bewegt sich langsam, während der Satz läuft.
    if (lumoZeigt) _zeigeBild(s.bild);
    await Future.wait([
      if (lumoZeigt) _warteBewegung(gen),
      _sprich(_schluessel(s), s.sprechtext, gen),
    ]);
    if (!_aktiv(gen)) return;
    final frage = s.mitmachFrage;
    if (frage != null && frage.frage.trim() != s.sprechtext.trim()) {
      await _sprich('${_schluessel(s)}/frage', frage.frage, gen);
      if (!_aktiv(gen)) return;
    }
    if (lumoSchrittFragt(s)) {
      setState(() => _phase = _Phase.wartetAntwort);
      _baby.report(BabyLumoEvent.childInteracting);
    } else {
      setState(() => _phase = _Phase.wartetWeiter);
    }
  }

  /// Kind tippt „Weiter“ bzw. „Ich mach's!“ (Kind-Schritt ohne Frage).
  Future<void> weiter() async {
    final s = _aktuell;
    if (s == null || _phase != _Phase.wartetWeiter) return;
    final gen = ++_generation;
    unawaited(widget.stimme.stopp());
    if (s.akteur == NachhilfeAkteur.kind) {
      _baby.report(BabyLumoEvent.childInteracting);
      _zeigeBild(s.bild);
      await _warteBewegung(gen);
      if (!_aktiv(gen)) return;
    }
    setState(() => _index++);
    await _betrete(gen);
  }

  /// Satz (bzw. Hilfe) erneut abspielen; der Ablauf bleibt, wo er ist.
  Future<void> nochmalHoeren() async {
    final s = _aktuell;
    await widget.stimme.stopp();
    if (s == null) return;
    final hilfe = _hilfeText;
    await _sprich(hilfe == null ? _schluessel(s) : '${_schluessel(s)}/hilfe',
        hilfe ?? s.sprechtext, _generation);
  }

  /// Gibt die Eingabe des Kindes nach außen (keine eigene Bewertung).
  Future<void> antworte(int wert) async {
    final s = _aktuell;
    if (s == null || _phase != _Phase.wartetAntwort || _wertet) return;
    final gen = ++_generation;
    unawaited(widget.stimme.stopp());
    _beendeKurzreaktion();
    _versuch++;
    setState(() => _wertet = true);
    _baby.report(BabyLumoEvent.answerSubmitted);
    LumoMitmachRueckmeldung r;
    try {
      r = await widget.onAntwort(LumoMitmachAntwort(
          schritt: s, schrittIndex: _index, wert: wert, versuch: _versuch));
    } finally {
      if (mounted) setState(() => _wertet = false);
    }
    if (!_aktiv(gen)) return;
    if (r == LumoMitmachRueckmeldung.nochmal) {
      _baby.report(BabyLumoEvent.answerIncorrect);
      final hilfe = s.mitmachFrage?.fehlerHilfe ?? s.hilfe;
      setState(() {
        _eingabe = '';
        _hilfeText = hilfe;
      });
      _zeigeReaktionKurz(BabyLumoReaction.encourage,
          dauer: const Duration(milliseconds: 1800), danachZuhoeren: true);
      if (hilfe != null) await _sprich('${_schluessel(s)}/hilfe', hilfe, gen);
      return;
    }
    if (r == LumoMitmachRueckmeldung.richtig) {
      _baby.report(BabyLumoEvent.answerCorrect);
      _zeigeReaktionKurz(BabyLumoReaction.cheer,
          dauer: const Duration(milliseconds: 1000));
    }
    if (s.akteur == NachhilfeAkteur.kind) {
      _zeigeBild(s.bild);
      await _warteBewegung(gen);
      if (!_aktiv(gen)) return;
    }
    setState(() => _index++);
    await _betrete(gen);
  }

  @override
  Widget build(BuildContext context) {
    final s = _aktuell;
    final e = widget.erklaerung;
    final frage = s?.mitmachFrage;
    final text = s == null
        ? ([e.lob, e.abschluss].whereType<String>().join(' ').trim().isEmpty
            ? 'Geschafft!'
            : [e.lob, e.abschluss].whereType<String>().join(' '))
        : s.sprechtext;
    final schmal = MediaQuery.sizeOf(context).width < 520;
    return Semantics(
      container: true,
      label: 'Rechnen Schritt für Schritt: ${e.aufgabe.text}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.platzhalter)
            const Text('BEISPIEL – Platzhalter, kein freigegebener Rechenweg',
                key: ValueKey('rechenweg-platzhalter'),
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Color(0xFFFFC94A), fontWeight: FontWeight.w800)),
          Text(
            s == null
                ? 'Fertig'
                : 'Schritt ${_index + 1} von ${_schritte.length}',
            key: const ValueKey('rechenweg-fortschritt'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Color(0xFFB4D7E9),
                fontSize: 16,
                fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<BabyLumoReaction>(
            valueListenable: _baby,
            builder: (context, basisReaktion, _) {
              final reaktion = _reaktionRueckmeldung ?? basisReaktion;
              final status = switch (reaktion) {
                BabyLumoReaction.explain => (
                    'Lumo zeigt auf den Schritt',
                    Icons.north_east_rounded,
                    const Color(0xFF17658A),
                    const Color(0xFFDDF4FF),
                  ),
                BabyLumoReaction.listen => (
                    'Lumo hört dir zu',
                    Icons.hearing_rounded,
                    const Color(0xFF176B66),
                    const Color(0xFFE0F7F2),
                  ),
                BabyLumoReaction.think => (
                    'Lumo überlegt',
                    Icons.psychology_alt_rounded,
                    const Color(0xFF684A91),
                    const Color(0xFFF0E9FF),
                  ),
                BabyLumoReaction.encourage => (
                    'Wir probieren es gemeinsam',
                    Icons.volunteer_activism_rounded,
                    const Color(0xFF8A5A00),
                    const Color(0xFFFFF2CF),
                  ),
                BabyLumoReaction.cheer => (
                    'Richtig – der Schritt stimmt!',
                    Icons.check_circle_rounded,
                    const Color(0xFF256B42),
                    const Color(0xFFE1F5E8),
                  ),
                BabyLumoReaction.greet || BabyLumoReaction.rest => null,
              };
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (widget.zeigeBabyLumo)
                    BabyLumoReactionAvatar(
                      key: const ValueKey('rechenweg-baby-lumo'),
                      reaction: reaktion,
                      size: schmal ? 72 : 96,
                      reducedMotion: widget.reduceMotion,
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.zeigeBabyLumo && status != null)
                            AnimatedSwitcher(
                              duration: widget.reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 160),
                              child: Container(
                                key:
                                    ValueKey('baby-lumo-feedback-${status.$1}'),
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: status.$4,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(status.$2, size: 17, color: status.$3),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Semantics(
                                        liveRegion: true,
                                        child: Text(
                                          status.$1,
                                          key: const ValueKey(
                                              'baby-lumo-feedback-label'),
                                          style: TextStyle(
                                            color: status.$3,
                                            fontSize: 13,
                                            height: 1.15,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Text(text,
                              key: const ValueKey('rechenweg-text'),
                              style: const TextStyle(
                                  color: Color(0xFF12366A),
                                  fontSize: 19,
                                  height: 1.3,
                                  fontWeight: FontWeight.w600)),
                          if (frage != null &&
                              frage.frage.trim() != text.trim()) ...[
                            const SizedBox(height: 6),
                            Text(frage.frage,
                                key: const ValueKey('rechenweg-frage'),
                                style: const TextStyle(
                                    color: Color(0xFF187CAD),
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800)),
                          ],
                          if (_hilfeText != null) ...[
                            const SizedBox(height: 6),
                            Text(_hilfeText!,
                                key: const ValueKey('rechenweg-hilfe'),
                                style: const TextStyle(
                                    color: Color(0xFF8A5A00),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          LumoErklaerBildAnimation(
            szene: _szene,
            revision: _revision,
            aufgabe: e.aufgabe,
            reduceMotion: widget.reduceMotion,
            dauer: bewegung,
          ),
          if (s?.rechnung != null &&
              _phase != _Phase.spricht &&
              (s!.mitmachFrage == null || _phase != _Phase.wartetAntwort)) ...[
            const SizedBox(height: 8),
            Text(s.rechnung!.text,
                key: const ValueKey('rechenweg-rechnung'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800)),
          ],
          const SizedBox(height: 12),
          _bedienung(s, schmal),
        ],
      ),
    );
  }

  Widget _bedienung(ErklaerSchritt? s, bool schmal) {
    final hoeren = OutlinedButton.icon(
      key: const ValueKey('rechenweg-nochmal-hoeren'),
      onPressed: () => unawaited(nochmalHoeren()),
      icon: const Icon(Icons.replay_rounded),
      label: const Text('Nochmal'),
    );
    if (s == null) return const SizedBox.shrink();
    if (_phase == _Phase.wartetAntwort) {
      final optionen = lumoSchrittOptionen(s);
      if (optionen.isNotEmpty) {
        return Column(children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final o in optionen)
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
            final wert = MitmachFrage.lies(_eingabe);
            if (wert != null) unawaited(antworte(wert));
          },
        ),
        hoeren,
      ]);
    }
    final kind = s.akteur == NachhilfeAkteur.kind;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        hoeren,
        FilledButton.icon(
          key: const ValueKey('rechenweg-weiter'),
          onPressed:
              _phase == _Phase.wartetWeiter ? () => unawaited(weiter()) : null,
          icon: Icon(
              kind ? Icons.touch_app_rounded : Icons.arrow_forward_rounded),
          label: Text(kind ? "Ich mach's!" : 'Weiter'),
        ),
      ],
    );
  }
}
