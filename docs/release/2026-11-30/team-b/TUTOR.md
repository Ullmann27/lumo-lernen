# B2: Baby Lumo, Lernwerkstatt und Tutor-Datenwege

Stand: 30. November 2026. Ausgangsquelle: PR 575, `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3`. Der verbindliche integrierte Commit und die Übernahme durch Team A stehen in der gemeinsamen Team-B-Übergabe. Dieser Bericht beschreibt die B2-Änderungen und deren tatsächlich ausgeführte Prüfungen.

## Ergebnis

Die vorhandene Lernwerkstatt hat jetzt eine sichtbare Baby-Lumo-Erklärungskarte mit ausdrücklichem Vorlesen, langsamerem Vorlesen, Pause und Wiederholen. Sie verwendet die bereits vorhandene Figur mit violettem Pullover und gelbem Stern. Sie liest den tatsächlichen Text des gewählten Erklärungsschritts. Das Öffnen einer Seite startet keine Sprache.

Die Karte besitzt keinen eigenen globalen Sprachdienst. Die Seite besitzt eine `LumoLearningNarration`, die den vorhandenen zentralen Player nutzt und ihre eigene Anfrage verfolgt. Beim Wechsel des Erklärungsschritts, beim Profilwechsel und beim Verlassen stoppt sie nur ihre eigene Wiedergabe. Hintergrund und eine überdeckende Route pausieren; Rückkehr startet nicht automatisch erneut. Eine alte Seite kann die inzwischen von einer anderen Seite beanspruchte Aufnahme nicht stoppen.

Bei fehlender lokaler Aufnahme und nicht freigegebener lokaler Sprachsynthese bleibt der genaue Erklärungstext lesbar. Die Karte zeigt die fehlende Vorleseverfügbarkeit an. Sie aktiviert weder ein Mikrofon noch einen neuen Provider. Die zentrale bereits gewählte Stimmenidentität und deren Freigaben gelten weiter; die optionale ältere Sulafat-Stimme ist damit nicht aus der gesamten Anwendung entfernt.

## Dateien und Zuständigkeit

| Datei | Änderung |
| --- | --- |
| `lib/features/learning/lab/learning_workshop_tutor_card.dart` | Neue Ansicht über den seitengebundenen Narrator; Originalfigur, Zustände, Bedienelemente, flexible Anordnung |
| `lib/features/learning/lab/learning_workshop_guide_screen.dart` | Tatsächliche Einbindung in vorhandene Guides; Profil-, Route-, Lebenszyklus- und Schrittwechsel; kontrollierter Übergang zur echten Übung |
| `lib/core/lumo_learning_narration.dart` | Optionaler Geschwindigkeitsfaktor ohne Änderung der globalen Einstellung; Wiederholung behält das Tempo; Mundsignal nur aus eigener hörbarer Wiedergabe |
| `lib/core/lumo_visual_aid_service.dart` | Ausschließlich lokale Bildhilfe; vollständiger Rechenausdruck, Ergebnisprüfung, Null- und Singularfälle |
| `lib/core/lumo_ai_proxy_client.dart` | Begrenzte und geprüfte History, Namensminimierung in sämtlichen übertragenen Chat-Textfeldern, vollständige Prüfung angezeigter Aufgabenfelder |
| `test/learning_speech_narration_test.dart` | Tempo-, Mundsignal- und bestehende Ownership-Verträge |
| `test/core/lumo_visual_aid_privacy_test.dart` | Keine Netzwerkerzeugung, unabhängige Mengenprüfung, ungeeignete Ausdrücke |
| `test/ai_transport_regression_test.dart` | HTTP-Verträge mit lokalem Testserver; Namens-, Rollen-, Größen- und Ausgabefeld-Negativfälle |
| `test/learning/learning_workshop_tutor_test.dart` | Zehn Widgetfälle für Bedienung, Lebenszyklus, Stimmfreigabe, fehlende Aufnahme, fremden Audioinhaber und Layout |
| `test/design/learning_workshop_tutor_capture_test.dart` | Reproduzierbare Rasterbilder der echten Guide-Ansicht und Original-Assets |

Android-/Godot-Code, Versionierung, Signing, zentrale Profilwriter, Journal und Schreibtrainer wurden von B2 nicht geändert. Die Lerninhaltsdateien gehören B1/B3. Die lokale Lehrerantwort und deren Bildpfad wurden separat vom Team-B-Koordinator bearbeitet.

## Konkrete Reparaturen an Datenwegen

### Lokale Bildhilfe

