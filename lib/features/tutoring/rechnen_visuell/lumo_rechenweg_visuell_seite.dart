// Zuschaltbare Erweiterung der vorhandenen Lumo-Nachhilfe (Lumo B, 01.12.2026):
// derselbe Nachhilfe-Plan (Rechenweg aus `LumoNachhilfe.plan`, unverändert)
// wird hier langsam, Schritt für Schritt, mit Stimme und Baby-LUMO gezeigt.
// Die Seite ersetzt nichts; das Kind kehrt danach in die Nachhilfe zurück.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/tutoring/lumo_nachhilfe.dart';
import '../../story/baby_lumo_reactions.dart';
import 'lumo_rechenweg_player.dart';

/// Prüft eine Mitmach-Antwort gegen das, was der Plan selbst erwartet
/// (`NachhilfeSchritt.frage` bzw. die richtige Option bei „ergebnis“).
/// Keine eigene Didaktik: nur derselbe Vergleich wie in der Nachhilfe.
LumoMitmachRueckmeldung lumoNachhilfeAntwortPruefen(
    NachhilfeSchritt schritt, int wert) {
  final erwartet = schritt.frage ??
      (schritt.aktion.art == 'ergebnis' ? schritt.aktion.wert('richtig') : null);
  if (erwartet == null) return LumoMitmachRueckmeldung.weiter;
  return wert == erwartet
      ? LumoMitmachRueckmeldung.richtig
      : LumoMitmachRueckmeldung.nochmal;
}

class LumoRechenwegVisuellSeite extends StatefulWidget {
  const LumoRechenwegVisuellSeite({
    super.key,
    required this.plan,
    this.reduceMotion = false,
    this.sprecher,
    this.sprechStopp,
  });

  final NachhilfePlan plan;
  final bool reduceMotion;
  final LumoErklaerSprecher? sprecher;
  final LumoErklaerSprechStopp? sprechStopp;

  @override
  State<LumoRechenwegVisuellSeite> createState() =>
      _LumoRechenwegVisuellSeiteState();
}

class _LumoRechenwegVisuellSeiteState extends State<LumoRechenwegVisuellSeite> {
  final BabyLumoReactionController _baby = BabyLumoReactionController();
  late List<LumoErklaerSchritt> _schritte = _ausPlan();

  List<LumoErklaerSchritt> _ausPlan() => [
        for (final s in widget.plan.schritte) LumoErklaerSchritt.ausNachhilfe(s)
      ];

  @override
  void didUpdateWidget(covariant LumoRechenwegVisuellSeite oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.plan, widget.plan)) _schritte = _ausPlan();
  }

  @override
  void dispose() {
    _baby.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    return Scaffold(
      backgroundColor: const Color(0xFF03193F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF03193F),
        foregroundColor: Colors.white,
        title: Text('${plan.aufgabe.text} – Schritt für Schritt'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: LumoRechenwegPlayer(
                key: const ValueKey('rechenweg-player'),
                schritte: _schritte,
                aufgabe: plan.aufgabe,
                einleitung: plan.einleitung,
                abschluss: '${plan.lob} ${plan.abschluss}',
                babyLumo: _baby,
                reduceMotion: widget.reduceMotion,
                sprecher: widget.sprecher,
                sprechStopp: widget.sprechStopp,
                onAntwort: (a) => lumoNachhilfeAntwortPruefen(
                    plan.schritte[a.schrittIndex], a.wert),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Öffnet die Erweiterung für [plan]; stoppt vorher die laufende Stimme.
Future<void> zeigeLumoRechenwegVisuell(
  BuildContext context, {
  required NachhilfePlan plan,
  bool reduceMotion = false,
  LumoErklaerSprecher? sprecher,
  LumoErklaerSprechStopp? sprechStopp,
}) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LumoRechenwegVisuellSeite(
        plan: plan,
        reduceMotion: reduceMotion,
        sprecher: sprecher,
        sprechStopp: sprechStopp,
      ),
    ));

/// Sichert, dass ungenutzte Futures keine Warnung erzeugen.
void lumoRechenwegVisuellStarten(BuildContext context, NachhilfePlan plan,
        {bool reduceMotion = false,
        LumoErklaerSprecher? sprecher,
        LumoErklaerSprechStopp? sprechStopp}) =>
    unawaited(zeigeLumoRechenwegVisuell(context,
        plan: plan,
        reduceMotion: reduceMotion,
        sprecher: sprecher,
        sprechStopp: sprechStopp));
