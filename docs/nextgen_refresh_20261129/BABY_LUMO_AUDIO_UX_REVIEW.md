# Baby Lumo – Abschluss der Audio- und Header-Prüfung

Stand: 29. November 2026. Geprüft im wiederhergestellten Flutter-Arbeitsstand.

## Ergebnis

Baby Lumos Mundbewegung und der Freisprechablauf sind jetzt an den tatsächlich
eigenen Sprachauftrag gebunden. Ein abgeschlossener fremder Clip oder nur das
erste Segment einer längeren Antwort reicht nicht mehr aus, um den Auftrag als
erfolgreich beendet zu behandeln. Der bewusst eingeschaltete Freisprechmodus
darf erst nach dem vollständigen eigenen Erfolg erneut zuhören.

Die anschließende, kleine Oberflächenänderung begrüßt Kinder mit
„Hallo, ich bin Lumo!“ und „Wir entdecken es zusammen.“. Der ausführliche
Elterntext ist aufklappbar. Die Elternschaltfläche, Mikrofon- und
Stimmeneinstellungen sowie die sichtbaren Angaben zur Online-Hilfe bleiben
erhalten. Die vorhandene Originalfigur mit violettem Hoodie und gelbem Stern
und ihr 2D-Rig wurden dabei beibehalten.

## Audio-Vertrag und Lebenszyklus

In [LumoVoice](../../lib/core/lumo_voice.dart) bezeichnet
`playbackRequestRevision` den Auftrag, dessen native Wiedergabe tatsächlich
gestartet ist. Eine später gestartete Vorbereitung erhält dadurch nicht die
laufende Audiohüllkurve eines vorherigen Auftrags.

`speakAndWaitCompleted` liefert erst dann `true`, wenn jedes Segment desselben
Auftrags erfolgreich abgeschlossen wurde und Auftrag, Sprachgeneration und
Aktivierung weiterhin gültig sind. Native Abschlussereignisse erfüllen den
Abschlussnachweis; Stopp, Fehler, Zeitüberschreitung oder Abbruch erfüllen ihn
nicht. Die bestehenden `Future<void>`-Aufrufe bleiben verfügbar.

Im [Gesprächscontroller](../../lib/core/lumo_conversation_controller.dart)
prüft `speakCompleted` zusätzlich Gesprächsgeneration, Äußerung, Audio-Besitz,
Kontextrevision und Lernidentität. Der Lernkontext meldet keinen vollständigen
Abschluss nach einem bloßen Zwischensegment. Der
[Agent](../../lib/features/agent/lumo_agent_content.dart) verwendet diesen
auftragsbezogenen Rückgabewert für seinen bestehenden Freisprechablauf.

Der Freisprechmodus bleibt ausdrücklich aktiv einzuschalten. Ein einzelner
Mikrofontipp bleibt eine einzelne Aufnahme. Das Öffnen der Ansicht aktiviert
das Mikrofon nicht. Stopp, Profilwechsel, deaktivierte Stimme und eine
unvollständige Antwort dürfen es nicht selbsttätig wieder öffnen.

Die Integrationsleitung hat diesen geprüften Audio- und Modellstand unter
`ed442ae1c884c3271743b6a8efab93e2e1521c5c` gesichert. Die danach ausgeführte
Headeränderung verändert keine Audioentscheidung und keine Berechtigung.

## Kindgerechter Header und ehrliche Online-Anzeige

| Zustand | Sichtbarer Text |
| --- | --- |
| Online-Hilfe deaktiviert | Lumo hilft lokal |
| Online-Hilfe erlaubt, noch keine bestätigte Online-Antwort | Online-Hilfe erlaubt |
| Tatsächlich bestätigte Online-Antwort | Antwort mit Online-Hilfe |

Die Elternfreigabe allein wird nicht als erfolgreicher Online-Aufruf angezeigt.
Tests prüfen auch einen fehlgeschlagenen Proxy-Aufruf mit lokaler Antwort.
Die kurzen Angaben bleiben sichtbar, während „Hinweise für Eltern“ den
ausführlicheren Text zugänglich macht. Dort wird unter anderem erklärt, dass
Antworten Fehler enthalten können und sich Online-Hilfe, Stimme und Mikrofon
über „Eltern“ steuern lassen.

Die vorhandene Elternnavigation wird weiterhin ausgelöst. Ihre Touchfläche
wurde auf mindestens 48 × 48 logische Pixel geprüft. Die drei Layoutgrößen
280 × 700 mit 1,6-facher Textskalierung, 360 × 800 und 967 × 805 wurden mit
eingeklappten und geöffneten Elternhinweisen geprüft.

## Prüfungen und Nachweise

