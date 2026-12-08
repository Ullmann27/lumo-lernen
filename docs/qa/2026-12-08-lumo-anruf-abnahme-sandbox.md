# LUMO anrufen: Abnahme für Minutenstopp und adaptive Sachkundetafel

**Status:** Prüfvorgabe, kein bestandener Kauf- oder Sprachtest. Ausgangsstand `eb41ee8c44ac836af21f352bdfae7cdce4d7927d`. `internal/minutes.mjs` simuliert bislang nur ein 3.600-Sekunden-Paket. `src/callSandbox.js` arbeitet synthetisch; der Produktionsweg ist damit nicht belegt. Vorhandene Kaufpreise, Anrufoberfläche und Original-Fuchsstimme bleiben unverändert.

## A. Kauf und tatsächliches Ende

Voraussetzungen: autorisierte Testumgebung, Eltern-Testkonto, exakte Play-Paket- und Produktzuordnung. Eine separat signierte APK mit anderem Paketnamen ist dafür kein Nachweis. Nur bestätigte Testzahlungsmittel eines eingetragenen Play-Lizenztesters; keine echte Abbuchung und kein Store-Release. Für Sprachmaterial nur feste synthetische oder ausdrücklich freigegebene Erwachsenendaten. Keine Tokens, Klardaten oder Gesprächsinhalte im Prüfprotokoll.

| Fall | Zwingender Nachweis |
| --- | --- |
| 30 und 60 Minuten, separat | Genau 1.800 bzw. 3.600 Sekunden erst nach verifiziertem Abschluss; wiederholtes Ereignis oder Neustart bucht nichts zusätzlich. |
| Ausstehend, abgelehnt, abgebrochen | Guthaben unverändert; eine verspätete Bestätigung bucht genau einmal. |
| Erneute Anmeldung / Rückerstattung | Guthaben desselben verifizierten Testkontos bleibt korrekt; Korrektur nachvollziehbar und einmalig. |
| Fünf Sekunden Rest, LUMO spricht | Das Serverkonto endet bei null; Provider-Mediensitzung, Aufnahme und gepufferte Wiedergabe enden. Eine neue Nachricht auf der beendeten Sitzung erzeugt keine Antwort. |
| Fünf Sekunden Rest, App im Hintergrund | Der Server beendet dieselbe Sitzung auch ohne laufenden Frontend-Timer. Bei Rückkehr kein alter Audiopuffer und keine automatische Fortsetzung. |
| „Stopp, warte“ bei Guthaben | Nur die aktuelle Ausgabe wird gestoppt; der Anruf bleibt bewusst aktiv. Dies ist kein Nachweis des Zeitablaufs. |

Für eine WebRTC-Variante mit OpenAI: Provider-Anrufkennung serverseitig aus dem dokumentierten Antwortheader verwalten; tatsächliches Hangup prüfen, nicht bloß eine Antwort abbrechen oder den Kontrollsocket schließen. Bei getrennten KI-/Sprachstreams beide serverseitig beenden, zusätzlich Client-Aufnahme und Wiedergabe stoppen. Beobachtete Verzögerung bis Stille getrennt von abgerechneten Sekunden dokumentieren. Unabhängig davon ist die freigegebene Original-Fuchsstimme hörbar nachzuweisen. Sie ist nicht durch eine Standardstimme oder neue Stimmkopie ersetzbar.

Quellen: [Play Billing testen](https://developer.android.com/google/play/billing/test), [OpenAI WebRTC Serversteuerung](https://developers.openai.com/api/docs/guides/realtime-server-controls), [Hangup](https://developers.openai.com/api/reference/resources/realtime/subresources/calls/methods/hangup).

## B. Sachkunde: Eine Frage, mehrere nachvollziehbare Tafelzustände

1. „Wie wächst eine Pflanze?“ LUMO zeigt Samen, erste Wurzel, Spross und Blätter Schritt für Schritt, erklärt kindgerecht und bittet um eine Beobachtung.
2. „Und bei der Kastanie?“ LUMO fragt, ob Maroni oder Rosskastanie zum Basteln gemeint ist. Zwei getrennte Antwortoptionen mit passenden Beschriftungen bzw. Offline-Zeichnungen; bei einer Korrektur wechselt die Tafel. Kein Ess- oder Sammelrat.
3. „Tragen alle Bäume Früchte?“ LUMO zeigt Apfel (Frucht mit Samen) und Kiefernzapfen (Samen am Zapfen, keine Frucht im botanischen Sinn). Es reagiert passend darauf, welches Bild gewählt wurde.
4. „Geh zurück zum Samen.“ Das vorangegangene Diagramm mit seinem Fortschritt wird wieder sichtbar. Ohne Netz bleibt es bedienbar, ohne beliebige Websuche oder neue Videodatei.

Beleg: getrennte Tafelzustände als Screenshots plus ein kurzer synchroner Testmitschnitt mit synthetischen Eingaben. Zusätzlich denselben Fall mit nicht verfügbarem Bild prüfen. Für optionale Medien nachvollziehbare Herkunft, Lizenz und Bearbeitungsvermerk speichern: [Rosskastanie, Ֆլորա Վարդանյան, CC BY 4.0](https://commons.wikimedia.org/wiki/File:Aesculus_hippocastanum_fruit_in_capsule_in_Armenia.jpg), [Edelkastanie, Schlafzeilen, CC0](https://commons.wikimedia.org/wiki/File:Frucht_der_Esskastanie_mit_H%C3%BClle_und_Blatt.jpg). Kein Bild wurde importiert. Für die Beispiele: [österreichischer Volksschullehrplan](https://ris.bka.gv.at/NormDokument.wxe?Abfrage=Bundesnormen&Anlage=1&Artikel=&Gesetzesnummer=10009275&Paragraf=&Uebergangsrecht=), [Keimung](https://extension.wvu.edu/lawn-gardening-pests/news/2021/02/01/germinating-seeds), [Kiefernzapfen und Nadelbäume](https://www.arboretum.purdue.edu/explorer/definitions/conifer/).
