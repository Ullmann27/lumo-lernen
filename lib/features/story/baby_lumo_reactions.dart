// Baby-LUMO-Reaktionszustände (Masterauftrag B05, Lumo B, 01.12.2026).
//
// Eine eigene, rein lokale Präsentationskomponente über der bestehenden
// Original-2D-Figur [LumoAnimatedFox]. Sie erzeugt KEINE neuen Assets,
// keine Audio-Ausgabe und keine Lippen-Synchronität; sie wählt nur einen der
// vorhandenen Ausdrücke (idle, greet, think, explain, celebrate, comfort).
// Fachliche Wahrheit (richtig/falsch, Kristalle) bleibt in der Mission;
// diese Komponente ist nur Darstellung.
import 'package:flutter/material.dart';

import '../../widgets/fox/lumo_animated_fox.dart';

/// Die sieben Reaktionen aus Masterauftrag Abschnitt 8:
/// begrüßen, zuhören, nachdenken, erklären/zeigen, ermutigen, ruhen, jubeln.
enum BabyLumoReaction { greet, listen, think, explain, encourage, rest, cheer }

extension BabyLumoReactionPresentation on BabyLumoReaction {
  /// Abbildung auf die vorhandenen Ausdrücke der Original-Figur.
  LumoFoxExpression get expression => switch (this) {
        BabyLumoReaction.greet => LumoFoxExpression.greet,
        BabyLumoReaction.listen => LumoFoxExpression.idle,
        BabyLumoReaction.think => LumoFoxExpression.think,
        BabyLumoReaction.explain => LumoFoxExpression.explain,
        BabyLumoReaction.encourage => LumoFoxExpression.comfort,
        BabyLumoReaction.rest => LumoFoxExpression.idle,
        BabyLumoReaction.cheer => LumoFoxExpression.celebrate,
      };

  /// Kurzer, kindgerechter Zustandstext für Screenreader.
  String get semanticsLabel => switch (this) {
        BabyLumoReaction.greet => 'Baby Lumo winkt dir zu',
        BabyLumoReaction.listen => 'Baby Lumo hört dir zu',
        BabyLumoReaction.think => 'Baby Lumo denkt mit dir nach',
        BabyLumoReaction.explain => 'Baby Lumo zeigt dir die Aufgabe',
        BabyLumoReaction.encourage => 'Baby Lumo ermutigt dich',
        BabyLumoReaction.rest => 'Baby Lumo ruht sich aus',
        BabyLumoReaction.cheer => 'Baby Lumo freut sich mit dir',
      };
}

/// Semantische Cues aus dem #580-Graphen (StellarNode.motionCue).
/// Unbekannte Cues fallen ruhig auf [BabyLumoReaction.rest] zurück.
BabyLumoReaction babyLumoReactionForCue(String motionCue) =>
    switch (motionCue) {
      'welcome_wave' || 'farewell' => BabyLumoReaction.greet,
      'celebrate' => BabyLumoReaction.cheer,
      'encourage' => BabyLumoReaction.encourage,
      'explain' || 'point' => BabyLumoReaction.explain,
      'listen' => BabyLumoReaction.listen,
      'think' => BabyLumoReaction.think,
      _ => BabyLumoReaction.rest,
    };

/// Ereignisse, die Mission oder Lernaufgabe an Baby-LUMO melden dürfen.
enum BabyLumoEvent {
  missionStarted,
  taskShown,
  childInteracting,
  answerSubmitted,
  answerCorrect,
  answerIncorrect,
  hintShown,
  idleTimeout,
  paused,
  missionCompleted,
}