Der bisherige Service konnte nach mehreren Fehlversuchen beziehungsweise einer ausdrücklichen Bildanforderung allein anhand von `aiProxyEnabled` einen Remoteweg wählen. Der Request enthielt unter anderem `childName`, Klassenstufe und Aufgabentexte; die Response konnte eine externe Bildadresse enthalten. Der Service prüfte dabei die differenzierte Lernbereichsfreigabe nicht.

Das ist ein belegter latenter Fehler der Service-API. Ein tatsächlicher Upload eines Kindes wurde nicht beobachtet. Der geprüfte vorhandene Aufrufer `learning_content.dart:_loadVisualAid` setzte bereits `aiProxyEnabled:false`. Er prüft nach dem asynchronen Ergebnis außerdem Aufgabeninstanz, Profilgeneration und Hilfefreigabe. Diese vorhandenen Ownership-Prüfungen bleiben wirksam.

Der Service erstellt jetzt in allen Elternmodi und für alle Versuchsstände ausschließlich seine vorhandene lokale Erklärung. Er erzeugt keinen `HttpClient`. `shouldUsePaidImage` bleibt für API-Kompatibilität erhalten und liefert `false`. Eine begrenzte Historie enthält nur lokale Themaschlüssel, keine übertragene Aufgabe oder gespeicherten Erklärungstexte.

Die Rechenbilder akzeptieren nur einen vollständigen einfachen Plus-/Minusausdruck mit nichtnegativen ganzen Zahlen, richtigem hinterlegtem Ergebnis und höchstens 20 sichtbaren Objekten. Teiltreffer in Dezimalzahlen, negativen Zahlen und Ausdrücken mit mehreren Operationen sind ausgeschlossen. Nicht passende Aufgaben behalten die allgemeine lokale Bildhilfe mit dem vorhandenen Aufgabentext. Null wird als Null angezeigt; Plus/Minus null behauptet keine vergrößerte/verkleinerte Menge. Singularformen sind korrigiert.

### Optionale Chat- und Aufgabengenerierung

Die bestehenden Elternmodi bleiben maßgeblich. Eine reine Chat-Freigabe erlaubt weiterhin keine Tutor-/Aufgabengenerierungsanfrage. Das wurde mit einem lokalen HTTP-Testserver ohne eingehenden Request geprüft.

Die letzte begrenzte Chat-History akzeptiert nur `user`/`assistant`, nichtleere Texte mit höchstens 1.200 Zeichen und Inhalte, die den vorhandenen lokalen Kinderschutzfilter bestehen. Einträge mit bekanntem Profilnamen werden verworfen. Aktuelle Fragen und alle zehn übertragenen freien Kontextfelder mit bekanntem Profilnamen bleiben vollständig auf dem lokalen Antwortweg. Berücksichtigt werden vollständige Namen, Namensbestandteile und übliche Besitzformen wie „Alinas“, „Zoey's“ und „Zoey’s“. Der Negativtest umfasst acht Namensformen und jedes der zehn Kontextfelder; ein längeres neutrales Wort mit zufälligem Namensbestandteil wird weiterhin korrekt behandelt.

Generierte Aufgaben werden vor der Anzeige in allen Feldern geprüft: Frage, Lösung, jede Auswahloption, Erklärung und Bildhinweis. Typfehler und überlange Felder werden verworfen. Antworttexte über 4.000 Zeichen führen zur lokalen Hilferückgabe. Vorhandene Fehlerbehandlung für Limits und Providerfehler bleibt getestet.

Diese Maßnahmen sind begrenzte Schutzmechanismen. Sie erkennen keine beliebigen unbekannten personenbezogenen Daten und beweisen weder die Eignung eines Providers für Kinder noch sachliche Richtigkeit generierter Antworten. Optionale `/chat`, `/tasks` und der separate freigegebene Sprachpfad bestehen weiterhin. Die offenen Provider-, Retentions-, Freigabe- und Meldemechanismusfragen bleiben in den Store-/Datenflussunterlagen ausgewiesen.

## Bedienung, Bewegung und Originalfigur

Alle neuen Touchflächen haben mindestens 48 × 48 logische Pixel. Die Widgettests prüfen reale Pointer-Erreichbarkeit, Vorlesen/Pause/Wiederholen und Größen; sie prüfen außerdem 320 × 740 bei zweifacher Textgröße, 840 × 720 sowie 915 × 412 bei Textfaktor 1,4. Schmale Ansichten und große Schrift ordnen die Karte untereinander an.

