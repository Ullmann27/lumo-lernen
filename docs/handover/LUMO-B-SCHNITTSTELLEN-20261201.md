# LUMO B – Schnittstellen Baby-LUMO · Missionen · Lernwerkstatt (Bot A), 01.12.2026

Verfasser: Lumo B (Grok Bot, Rolle GROK-B „Character & Story Studio“) für Heinz Ullmann.
Branch `lumo-b/baby-lumo-b05-b08`, Basis `integration/lumo-grok-20261201` = #580-Head
`3d1df304db6180b658028b7d9053b1953665ffe4`. Draft-PR: https://github.com/Ullmann27/lumo-lernen/pull/583.
Alle genannten Dateien sind im Branch eingecheckt, sofern nicht ausdrücklich als „anderer Branch/PR“ markiert.

## 0. Grenzen und Ausgangslage (aus 02_AKTUELLER_STAND_2026-12-01.md)
- **Kein bestätigter Rokoko-Export, kein articy-Runtime-Import.** 02, Z. 19: „Rokoko Create/Studio PLUS und
  articy:draft X: Arbeitspaket und Importvorbereitung zuvor berichtet; kein bestätigter verwendbarer
  Rokoko-Export, kein abgeschlossener Articy-Runtime-Import.“
- **Alte Kits fehlen.** 02, Z. 32: `LUMO_Articy_Rokoko_Entwicklungspaket.zip` und
  `LUMO_Marketing_Production_Kit.zip` „Sie sind nicht in diesem ZIP enthalten. Nicht als vorhandene Exporte ausgeben“.
- Rokoko und articy:draft X sind für Lumo B am 01.12.2026 **nicht angemeldet**. Daher wurde der Dialog-/Questgraph
  nach Masterauftrag §9 „im nachweislich vorhandenen Datenmodell“ gebaut („behaupte keinen erfolgten Articy-Import“).
- #580 ist laut 02, Z. 18 die native Flutter-Implementierung der Sternenkristalle; die HTML-Datei ist nur Vorschau.

## 1. Bausteine und Besitz
| Baustein | Datei | Besitzer | Rolle |
|---|---|---|---|
| Original-2D-Figur | `lib/widgets/fox/lumo_animated_fox.dart` (`LumoAnimatedFox`, `LumoFoxExpression`) | Bestand (gemeinsam) | Rendering, Bild-Cache, Ticker, Reduced Motion, Lebenszyklus. **Unverändert.** |
| Baby-LUMO-Reaktionen (B05) | `lib/features/story/baby_lumo_reactions.dart` | Lumo B | Reaktion → Ausdruck, Ereignis-Übergänge, Avatar-Hülle |
| Missions-Datenmodell | `lib/features/story/stellar_crystal_graph.dart` (`StellarNode`, `StellarChoice`, `StellarMission`, `StellarCrystalSession`) | #580 + Lumo B (B08: `StellarMission`) | Graph, Kristalle, Revisionsschutz |
| Mission 1 | `stellarCrystalMission` in `stellar_crystal_graph.dart` | #580 | „Die Sternenkristalle“, Kl. 2–4 |
| Mission 2 (B08) | `lib/features/story/stellar_observatory_graph.dart` | Lumo B | „Das Sternenobservatorium“, Kl. 2–4 |
| Missionsbildschirm | `lib/features/story/stellar_crystal_adventure.dart` (`LumoStellarCrystalAdventure`) | #580 + Lumo B | Darstellung einer Mission |
| Einstieg | `lib/features/story/lumo_quest_hub_screen.dart` | Bestand + #580 + Lumo B | Karten „Die Sternenkristalle“ und „Das Sternenobservatorium“ |
| Lernwerkstatt-Tutor | `lib/features/learning/lab/learning_workshop_tutor_card.dart` | #578 (Team B, in Basis enthalten) | Baby-LUMO neben Lernführungen, Vorlesen/Pause/Tempo |
| Konversations-Avatar | `lib/widgets/fox/lumo_baby_conversation_avatar.dart` | Bestand | Baby-LUMO im Gespräch |
| Aufgaben-Motion (Bot A) | `lib/widgets/design/lumo_task_motion.dart` | **anderer PR #581** (`grok/motion-lernaufgaben-20261201` @ a783aab2), nicht in diesem Branch | `LumoTaskReveal`, `LumoEquationReveal` |

