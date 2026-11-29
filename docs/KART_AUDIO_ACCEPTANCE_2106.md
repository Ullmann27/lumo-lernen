# LUMO Kart: Abnahme der Audio-Testversion 0.15.23+2106

## Ergebnis und installierbarer Kandidat

Die signierte ARM64-Test-APK enthält 24 eigene Motor-/Last-Klangprofile, geschwindigkeits- und drehzahlabhängige Gangwechsel sowie fünf vollständige CC0-Musikstücke. Der [Hostlauf 46292922004](https://github.com/Ullmann27/lumo-lernen/actions/runs/46292922004) ist im zweiten Versuch **completed / success**. Neun Jobs sind erfolgreich; die öffentliche Veröffentlichung ist wegen `publish: false` übersprungen.

[Originales Download-ZIP mit der APK](https://github.com/Ullmann27/lumo-lernen/actions/runs/46292922004/artifacts/15323303135). Die ZIP-Datei entpacken und die enthaltene `Lumo-Lernen-Test-0.15.23-2106.apk` verwenden. Der große APK-Download wird über das originale GitHub-Artefakt bereitgestellt.

| Identität | Nachgewiesener Wert |
| --- | --- |
| Build-Quellstand Flutter | `26251284f14943ff6741ab3f7af9ef27f03e3811` |
| Eingebetteter Godot-Quellstand | `b28667005e1db285c69b4142565b11c23b86ad12` |
| Engine | Godot 4.6.3 |
| Version | `0.15.23+2106` |
| Paket | `dev.ullmann.lumo.lumo_lernen.coachpreview` |
| ARM64-APK | 727.915.690 Bytes |
| APK-SHA-256 | `52e804b92db0a8a1e6103d49094f2395e9380013730352120967936220efcc44` |
| Zertifikat-SHA-256 | `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702` |
| Originales Download-ZIP | 732.657.606 Bytes |
| ZIP-SHA-256 | `0ddfb92b24aa4e5d03544fe5b56a77e4df08e99e6f38c5497f906a398403fa1b` |
| Eingebettetes PCK | 468.677.260 Bytes |
| PCK-SHA-256 | `c8c18ecb3f6c60d413ee2152d2698f58129eada6a4161ebd77c3e5c1e695b52b` |

Die tatsächlich installierte Emulator-APK ist x86_64. Ihr SHA-256 lautet `05ba683529aa31c809761928c8a297357a3a6e44394b985af0b9cd3475822116`; sie enthält nach dem unabhängigen Paketvergleich **dasselbe PCK** und verwendet dasselbe Signaturzertifikat. Diese Paketidentität ersetzt keinen physischen ARM64-Gerätetest.

## Inhalt der Audioänderung

Jedes der 24 Fahrzeuge hat ein eigenes bearbeitetes Motor-/Last-Samplepaar; insgesamt sind einschließlich der beiden Schaltklänge 50 WAV-Dateien eingebunden. Die Klangprofile entstehen aus dokumentierten freien Aufnahmen und Klangschichten, nicht aus 24 getrennt aufgenommenen realen Automodellen. Gaslast, Bremsen, Beschleunigung, Boost, Hochschalten und Herunterschalten beeinflussen das Klangverhalten. Die Ganganzeige übernimmt denselben Gangzustand wie die Motorstimme. Die drei Elektroprofile verwenden ihr eigenes einstufiges Antriebsverhalten. Motor- und Auspuffausstattung sowie die räumliche Wiedergabe naher Gegner bleiben berücksichtigt.

| Bereich | Komposition von MintoDog | Quelltempo |
| --- | --- | --- |
| Kart-Hauptmenü und Garage | Sunny City | 120 BPM |
| Küsten-, Wolken- und ähnliche Strecken | Cool Highway [Remake] | 140 BPM |
| Wald- und Dschungelstrecken | Joyful Jungle | 140 BPM |
| Berg-, Vulkan- und Wüstenstrecken | Hot Roadway [Remake] | 160 BPM |
| Neon-, Weltraum- und Laborstrecken | Pure Raceway | 160 BPM |

Die BPM-Werte stammen aus den Originaldateinamen. Alle 18 Rennstrecken und drei Parcours sind zugeordnet. Die Musik ist offline eingebunden, ihre Lautheit abgestimmt; bei gleichem Thema läuft die Phrase weiter. Pause, Stummschalten, Lautstärkeregler und Überblendungen sind geprüft. Die ausführlichen Quellen, CC0-Hinweise, Bearbeitungsschritte, Prüfsummen und Streckenzuordnungen stehen im [nativen Audiobericht](https://github.com/Ullmann27/lumo-godot/blob/6c500991b13e0da993d1d496102a9cf1e46aeb92/docs/KART_AUDIO_REFRESH_20261129.md) und den zugehörigen Asset-Manifests.

## Prüfungen am tatsächlichen APK-PCK

Der erfolgreiche APK-Bau prüft das aus der tatsächlichen ARM64-APK extrahierte PCK, zusätzlich zum nativen Audio-Prüfprojekt:

- 302 Motorprüfungen.
- 228 Musikprüfungen einschließlich aller 18 Strecken und drei Parcours.
- Werkstattprüfung für acht Motor- und acht Auspuffvarianten.
- 80 tatsächliche PCM-Loop-Layer bei drei Tonhöhen: 240 Läufe, 65.929.216 nativ gemischte Ausgabeframes, 720 beobachtete Schleifenwechsel und 82.184 Prüfungen ohne Fehler.

Der native Test bindet 152 Produktionsdateien und verlangt unveränderte Quell- und Importdaten. Seine normalen und exportierten PCK-Läufe sowie sieben Python-Assetprüfungen bestehen. Die vollständige Flutter-Suite des Hostlaufs meldet **4.272 bestandene und 193 übersprungene Tests**. Fokus-, JVM-, World-, Controls- und Core-Memory-Jobs bestehen ebenfalls.

## Tatsächliche Android-Belege

[Originales Android-Artefakt 15325546502](https://github.com/Ullmann27/lumo-lernen/actions/runs/46292922004/artifacts/15325546502): 367.147.914 Bytes, veröffentlichter ZIP-SHA-256 `22a278297c01bc3d376c46489fc7dad040184bbda435a15f84e8649df95647ff`.

Die ursprüngliche Android-Tour aus Versuch 1 ist erfolgreich und wurde für Versuch 2 übernommen. Die archivierten Original-JSONs stammen aus diesem Artefakt; bei der gezielten Entnahme wurden ZIP-CRC und einzelne Dateiprüfsummen geprüft. Der vollständige 367-MB-ZIP-Digest wird als GitHub-Artefaktmetadatum ausgewiesen und wurde nicht nochmals lokal über das gesamte ZIP berechnet.

| Prüfung | Beobachteter Abschluss |
| --- | --- |
| Haupttour | **23/23 Schritte PASS**, keine fatalen Abstürze im Protokoll |
| Kart-Rennstart | Sonnenhafen, Countdown beendet, Rennuhr läuft und HUD sichtbar |
| Beschleunigen | 91,21 m nativer Fahrfortschritt in der ersten Probe |
| Pause und Rückkehr | Rennzustand in Pause eingefroren; Hauptmenü, Garage, Werkstatt und Flutter-Rückkehr geprüft |
| Native Startpfade | **8/8 Pflichtszenen PASS**: Run, Quiz, Memory, Schach, Kart, Karten, Welt und Sternenjagd; UI-Aufruf und lebender nativer Prozess |
| Datensicherung | **8/8 Schritte PASS**, echter Android-Dateidialog, Prozessende, Wiederherstellung und zehn byteidentische native Dateien |
| Update | Installation von 2082 auf 2106; **PASS, offline: true** |
| Rennprobe nach Update | 146,80 m Fahrfortschritt, Pause und Rückkehr erneut geprüft |
| Elternkennzahlen | **6/6 Schritte / Probe PASS**; der unten genannte innere Zählerunterschied bleibt dokumentiert |

Sicherungs- und Updateproben verwenden künstliche Testprofile. Die Probe misst keine physischen GPU-Frametimes oder 60 FPS und gibt keinen physischen Höreindruck wieder. Ein vollständig abgeschlossenes Zwei-Runden-Rennen einschließlich Belohnung gehört ausdrücklich nicht zum hier behaupteten Android-Nachweis.

## Erster Racing-Abschluss und einmalige gezielte Wiederholung

Im ursprünglichen [Racing-Job 141441753174](https://github.com/Ullmann27/lumo-lernen/actions/runs/46292922004/job/141441753174) bestanden alle 28 Fahrprüfungen. Anschließend meldete Godot zwei beim Prozessende noch belegte Ressourcen; der strenge Runner wies diesen Abschluss zurück. Der erste Gesamtversuch bleibt deshalb als fehlgeschlagen erhalten.

Nach Ende der erfolgreichen Android-Tour wurde ausschließlich dieser Job einmal gezielt wiederholt. [Job 141460376811](https://github.com/Ullmann27/lumo-lernen/actions/runs/46292922004/job/141460376811) prüft erneut den unveränderten nativen Pin b286 und besteht:

```text
2026-11-29T19:19:12.6272948Z [KartRivalAI] PASS 28 checks on 2 tracks x 3 levels
```

Der abgeschlossene Retry enthält keine ObjectDB-Leckmeldung, keinen Ressourcen-in-use-Fehler, keinen Scriptfehler und keinen ProbeRunner-Fehler. Das [neue Racing-Artefakt 15325960893](https://github.com/Ullmann27/lumo-lernen/actions/runs/46292922004/artifacts/15325960893) hat 29.164 Bytes und SHA-256 `ac536a1c9b7a544f6cff648348b8b7cbd940b3ce55fc378fb18a9e5b28cc9d67`.

Die Identität der beiden ursprünglichen Ressourcen ist damit nicht geklärt; ein Produktionsfix für diese Meldung wird nicht behauptet. APK- und Android-Artefakte behalten beim Retry ihre ursprünglichen IDs, Größen und Digests.

Zusätzlich gibt es den ausdrücklich getrennten, reinen Testcommit [331423a8](https://github.com/Ullmann27/lumo-godot/commit/331423a8c06a6a9961d552e60c7ce47bf4d1af38): Er ergänzt nach jedem Rennen vorhandene beobachtende Freigabehelfer. Alle 28 Fahrprüfungen bleiben erhalten, sieben Freigabeprüfungen kommen hinzu. [Lauf 46295685590](https://github.com/Ullmann27/lumo-lernen/actions/runs/46295685590) besteht **35 Prüfungen**, beobachtet die tatsächliche Freigabe von 50 Playbacks und endet ohne Warnung oder Fehler. Dieser Commit verändert keine Produktionsdatei der gebauten APK.

## Nachgelagerter nativer Prüfstand

Der Review-Head `6c500991b13e0da993d1d496102a9cf1e46aeb92` enthält zusätzlich zu b286 ausschließlich den Rivalentest, CI-Korrekturen und Dokumentation/Originalbelege. Der APK-Laufzeitpin bleibt b286.

Der Stage2-Guard akzeptiert nur eine einzelne automatisch erzeugte UID im exakt gebundenen Learning-Actor-Sidecar. HEAD-Blob-Identitäten und ungefilterte Actor-Arbeitsbytes werden geprüft; sämtliche sonstigen getrackten Änderungen scheitern weiterhin. Vollständige Diffs vor und nach dem Guard werden archiviert. Der tatsächliche finale Workflow-Blob lautet `14105cdec1ac03568b91ecde01d16cc7ffbc2086`. Die zwei Zeilen Unterschied zur veröffentlichten Zwischenfassung f205 sind in 6c500 berichtigt.

Nur die beiden zuvor bei 240 Sekunden abgebrochenen Modellimporte erhielten 480 Sekunden; ihre eigentlichen Prüfungen blieben erhalten. Die endgültigen nativen Workflow-Ergebnisse sind im folgenden Nachweisabschnitt nach Head und tatsächlichem Checkout getrennt aufgeführt.

## Endgültige native Workflow-Ergebnisse

Alle fünf folgenden Workflows für den Review-Head `6c500991b13e0da993d1d496102a9cf1e46aeb92` sind erfolgreich:

| Workflow | Lauf | Abschluss |
| --- | --- | --- |
| Aufgenommene Motoren und Rennmusik, Push | [46299284061](https://github.com/Ullmann27/lumo-godot/actions/runs/46299284061) | SUCCESS |
| Aufgenommene Motoren und Rennmusik, PR | [46299288536](https://github.com/Ullmann27/lumo-godot/actions/runs/46299288536) | SUCCESS |
| Sonnenhafen-Stuntintegration | [46299288545](https://github.com/Ullmann27/lumo-godot/actions/runs/46299288545) | SUCCESS |
| Native Lebenszyklen und Bauwelt | [46299288534](https://github.com/Ullmann27/lumo-godot/actions/runs/46299288534) | SUCCESS, beide Matrixjobs |
| Stage2, vollständige Szenen- und Quellprüfung | [46299288487](https://github.com/Ullmann27/lumo-godot/actions/runs/46299288487) | SUCCESS |

Der Audio-Push prüft tatsächlich 6c500. Der Audio-PR-Lauf verwendet GitHubs Merge-Commit `25b23e63d8c50a5ef477d225f0e497e6604701fe`; beide Läufe binden dieselben 152 Produktionsdateien und bestehen ihre nativen und gepackten Audiogates. Ihre kleinen Audio-Prüfprojekt-PCKs haben jeweils 15.269.760 Bytes, aber unterschiedliche Prüfsummen: Push `1391e629e7181bcbd3fa38735a7a515bee1126a242e5d49118b10bf2df72fbac`, PR `bd902d19771cc43ddf1dd00bb85e32c8192a34ffc1244a8f9f3d4dfb784926f4`. Eine Bytegleichheit dieser beiden Prüf-PCKs oder eine Gleichheit mit dem vollständigen APK-PCK wird nicht behauptet.

Die Originalimporte der finalen Stunt- und Lifecycle-Jobs bestätigen das tatsächliche 480-Sekunden-Limit; sie benötigten 198 Sekunden für Stunt sowie 187 und 221 Sekunden für die beiden Lifecycle-Matrixjobs. Die nachfolgenden eigentlichen Prüfungen bestehen ebenfalls. Artefaktgrößen, lokal geprüfte ZIP-Hashes, Originalmarker und bekannte Softwaregrafik-/Review-Projekt-Warnungen stehen in `docs/evidence/kart-audio-2106/native-final/verified-summary.json`.

Der finale Stage2-Lauf prüft tatsächlich 6c500 und besteht auch die vollständige positive Prüfung mit dem echten Actor. Das [Originalartefakt 15326024406](https://github.com/Ullmann27/lumo-godot/actions/runs/46299288487/artifacts/15326024406) hat 54.618.468 Bytes und wurde vollständig lokal gegen SHA-256 `dbc75ee672a63d002543dfeaad1e1317303aecf1eeccd51afd34c9d0e3ec5799` geprüft. Die fünf unveränderten Original-Guarddateien und ihr Hashmanifest sind unter `docs/evidence/kart-audio-2106/native-final/stage2/` archiviert.

Der Vorher-Diff enthält ausschließlich die einzelne UID-Zeile im gebundenen Actor-Sidecar. Danach ist der getrackte Diff **0 Bytes** groß; alle **258 ungetrackten Einträge sind unverändert erhalten**. Die erneut eingelesenen Sidecarbytes haben SHA-256 `b65cc6c7fd1ae782c4cf3e0e49106734c4656a6fb6a0974eb6f9bea95ebe73d6`. Damit liegt zusätzlich zu den 19 gezielten lokalen Fällen jetzt der tatsächliche vollständige CI-Positivnachweis vor.

## Dokumentierte Nebenbefunde und gesperrter Vorgänger

- Die Elternprobe meldet PASS, ihr innerer Erwartungswert lautet jedoch Hilfe/selbstständig 1/5 gegenüber tatsächlich gespeichert 2/4; `hint_reached` ist false. Anzeige und Neustart zeigen konsistent sechs Antworten, vier ohne Hilfe. Eine exakte Erfüllung der ursprünglichen Hilfsnutzungs-Erwartung wird nicht behauptet.
- Der erfolgreiche Core-Memory-Job enthält nach den HoloLesson-Prüfungen eine nicht blockierende ObjectDB-Warnung. Der gesamte breite Testbestand wird deshalb nicht pauschal als warnungsfrei bezeichnet.
- Kandidat **2105 ist gesperrt**: Sein Android-Rennen scheiterte an einem tatsächlich nachgewiesenen PCM-Schleifenendpunkt außerhalb der gespeicherten Frames. b286 korrigiert den Endpunkt in Laufzeitkopien, allen 50 Importdateien und der Sample-Pipeline. Der neue Loop-Test und die erfolgreiche 2106-Android-Fahrt belegen den korrigierten Stand. Die alte 2105-APK ist keine Lieferung.

Die vorliegende Dokumentation und ihre Belege sind nachgelagert; sie verändern weder Build-Aufträge, Version, APK-Inhalt noch die tatsächlichen Build-Quellstände.
