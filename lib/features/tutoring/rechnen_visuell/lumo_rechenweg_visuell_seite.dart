// Zuschaltbare Erweiterung der vorhandenen Lumo-Nachhilfe (Lumo B, 01.12.2026):
// derselbe Nachhilfe-Plan wird über A's Adapter `Erklaerung.ausPlan`
// (PR #599) langsam, Schritt für Schritt, mit Animation, Stimme (Audiodateien
// oder Text-only) und Baby-LUMO gezeigt. Die Seite ersetzt nichts; das Kind
// kehrt danach in die Nachhilfe zurück.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/tutoring/erklaer_schritte.dart';
import '../../../domain/tutoring/lumo_nachhilfe.dart';
import '../../story/baby_lumo_reactions.dart';
import 'lumo_erklaer_audio.dart';
import 'lumo_rechenweg_player.dart';

/// Prüfung durch den Aufrufer, nur mit dem, was das Modell selbst erwartet:
/// `MitmachFrage.pruefe` (A) bzw. die richtige Option einer bestehenden
/// Nachhilfe-Aktion „ergebnis“. Keine eigene Didaktik.
LumoMitmachRueckmeldung lumoErklaerAntwortPruefen(
    ErklaerSchritt schritt, int wert) {
  final frage = schritt.mitmachFrage;
  if (frage != null) {
    return frage.pruefe(wert)
        ? LumoMitmachRueckmeldung.richtig
        : LumoMitmachRueckmeldung.nochmal;
  }
  final bild = schritt.bild;
  if (bild is BestehendeAktion && bild.aktion.art == 'ergebnis') {
    return wert == bild.aktion.wert('richtig')
        ? LumoMitmachRueckmeldung.richtig
        : LumoMitmachRueckmeldung.nochmal;
  }
  return LumoMitmachRueckmeldung.weiter;
}

class LumoRechenwegVisuellSeite extends StatefulWidget {
  const LumoRechenwegVisuellSeite({
    super.key,
    required this.erklaerung,
    this.reduceMotion = false,
    this.stimme = const LumoErklaerStimmeStumm(),
    this.platzhalter = false,
  });

  final Erklaerung erklaerung;
  final bool reduceMotion;
  final LumoErklaerStimme stimme;
  final bool platzhalter;

  @override
  State<LumoRechenwegVisuellSeite> createState() =>
      _LumoRechenwegVisuellSeiteState();
}

class _LumoRechenwegVisuellSeiteState extends State<LumoRechenwegVisuellSeite> {
  final BabyLumoReactionController _baby = BabyLumoReactionController();

  @override
  void dispose() {
    _baby.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.erklaerung;
    return Scaffold(
      backgroundColor: const Color(0xFF03193F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF03193F),
        foregroundColor: Colors.white,
        title: Text('${e.aufgabe.text} – Schritt für Schritt'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: LumoRechenwegPlayer(
                key: const ValueKey('rechenweg-player'),
                erklaerung: e,
                babyLumo: _baby,
                stimme: widget.stimme,
                reduceMotion: widget.reduceMotion,
                platzhalter: widget.platzhalter,
                onAntwort: (a) => lumoErklaerAntwortPruefen(a.schritt, a.wert),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Öffnet die Erweiterung für einen bestehenden Nachhilfe-Plan.
void lumoRechenwegVisuellStarten(BuildContext context, NachhilfePlan plan,
    {bool reduceMotion = false,
    LumoErklaerStimme stimme = const LumoErklaerStimmeStumm()}) {
  unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => LumoRechenwegVisuellSeite(
      erklaerung: Erklaerung.ausPlan(plan),
      reduceMotion: reduceMotion,
      stimme: stimme,
    ),
  )));
}