Lumo B ändert **keine** Datei von Bot A (#581) und nicht die Lernwerkstatt-Dateien aus #578. Schnittmenge der
geänderten Dateien mit #581: keine (#581 ändert `einmaleins_screen.dart`, `minus_bis_10_screen.dart`,
`lumo_task_motion.dart`, eigene Doku/Tests).

## 2. Zustände von Baby-LUMO (B05)
`enum BabyLumoReaction { greet, listen, think, explain, encourage, rest, cheer }` = Masterauftrag §8
„begrüßen, zuhören, nachdenken, erklären/zeigen, ermutigen, ruhen und jubeln“.

| Reaktion | Ausdruck der Original-Figur | Screenreader-Label |
|---|---|---|
| greet | `LumoFoxExpression.greet` | „Baby Lumo winkt dir zu“ |
| listen | `idle` | „Baby Lumo hört dir zu“ |
| think | `think` | „Baby Lumo denkt mit dir nach“ |
| explain | `explain` | „Baby Lumo zeigt dir die Aufgabe“ |
| encourage | `comfort` | „Baby Lumo ermutigt dich“ |
| rest | `idle` | „Baby Lumo ruht sich aus“ |
| cheer | `celebrate` (8-Frame-Jubel, endet nach < 1,4 s von selbst) | „Baby Lumo freut sich mit dir“ |

Es gibt **keinen** eigenen „staunen“-Ausdruck in den vorhandenen Assets; er wurde nicht erfunden.

### Ereignisse (Eingang) und Übergänge
`enum BabyLumoEvent` und reine Funktion `babyLumoNextReaction(current, event)`:

| Ereignis | Folgereaktion |
|---|---|
| missionStarted, missionCompleted | greet |
| taskShown | explain |
| childInteracting | listen (Kindeingabe hat Vorrang, Lumo „pausiert“) |
| answerSubmitted | think |
| answerCorrect | cheer (einzige Quelle für Jubel) |
| answerIncorrect, hintShown | encourage (nie Tadel) |
| idleTimeout | rest; explain bleibt explain |
| paused | rest |

`BabyLumoReactionController extends ValueNotifier<BabyLumoReaction>` mit `report(event)`; gleiche Folgereaktion
löst keinen Rebuild aus.

### Cue-Format aus Missionsgraphen
`StellarNode.motionCue` (String) → `babyLumoReactionForCue(cue)`:
`welcome_wave|farewell → greet`, `celebrate → cheer`, `encourage → encourage`, `explain|point → explain`,
`listen → listen`, `think → think`, sonst `rest`. Die #580-Zuordnung bleibt exakt erhalten (Test
`#580 cue mapping is preserved exactly`).

### Darstellung
`BabyLumoReactionAvatar(reaction:, foxKey:, size:, active:, reducedMotion:)` → genau eine `LumoAnimatedFox`,
`voiceEnabled: false`, `mouthOverride: 0.0` (keine behauptete Lippen-Synchronität), `moving: false`.
Reduzierte Bewegung (App oder System) und Routen-Sichtbarkeit werden durchgereicht.

## 3. Missions-Datenformat (#580 + B08)
```dart
StellarChoice(label, target)                       // Antwort/Weg, target = Knoten-ID
StellarNode(title, text, rewardSlot, motionCue, choices)  // rewardSlot 0 = kein Kristall, 1..3 = Kristall
StellarMission(id, title, place, nodesForGrade, startId='welcome', endId='end', crystalCount=3)
StellarCrystalSession(grade: 2..4, mission: …)     // choose(revision, index), restart(), completed
```
- Stabile IDs für eine spätere articy-Übergabe: `<mission.id>.<knoten-id>`, z. B. `sternenobservatorium.time_hint2`.
- Regeln (getestet): alle Knoten erreichbar; von jedem Knoten ist `end` erreichbar; Fehlerschleifen haben einen
  Ausgang; `end` nur mit allen drei Kristallen; jeder Endpfad hat genau die Kristalle {1,2,3}, keine doppelten;
  veraltete Doppeltaps (falsche Revision) werden abgelehnt; Kristalle gelten nur für die Mission (kein XP,
  kein Profil, keine Speicherung).
- Übergabekandidat (kein articy-Export): `docs/handover/lumo-b-20261201/lumo-b-stellar-graphs.json`, erzeugt aus
  dem Dart-Modell durch `test/stellar_observatory_graph_test.dart` mit `LUMO_B_GRAPH_EXPORT_DIR`.