Ruhemodus und reduzierte Bewegung werden an die Originalfigur weitergegeben. Der vorhandene Bewegungstest bestätigt das Einfrieren dekorativer Bewegung. Ein Mundsignal wird nur freigegeben, wenn Anfrageinhaber und tatsächlich gestarteter Wiedergabeinhaber übereinstimmen, die Stimme eingeschaltet ist, die Wiedergabe hörbar ist und ein endlicher echter Envelope-Wert vorliegt. Eine fremde oder nur vorbereitete Anfrage erzeugt keine angebliche eigene Mundbewegung.

Es wurde kein neues Figurenmodell erstellt. Die Rasterbilder belegen die Einbindung der vorhandenen Figur; sie belegen kein 3D-Rig, keine reale Android-Lippensynchronisation und keine 60-FPS-Leistung.

## Ausgeführte Prüfungen

**Finaler B2-Regressionslauf: 90 Tests bestanden, Exit 0, 25 Sekunden.** Die 13 Testdateien sind im nachstehenden Befehl vollständig aufgeführt. Darin enthalten sind 42 gezielte B2-Fälle, bestehende Voice-/Ownership-/Mikrofon-/Half-Duplex-/Bewegungs- und Lernwerkstatt-Regressionsfälle sowie zwei Rastertests. Der Mengenfall prüft intern 253 unabhängig berechnete Plus-/Minus-Kombinationen.

**Statische Analyse: neun B2-Code-/Testdateien, „No issues found!“, Exit 0.** Der anschließend ergänzte Rastertest wurde im vollständigen Regressionslauf kompiliert und ausgeführt; er gehört nicht zu dieser neun Dateien umfassenden Analysequittung.

Die ersten neuen Widgetläufe scheiterten an einem Testharness-Problem mit nativen Mock-Futures zwischen Fake-Async und echtem Async sowie an einer unzulässigen simulierten Lifecycle-Transition. Der Harness wurde korrigiert: Pointerereignisse starten native Mock-Futures im realen Async-Bereich, die Übergänge durchlaufen `inactive`/`hidden`, und fremde Audioquellen werden erst nach ihren Ownership-Assertions bereinigt. Produktassertionen wurden dafür nicht entfernt oder abgesenkt. Die finale Quittung enthält keine übersprungenen Tests.

### Reproduktion

Aus dem Repository mit installiertem Flutter und aufgelöster gesperrter Abhängigkeitsliste:

```bash
BOT=true FLUTTER_SUPPRESS_ANALYTICS=true \
LUMO_TEAM_B_CAPTURE_DIR=docs/release/2026-11-30/team-b/evidence \
flutter test --no-pub --concurrency=1 --reporter=expanded \
  test/learning_speech_narration_test.dart \
  test/core/lumo_visual_aid_privacy_test.dart \
  test/ai_transport_regression_test.dart \
  test/learning/learning_workshop_tutor_test.dart \
  test/learning_speech_playback_test.dart \
  test/lumo_conversation_owner_lifecycle_test.dart \
  test/lumo_conversation_playback_ownership_test.dart \
  test/lumo_agent_microphone_lifecycle_test.dart \
  test/lumo_agent_half_duplex_completion_test.dart \
  test/lumo_animated_fox_motion_test.dart \
  test/learning/learning_workshop_navigation_test.dart \
  test/learning/learning_workshop_place_value_continuity_test.dart \
  test/design/learning_workshop_tutor_capture_test.dart
```

```bash
BOT=true FLUTTER_SUPPRESS_ANALYTICS=true flutter analyze --no-pub \
  lib/core/lumo_ai_proxy_client.dart \
  lib/core/lumo_visual_aid_service.dart \
  lib/core/lumo_learning_narration.dart \
  lib/features/learning/lab/learning_workshop_tutor_card.dart \
  lib/features/learning/lab/learning_workshop_guide_screen.dart \
  test/learning_speech_narration_test.dart \
  test/core/lumo_visual_aid_privacy_test.dart \
  test/ai_transport_regression_test.dart \
  test/learning/learning_workshop_tutor_test.dart
```

### Belege

- [Finales Testprotokoll](evidence/b2-final-tests.log)
- [Finale Analysequittung](evidence/b2-final-analysis.log)
- [Telefon, 412 × 915 logische Pixel](evidence/tutor-phone.png)
- [Breite Ansicht, 840 × 720 logische Pixel](evidence/tutor-fold-open.png)

Beide PNGs wurden aus dem echten Flutter-Widgetbaum mit Originalfonts und Original-Assets bei Rasterfaktor 1,5 erzeugt und anschließend visuell gelesen. Figur, Text und Hauptbedienelemente sind sichtbar; weder Textüberlauf noch Beschnitt der Karte wurde beobachtet. Der untere Guide-Inhalt ist regulär scrollbar.

