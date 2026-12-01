# A06 – Zehnerübergang 8 + 7 (Grok-A, 01.12.2026)

> Arbeitsstand: **IMPLEMENTIERT, lokal GETESTET**. Dieses Dokument wird mit jedem Commit dieses
> Branches fortgeschrieben. Kein Status „ABGENOMMEN“.

| Punkt | Wert |
| --- | --- |
| Branch | `lumo-a/a06-zehneruebergang` |
| Basis (Stacked-PR) | `grok/motion-lernaufgaben-20261201` (#581) @ `a783aab28f2974d018d9455ca5e7831a0e43fa1e` |
| #575 (Lernwerkstatt) | Head `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3` – per `git merge-base --is-ancestor` in der Basis enthalten |
| Anschluss | bestehende Lernwerkstatt aus #575: `learning_workshop_*.dart`, `QuantityBridgeBoard`, Führung `guide-g2-continuity-plus20` (Aufgabe „Wie viel ist 8 + 7?“), Führung `guide-g1-ten` („Über die Zehn bauen“), Material der Zehnerwerkstatt (`place_value_material.dart`) |
| Nicht berührt | `learning_content_commands*` (#550), Schreibtrainer, Journal, Belohnungen, Lerninhalte der Führungen (Texte/Antworten unverändert) |

## Was gebaut wurde (im bestehenden Code)

| Datei | Änderung |
| --- | --- |
| `lib/features/learning/lab/learning_workshop_ten_bridge.dart` (neu) | `TenBridgeTask` (Mathe-Logik auf Basis von `WorkshopBridgeModel`), `TenBridgeFlowController` (Ablaufsteuerung 6.2), `WorkshopTenBridgeFlow` (Darstellung), `WorkshopTenBridgeTasks` (feste Zuordnung Führung → Aufgaben) |
| `lib/features/learning/lab/learning_workshop_guide_screen.dart` | Führung `guide-g2-continuity-plus20` zeigt den Ablauf zwischen Lumo-Karte und Erklärschritten; `enabled` = bestehendes `_active` (Profil/Route/Vordergrund), Bewegung folgt `reduceAnimations`/`calmMode` |
| `lib/features/learning/lab/learning_manipulatives.dart` | `QuantityBridgeBoard` erhält opt-in `motion`/`motionKey`: Startplättchen legen sich gestaffelt ins Feld, Vorrat gleitet herein, jeder verschobene Stein gleitet aus dem Vorrat an seinen Platz. Standard `motion: false` = bisheriges Verhalten (Lernlabor) |
| `lib/features/learning/lab/learning_workshop_visuals.dart` | `guide-g1-ten` („Über die Zehn bauen“, Modell 8 + 5): Brett mit `motion: true`; Texte, Keys und Logik unverändert |
| `test/learning/learning_workshop_ten_bridge_test.dart` (neu) | 19 Tests: Mathe-Logik, Zustände, Reduced Motion, richtige/falsche Antwort, Anschluss an die Führung |

Nicht geändert: `WorkshopModels.all` (bleibt 9 Modelle), Führungstexte, Antworten, 238 Katalogkombinationen, Lernlabor-Aufgaben, Schreibtrainer, Journal, Belohnungen, `learning_content_commands*`.

## Ablauf 8 + 7

1. **vorbereiten** – erster Frame steht, nichts wird bewertet.
2. **einführen** (≤ 0,9 s) – „8 + 7 = ?“ setzt sich mit `LumoEquationReveal` zusammen; die 8 goldenen Plättchen legen sich gestaffelt (30 ms) ins Zehnerfeld; die 7 blauen gleiten in den Vorrat; die Antwortkristalle folgen (`LumoTaskReveal`, 50 ms Staffelung). Schieben ist schon möglich und beendet die Einführung sofort; Antworten werden erst ab „interaktiv“ angenommen.
3. **interaktiv** – Das Kind verschiebt Steine per Antippen (Stein oder Taste „Verschieben“/„Zurück“, 48-dp-Ziele, Screenreader-Labels – Tastenalternative zu Drag-and-drop). Bei 2 verschobenen Steinen: Zehnerfeld voll → **Zehnerbündel** (Zehnerstange `PlaceValueRod` der Zehnerwerkstatt, Badge „10“) mit „8 + 2 = 10“ und „7 = 2 + 5“. Alle 7 verschoben → „10 + 5 = ?“.
4. **Antwort prüfen** – ganzzahlig; die Führung aus #575 akzeptiert zusätzlich „fünfzehn“.
5. **erklären/rückmelden** – richtig: „Richtig: 8 + 7 = 15. Die 8 braucht 2 bis zur Zehn. Von der 7 bleiben 5: 10 + 5 = 15.“; das „?“ verwandelt sich in 15. Falsch: konkrete Hilfe je Fehlertyp (siehe unten), Kristall wird ausgegraut, Kind probiert weiter.
6. **abschließen** – „15 = 1 Zehner + 5 Einer“ mit Zehnerstange und 5 Einerwürfeln. Abschluss-Rückruf je Aufgabe genau einmal.
7. **nächste Aufgabe** – Transfer 9 + 5 (vorhandene Aufgabe `bridge-9-5` der Zehnerbrücke im Lernlabor), danach „Geschafft!“ und „Von vorn“.

Abbruch: Timer tragen eine Generationsnummer; `dispose`, „Von vorn“ und Aufgabenwechsel machen alte Rückrufe wirkungslos. Ist die Führung inaktiv (Profilwechsel, Hintergrund, Route verdeckt), sind Brett und Kristalle gesperrt und es laufen keine Übergänge.

## Didaktik-Schema (Masterauftrag 7) für 8 + 7

| Feld | Inhalt |
| --- | --- |
| Lernziel | Addition mit Zehnerübergang durch schrittweises Rechnen: erste Zahl zur 10 ergänzen, zweite Zahl passend zerlegen, Rest addieren |
| Alters-/Kompetenzbereich | Führung `guide-g2-continuity-plus20` ist Klasse 2, Einheit „Plus bis 20“ (Katalog #575); Lernlabor-Thema „Zehnerbrücke“ ab Klasse 1 |
| Eingabe-/Antwortmodell | Steine verschieben (antippen/Tasten), Antwortkristalle 10 · 14 · 15 · 17; zusätzlich bleibt das Textfeld der Führung („Wie viel ist 8 + 7?“) |
| Zulässige Antworten | 15, „fünfzehn“ (Führung #575); ganzzahlig, keine Gleitkomma-/Rundungsfälle |
| Fehlvorstellungen → Rückmeldung | 14: Text der Führung #575 („7 + 7 ist 14 …“) · 10: Rest vergessen („Von der 7 sind aber noch 5 übrig. Leg sie neben die Zehn: 10 + 5.“) · 17: nach der Zehn die ganze 7 addiert („2 davon stecken schon in der Zehn. Es bleiben nur 5 übrig.“) · 16: um eins verzählt · 8/7: nur eine Zahl genannt · sonst: `mistake` der Führung |
| Hint 1 (Impuls) | „Wie viele Plättchen fehlen der 8 noch bis zur 10?“ |
| Hint 2 (visuelles Modell) | freie Plätze leuchten gold; „Dort passen genau 2 hinein. Zerlege die 7 in 2 und 5.“ (öffnet sich auch automatisch nach dem 2. Fehlversuch) |
| Hint 3 (angeleitetes Beispiel) | anderes Beispiel aus `guide-g1-ten`: 8 + 5 → 8 + 2 = 10, Rest 3, 10 + 3 = 13 |
| Transfer | 9 + 5 (Lernlabor `bridge-9-5`) |
| Wiederholung | „Von vorn“; Aufgaben der Zehnerbrücke im Lernlabor bleiben |
| Audio-/Textalternative | alle Schritte als Text und Semantik (liveRegion); keine Information nur über Bewegung/Farbe |
| Bewegungsreduktion | `reduceAnimations`, `calmMode`, `LumoMotion.appReduced`, System „Animationen entfernen“ → keine Einflüge, sofort interaktiv, Abschluss ohne Verzögerung |
| Testfälle | `test/learning/learning_workshop_ten_bridge_test.dart` |

Lehrplanbezug: In diesem Slice **nicht** neu gegen ris.bka.gv.at/bmb.gv.at belegt; die Zuordnung (Klasse 2, „Plus bis 20“) stammt aus dem bestehenden Katalog (#575). Belegung gehört zur Didaktik-Spezifikation (`lumo-a/didaktik-motion`).

## Performance (Ziel 60 FPS, nicht gemessen)

Nur `Transform`/`Opacity` (`FractionalTranslation`, `Transform.scale`, `FadeTransition`) über `LumoTaskReveal`; jede Bewegung endet (pumpAndSettle-tauglich), keine Endlosanimation. Der Ablauf liegt in einer `RepaintBoundary`. Eine Antwort erzeugt zwei Benachrichtigungen (prüfen → rückmelden), die im selben Frame zu einem Neuaufbau zusammenfallen; Animationen laufen über eigene Controller ohne Rebuild des Ablaufs. **Kein Profiling auf dem Galaxy Z Fold7** (kein Gerät/Build in diesem Lauf).

## Überschneidung mit anderen PRs (GitHub-API, 01.12.2026)

| PR | Head | gemeinsame Dateien |
| --- | --- | --- |
| #580 | `3d1df304` | keine |
| #578 | `58759111` | `learning_workshop_guide_screen.dart` (Stand von #578 ist in der Basis enthalten) |
| #579 | `ba28ae6b` | `learning_workshop_guide_screen.dart`, `learning_workshop_visuals.dart` (Basis) |
| #575 | `6ca8a018` | `learning_workshop_guide_screen.dart`, `learning_workshop_visuals.dart` (in der Basis enthalten) |
| #550 | `7ece8834` | keine (`learning_content_commands*` nicht berührt) |

Die Änderungen in den gemeinsamen Dateien sind additiv (ein Block im Guide-Screen, ein Parameter in `_BridgeExplorer`). Konfliktgefahr nur, falls #575/#578/#579 diese Stellen nach ihrem Head noch ändern.

## Rollback

Revert der A06-Commits. Ohne den Block im Guide-Screen ist die neue Datei ungenutzt; `motion` am Brett ist standardmäßig aus.

## Lokale Prüfung (echte Läufe, kein CI – GitHub Actions gesperrt)

Toolchain: Flutter 3.44.9 stable (Framework `6b182d2c75`), Dart 3.12.2, Linux-Box, `flutter pub get --offline`.

| Lauf | Stand | Ergebnis |
| --- | --- | --- |
| `flutter test` – 10 Dateien: `test/design/lumo_task_motion_test.dart`, `test/learning/learning_workshop_ten_bridge_test.dart` (neu), `learning_workshop_models_test`, `learning_workshop_place_value_continuity_test`, `learning_workshop_catalog_test`, `learning_workshop_math_coverage_test`, `test/learning_lab_manipulatives_test.dart`, `nextgen_lab_boards_test`, `nextgen_lab_bus_integration_test`, `lab_conversation_return_test` | Commit `30236a47` | **104 bestanden, 0 fehlgeschlagen, 0 übersprungen**, Exit 0 |
| `flutter analyze` – ganzes Projekt | Code-Stand `b6a46e3a` (danach nur Tests/Doku geändert) | 330 Hinweise: 0 Fehler, 7 Warnungen, 323 Infos – **alle in nicht von A06 berührten Dateien** (z. B. `home_content.dart`, `lumo_magic_hub_screen.dart`, `tools/`) |
| `flutter analyze` – `lib/features/learning/lab` + neuer Test | Commit `30236a47` | No issues found |

Kein vollständiger Gesamt-Testlauf aller Testdateien. Keine Geräteprüfung, kein Profiling, keine APK.