## 4. Verbindung zur Lernwerkstatt (Bot A / #578) – vorgeschlagene Schnittstelle, noch NICHT verdrahtet
Die Lernwerkstatt-Tutor-Karte (#578) wählt heute selbst: sprechen → `explain`, vorbereiten → `think`, sonst
`greet`. Die Aufgaben-Motion von Bot A (#581) hat keine Callbacks (`LumoTaskReveal(revealKey, child, reduced,
delay, duration, …)`, `LumoEquationReveal(text, style, solution, reduced, …)`).

Vorschlag zur Abstimmung im Draft-PR (additiv, kein gemeinsames Widget):
1. Aufgabenbildschirm meldet an einen `BabyLumoReactionController`: neue Aufgabe → `taskShown` (nach Ende des
   `LumoTaskReveal`, damit Lumo nicht gleichzeitig mit dem Inhalt einfliegt), Tippen → `childInteracting`,
   Prüfen → `answerSubmitted`, Ergebnis → `answerCorrect`/`answerIncorrect`, Hilfe → `hintShown`.
2. Fachliche Wahrheit bleibt im Aufgabensystem (transaktionaler Antwortabschluss, idempotente Belohnung); der
   Controller ist reine Darstellung.
3. Sprechen bleibt im Besitz von `LumoLearningNarration`/`LumoVoice`; während Sprechen gilt weiterhin die
   Tutor-Karten-Logik (Mund folgt `narration.avatarMouth`).
4. Bot A braucht dafür nur einen optionalen Callback `onRevealComplete` o. Ä. in seiner Komponente; das ist
   eine Anfrage an Bot A, keine Änderung durch Lumo B.

## 5. Performance (Galaxy Z Fold7, Ziel 60 FPS)
Keine neue Animation, kein neues Asset, eine Figureninstanz pro Bildschirm, gemeinsamer Bild-Cache. Widget-Tests
laufen auf ungefähren Fold7-Logikgrößen (412×960 außen, 840×900 innen) ohne Layoutfehler. **Kein Geräte- oder
Profile-Mode-Nachweis** (FrameTiming P50/P95/P99 fehlt). Siehe auch `docs/handover/lumo-b-20261201/B06-ASSET-RIG-PRUEFUNG.md`.

## 6. Offene Punkte
- Rokoko/articy anmelden (Heinz), dann B07/B09: echter articy-Export gegen das JSON-Schema oben prüfen.
- Verdrahtung Lernwerkstatt ↔ Controller nach Zustimmung von Bot A.
- Fold7-Profiling durch C/Team A auf einem abgestimmten Testbuild.

## 7. Nachtrag 01.12.2026, 14:30 (Wiener Zeit): Anbindung an `onRevealed` (#592) umgesetzt
Branch `lumo-b/baby-lumo-revealed` (Basis #592-Head `d969af98`, enthält #583). Bot A's `LumoTaskReveal` ruft
`onRevealed` je `revealKey` genau einmal nach Ende der Bewegung auf, bei Reduced Motion nach dem ersten Frame,
bei Abbruch oder dispose nicht. Lumo B ruft das Widget nur auf und ändert es nicht.

- `BabyLumoReactionController.enterCue(cue)`: Rückmeldungen (`welcome_wave`, `farewell`, `celebrate`, `encourage`)
  erscheinen sofort. Aufgaben-Cues (`babyLumoRevealCues` = `explain`, `point`, `listen`, `think`) behalten die
  bisherige Reaktion.
- `BabyLumoReactionController.taskRevealed(cue)`: wird bei `onRevealed` aufgerufen, dann folgt erklären/zeigen,
  zuhören (Lesetext) oder nachdenken (Logik).
- `stellar_crystal_adventure.dart`: Die Antwortwahlen stecken in `LumoTaskReveal(revealKey: revision,
  reduced: …, onRevealed: …)`. Eine Meldung mit veralteter Revision wird verworfen.
- Der Blick auf die Aufgabe ist in der 2D-Figur nicht steuerbar. „Erklären“ zeigt die vorhandene Zeigepfote.
- `LumoEquationReveal` wird im Missionsbildschirm nicht benutzt, weil es dort keine Rechenzeile gibt. Die
  Lernwerkstatt-/Modulbildschirme von Bot A sind noch nicht angebunden (deren Dateien gehören Bot A).
- Test: `test/baby_lumo_revealed_binding_test.dart`.