/// Reine, deterministische Zustandsübergänge (testbar ohne Widget).
/// Regeln: Fehler führen immer zu Ermutigung, nie zu Tadel; Jubel nur bei
/// echter richtiger Antwort; Kindeingabe hat Vorrang (Lumo hört zu).
BabyLumoReaction babyLumoNextReaction(
    BabyLumoReaction current, BabyLumoEvent event) {
  switch (event) {
    case BabyLumoEvent.missionStarted:
    case BabyLumoEvent.missionCompleted:
      return BabyLumoReaction.greet;
    case BabyLumoEvent.taskShown:
      return BabyLumoReaction.explain;
    case BabyLumoEvent.childInteracting:
      return BabyLumoReaction.listen;
    case BabyLumoEvent.answerSubmitted:
      return BabyLumoReaction.think;
    case BabyLumoEvent.answerCorrect:
      return BabyLumoReaction.cheer;
    case BabyLumoEvent.answerIncorrect:
    case BabyLumoEvent.hintShown:
      return BabyLumoReaction.encourage;
    case BabyLumoEvent.idleTimeout:
      // Jubel und Ermutigung klingen ruhig aus; Erklären bleibt stehen,
      // damit Lumo nicht vom Inhalt ablenkt.
      return current == BabyLumoReaction.explain
          ? BabyLumoReaction.explain
          : BabyLumoReaction.rest;
    case BabyLumoEvent.paused:
      return BabyLumoReaction.rest;
  }
}

/// Cues, deren Reaktion erst nach „Aufgabe fertig eingeblendet“ erscheint
/// (Bot A: `onRevealed` von `LumoTaskReveal`/`LumoEquationReveal`), damit
/// Baby-LUMO sich nicht gleichzeitig mit dem einfliegenden Inhalt bewegt.
/// Rückmeldungen (begrüßen, jubeln, ermutigen, verabschieden) kommen sofort.
const babyLumoRevealCues = <String>{'explain', 'point', 'listen', 'think'};

bool babyLumoCueWaitsForReveal(String motionCue) =>
    babyLumoRevealCues.contains(motionCue);

/// Ein kleiner Listenable-Zustand für Bildschirme, die Ereignisse melden.
/// Gleiche Folgereaktion löst keinen Rebuild aus (keine Doppelanimation).
class BabyLumoReactionController extends ValueNotifier<BabyLumoReaction> {
  BabyLumoReactionController([super.initial = BabyLumoReaction.greet]);

  void report(BabyLumoEvent event) {
    value = babyLumoNextReaction(value, event);
  }

  /// Neuer Knoten/neue Aufgabe ist da, aber noch in Bewegung: Rückmeldungen
  /// sofort zeigen, Aufgaben-Cues behalten die bisherige Reaktion.
  void enterCue(String motionCue) {
    if (!babyLumoCueWaitsForReveal(motionCue)) {
      value = babyLumoReactionForCue(motionCue);
    }
  }

  /// Aufgabe fertig eingeblendet (`onRevealed`): Baby-LUMO wendet sich der
  /// Aufgabe zu – erklären/zeigen, zuhören (Lesetext) oder nachdenken.
  /// Für Rückmeldungs-Cues ändert sich nichts (sie wurden schon gezeigt).
  void taskRevealed(String motionCue) {
    if (babyLumoCueWaitsForReveal(motionCue)) {
      value = babyLumoReactionForCue(motionCue);
    }
  }
}

/// Darstellung: genau EINE Instanz der Original-Figur mit Zustandslabel.
/// Stimme aus, Mund geschlossen (keine behauptete Lippen-Synchronität),
/// Reduzierte Bewegung und Sichtbarkeit der Route werden durchgereicht.
class BabyLumoReactionAvatar extends StatelessWidget {
  const BabyLumoReactionAvatar({
    super.key,
    required this.reaction,
    this.foxKey,
    this.size = 132,
    this.active = true,
    this.reducedMotion = false,
  });

  final BabyLumoReaction reaction;
  final Key? foxKey;
  final double size;
  final bool active;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: reaction.semanticsLabel,
        child: ExcludeSemantics(
          child: LumoAnimatedFox(
            key: foxKey,
            size: size,
            moving: false,
            active: active,
            reducedMotion: reducedMotion,
            expression: reaction.expression,
            voiceEnabled: false,
            mouthOverride: 0.0,
            conversationPerformance: true,
          ),
        ),
      );
}