| Prüfung | Ergebnis | Beleg |
| --- | --- | --- |
| Gemeinsame Sprachsuite, zwölf Testdateien | 96 Tests bestanden | [Sprachprotokoll](evidence/audio-completion-regression.log) |
| Sprach-/Ownership-Analyse | Keine Fehler oder Warnungen; vier vorhandene Stilhinweise | [Analyseprotokoll](evidence/audio-completion-analyze.log) |
| Abschließende Header-, Capture-, Animations- und Lifecycle-Suite, fünf Testdateien | 20 Tests bestanden | [UI- und Lifecycle-Protokoll](evidence/baby-header-final.log) |
| Header und beide geänderten UI-Testdateien | Keine Fehler oder Warnungen; drei vorhandene Klammer-Stilhinweise | [Header-Analyse](evidence/baby-header-analyze.log) |

Die 20 abschließenden Tests überschneiden sich mit der Sprachsuite und sind
keine zusätzlichen 20 unabhängigen Sprachtests.

Der [Ownership-/Completion-Test](../../test/lumo_conversation_playback_ownership_test.dart)
enthält elf Fälle, unter anderem verzögerten nativen Start, fremden Abschluss
während der Vorbereitung, Pause-/Fortsetzungsfehler, mehrere Segmente, Fehler
im späteren Segment, Stopp, Profilwechsel und Stummschalten.

Der [Halbduplex-Widgettest](../../test/lumo_agent_half_duplex_completion_test.dart)
prüft fünf getrennt aufgebaute Gespräche innerhalb derselben Testuhr:
vollständiger eigener Erfolg, Fehler im zweiten Segment, Stopp, Profilwechsel
und ein einzelner Mikrofontipp ohne Freisprechfreigabe. Er kontrolliert auch,
dass im simulierten nativen Ablauf Wiedergabe und Mikrofon nicht überlappen.

Die abschließende kombinierte Suite wurde mit dem von der Integrationsleitung
bereitgestellten SDK unter `/tmp/lumo-nextgen-flutter-sdk`,
`PUB_CACHE=/tmp/lumo-nextgen-pub-cache`, `CI=true`,
`FLUTTER_SUPPRESS_ANALYTICS=true` und `--no-version-check test --no-pub`
ausgeführt. Geprüfte Dateien:

```text
test/design/lumo_agent_hologlass_layout_test.dart
test/design/lumo_refresh_baby_capture_test.dart
test/lumo_animated_fox_motion_test.dart
test/lumo_agent_half_duplex_completion_test.dart
test/lumo_conversation_owner_lifecycle_test.dart
```

## Echte Flutter-Aufnahmen

Die folgenden Bilder wurden aus dem tatsächlichen Widgetbaum gerastert und
einzeln visuell geprüft. Sie wurden weder generiert noch nachbearbeitet.

| Aufnahme | Logische Größe | PNG-Größe | SHA-256 |
| --- | --- | --- | --- |
| [Telefon](evidence/baby-phone.png) | 412 × 915 | 824 × 1830 | `df0b2a0f932ea1657f16f80621bc81ee315c5866cb4c9108dc808da56794a153` |
| [Fold](evidence/baby-fold.png) | 967 × 805 | 1934 × 1610 | `72f9ac1620da338b92d1d019e34cbeaff01dd437f024d4227dd1aa90a7db4eee` |

Die Capture-Fixture lädt die echten Nunito- und Material-Schriften. Für die
Linux-Aufnahmen wird außerdem der vorhandene Noto-Color-Emoji-Systemfont als
expliziter Text-Fallback gesetzt. Damit erscheinen die bestehenden
Themen-Emojis in dieser headless Testumgebung korrekt. Diese Einstellung gilt
nur für die Aufnahme und bündelt keine zusätzliche Schrift in der App.

Die Telefonaufnahme zeigt die passende Umordnung von Texteingabe und Senden
untereinander; weitere Inhalte bleiben durch Scrollen erreichbar. Die
Fold-Aufnahme zeigt die Eingabe nebeneinander und mehr Themenzugänge. In den
geprüften Headern, Elternzeilen und Eingabefeldern wurden keine Überläufe
festgestellt.

## Grenzen dieser Abnahme

Die Sprachtests verwenden kontrollierte native Method-/Event-Kanäle. Sie
belegen den geprüften Dart- und Widgetablauf, nicht die akustische Qualität
eines physischen Mikrofons oder Lautsprechers. Die Proxy-Statusfälle verwenden
kontrollierte Testantworten und sind kein Nachweis eines echten Online-Dienstes.

Die Bilder sind Flutter-Rasteraufnahmen, keine Galaxy-Z-Fold7- oder sonstigen
Android-Geräteaufnahmen. Diese Prüfung enthält keine Aussage über eine
gemessene Android-Bildrate. Baby Lumo besitzt in diesem Paket weiterhin sein
vorhandenes 2D-Rig; ein vollständiges 3D-Skelett wurde nicht erstellt oder
behauptet. APK-Bau, native Gerätetests und die übergreifende Integration werden
gesondert von der Integrationsleitung dokumentiert.