Die Audioquittungen verwenden simulierte native Playerereignisse. Reale Lautsprecherwiedergabe, Mikrofonverhalten auf einem physischen Android-Gerät, Unterbrechungen durch Betriebssystem/Telefonie und FPS-Messungen bleiben Aufgaben der Geräteabnahme durch Team A. Dieser Bericht ist keine APK-/AAB-, Store- oder Providerfreigabe.

## Gegenseitiger Review

B1 prüfte Narration/Lifecycle, mathematische Bildgrenzen und Proxyfelder. Dabei wurden die zunächst noch offenen aktuellen Namens-/Kontextfelder sowie Singularformulierungen gefunden und innerhalb B2 repariert. B2 prüfte die neuen Sprach-/Logik- und Deutsch-Guides fachlich. Die gemeldeten eindeutigen Antwort-/Formulierungsverbesserungen wurden zur Bearbeitung an B1 übergeben; B2 hat deren Inhaltsdateien nicht verändert.

Die Datenflussbelege und verbleibenden Cloudfragen wurden mit B3 anhand der aktuellen Codepfade abgeglichen. Die gemeinsame Übergabe muss die finale Integration und die Store-/Gerätesperren getrennt bestätigen.

## Nachtrag: unabhängiger Teacher-Gegenreview und neun Guardtests

Der Koordinator bat B2 anschließend um eine unabhängige Prüfung seiner Teacher-/Bild-/Rechenänderungen. Vier konkrete Befunde wurden gemeldet und **vom Koordinator in dessen Dateien** behoben:

1. Die vorhandene lokale Sicherheitsentscheidung muss vor dem Bild-Sofortzweig und dem Offline-Brain laufen. Andernfalls konnte eine akute Hilfebotschaft mit angehängtem Bildwunsch nur ein Hundebild auslösen.
2. Der Widerruf beziehungsweise die Änderung der KI-Freigabe während einer wartenden Anfrage muss den Transport schließen und eine trotzdem eintreffende Antwort verwerfen.
3. Eine verspätete automatische Teacher-Antwort darf keine inzwischen neu beanspruchte fremde Audioquelle unterbrechen. Der zentrale Requestinhaber wird vor dem automatischen Sprechen erneut geprüft; nicht unterbrechendes Feedback nutzt den vorhandenen Narrator.
4. Die Rechteckerklärung muss auch gleiche Seitenlängen korrekt beschreiben. Die korrigierte Formulierung benennt gleich lange gegenüberliegende Seiten.

B2 ergänzte ausschließlich `test/learning/teacher_request_guards_test.dart`, keine weiteren Teacher-Produktänderungen. **Neun zusätzliche Widgettests bestanden, Exit 0, zwei Sekunden:** vier Sicherheitsfälle (Bild/Brain, KI an/aus), drei laufende Freigabewiderrufe (`disabled`, `chatOnly`, `readingHelp`), ein fremder Audioinhaber und eine positive Kontrolle, dass die unveränderte eigene Anfrage weiterhin ihre Antwort vorlesen kann.

Der HTTP-Mock zeichnet `close(force:true)` auf und liefert anschließend absichtlich trotzdem eine verspätete Response. Dadurch werden sowohl die Transportabbruchanforderung als auch die unabhängige UI-/Sprach-Abweisung geprüft. Dies ist ein deterministischer Clientvertrag, kein Live-Providerbeleg. Der erste Lauf musste seinen Mock-URI-Vergleich korrigieren: `/chat?` mit leerer Query bezeichnet denselben getesteten Endpunkt wie `/chat`. Die Produktassertionen wurden beibehalten.

Eine weitere statische Analyse des neuen Guardtests und des Rastertests ergab **„No issues found!“, Exit 0**. Die oben dokumentierten 90 Tests und diese neun zusätzlichen Tests wurden in getrennten Läufen ausgeführt; die Testmengen sind disjunkt.

```bash
BOT=true FLUTTER_SUPPRESS_ANALYTICS=true flutter test --no-pub \
  --concurrency=1 --reporter=expanded \
  test/learning/teacher_request_guards_test.dart
BOT=true FLUTTER_SUPPRESS_ANALYTICS=true flutter analyze --no-pub \
  test/learning/teacher_request_guards_test.dart \
  test/design/learning_workshop_tutor_capture_test.dart
```

- [Teacher-Guard-Testprotokoll](evidence/b2-teacher-guards-tests.log)
- [Teacher-Guard-/Raster-Analyse](evidence/b2-teacher-guards-analysis.log)
- [Dateihashes der B2-Übergabe](evidence/b2-files.sha256)
