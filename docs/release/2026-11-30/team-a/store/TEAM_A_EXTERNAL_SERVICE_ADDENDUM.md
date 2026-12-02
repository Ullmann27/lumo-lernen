# Team A — Ergänzung zu Datenflüssen, Store-Angaben und Datenschutz

**Stand:** 30. November 2026. **Integrierter Produktfreeze:** `f4e5fa752a4d7b5a203338e17d4aed5c56003ce7`, Tree `062d96219625317f54464036ee1ac578948e3b73`. **Unveränderte Team-B-Übergabe:** `58759111f3c3d7d4f4cb1e3d3406f8977623a496`.

Dieser Vermerk beruht auf lesendem Vergleich der exakten Git-Quellen und Dokumente. Die Arbeitskopie stimmt bei allen 36 in `integrated-source-hashes.json` erfassten Dateien mit dem Freeze überein: 14 Policy-/Transport-/Verbrauchs-/UI-Dateien, vier beibehaltene Quelldateien als Voraussetzungen und 18 gezielte Testdateien. Die B-Originaldokumente sind in `team-b-original-manifest.json` gebunden; ihre früheren 13 unterstützenden Quellhashes stimmen vollständig mit dem B-Übergabecommit überein.

**Prüfstatus:** Die fünf bereits ausgeführten reinen Dart-Proben für Assertions, Product, Profile und eine unwirksame zusätzliche Define-Variable verwenden exakt dieselben Policybytes wie dieser Freeze. Der SHA-256 der Policy beträgt `f58e64bf8d5e7dcc42c608005e2475fab864bd18f6e6d62d686d6d01f41fe3ee`. Die vollständige gemeinsame Flutter-Prüfung wurde von Root separat gestartet; ihr Ergebnis liegt diesem Vermerk noch nicht zugrunde. Die vorherigen Agentenversuche ergaben keinen erfolgreichen Flutterabschluss. Kein APK-/AAB-, Geräte-, Netzwerkmitschnitt-, Store- oder rechtlicher Gesamtfreigabestatus wird daraus abgeleitet. Es wurde nichts veröffentlicht oder eingereicht.

## Ergebnis und Geltungsbereich

Für die untersuchten Chat-, Aufgaben- und alternativen Sprachwege ersetzt der Team-A-Kandidat die bisherige, vom Nutzer veränderbare Freigabe durch eine feste geschlossene Richtlinie. Gespeicherte Einstellungen, ein konfigurierter Server, ein Autorisierungstoken oder die Android-Verteilung `family` können diese Richtlinie nicht öffnen. Die Lernoberfläche verwendet die vorhandenen lokalen Hilfen. Dieser Befund betrifft genau die unten genannten Wege und ist keine Aussage, dass die gesamte App offline arbeitet oder keine Daten erhebt.

Die folgenden Ergänzungen überlagern die bezeichneten Aussagen im unveränderten Team-B-Paket. Die Originaldateien und ihre damaligen Prüfnachweise bleiben erhalten. Sie werden nicht nachträglich so umgeschrieben, als hätte Team B bereits den Team-A-Kandidaten getestet. Die neuen Dateihashes sind getrennte Integrationsbelege; sie belegen Bytes und keine vollständige Laufzeit- oder Storefreigabe.

## 1. Ergänzung des Datenflussregisters

| Bezug im B-Register | Stand mit fester Kandidatenrichtlinie | Was weiterhin offen oder unverändert bleibt |
| --- | --- | --- |
| D04, Spracheingabe → möglicher Online-Chat | Ein Transkript kann die gesperrten Chat-/Aufgabenwege nicht durch eine alte KI-Freigabe wieder öffnen. Das Gate liegt beim tatsächlichen Transport und nicht nur im Mikrofonbildschirm. | Die Mikrofonaufnahme, der Android-Systemdienst und MLKit werden dadurch nicht auditiert. Die separate native Mikrofonprüfung ist mit eigenem Beleg zuzuordnen. Kein pauschales „Audio verlässt nie das Gerät“. |
| D06, lokale Stimme | Mitgelieferte Clips und der vorhandene lokale Lumo-Frei-Weg bleiben. Die Kandidatensperre betrifft den alternativen externen Syntheseweg. | Vorhandensein des lokalen Modells im endgültigen Paket, Lizenzannahme und echte Audiowiedergabe benötigen ihre eigenen Nachweise. |
| D07, Online-Chat | Im Kandidaten gesperrt. `ask` liefert eine lokale Antwortquelle; `isConfigured` meldet keine freigegebene externe Konfiguration. Auch Warmup, Health und Eltern-Testantwort dürfen keinen HTTP-Client für einen Anbieter erzeugen. Das gilt bei alten aktivierten Einstellungen, direkten Methodenaufrufen und benutzerdefinierten URLs. | Der historische Proxycode bleibt im Quellbestand. Frühere Anfragen oder bei älteren Versionen bereits entstandene Providerdaten werden dadurch nicht gelöscht. Die allgemeine Inhalts-/Namensfilterung bleibt zusätzliche Bestandslogik, ist aber keine Anbieterfreigabe. |
| D08, Online-Aufgaben | Im Kandidaten gesperrt. `fetchTaskBatch` und der nachgelagerte Tutorservice dürfen keine neue Anbieteranfrage auslösen. Bereits gespeicherte KI-Entwürfe dürfen weder in die Lernwarteschlange übernommen noch als nächste Aufgabe ausgewählt oder als verbraucht markiert werden. | Die vorhandenen Cachebytes werden bewusst erhalten. Gespeicherte Einstellungen und Entwürfe sind keine aktive Freigabe. Diese Änderung löscht keine historischen lokalen Inhalte und macht keine Aussage über Daten bei früheren Empfängern. |
| D09, Aufgabenbildhilfe | Unverändert lokaler Team-B-Weg ohne eigenen HTTP-Client. | Die vorausgesetzten B-Dateien müssen im endgültigen Paket erhalten bleiben. |
| D10, Lehrerbilder | Unverändert lokale Appassets im aktiven Lehrerbildpfad. | Die alte unbenutzte URL-Hilfsmethode ist keine aktive Anbieterfunktion. Kein neuer externer Bilddienst wird zugesagt. |
| D11, alternative Online-Stimme | Im Kandidaten gesperrt. Direkte Sulafat-Synthese und Sprachstatusprüfung enden vor HTTP. Der dynamische Voicepfad prüft die Richtlinie sogar vor dem Aufruf eines Eltern-Autorisierungscallbacks. Ein syntaktisch gültiges Token ändert daran nichts. | Kein Nachweis einer aktiven Gemini-Synthese, einer produktiven Elternprüfung oder einer Löschung historischer Providerdaten. Diese Sperre verändert nicht die Android-Mikrofonimplementierung. |
| D01/D02/D03/D05/D12/D13/D14 | Durch diese Richtlinie keine neue Freigabe und kein neues Löschversprechen. | Lokale Profile, Lernstände, Exporte, Scanner/MLKit, Updates, Mehrspieler und manuell geteilte Diagnoseinformationen behalten ihre getrennten Prüfpunkte. |

### Zusätzlicher lokaler Bestandsfall: KI-Aufgaben-Cache

`AiTaskCache` speichert Aufgabenentwürfe mit Prompt, Lösung, Antwortmöglichkeiten, Erklärung und Visualisierungsangabe sowie einem Verbrauchsmerkmal lokal in SharedPreferences. Der Schlüssel ordnet Kind/Fach und gegebenenfalls Klasse zu; ein weiterer Schlüssel enthält den bisherigen Generierungszeitpunkt. Der Kandidat liest diese Entwürfe über die normalen Lern-/Tutor-Verbrauchswege nicht zur Aufgabenauswahl ein. Die gespeicherten Werte werden nicht pauschal entfernt. Die Elternfreigaben bleiben ebenfalls als historische Einstellungen erhalten, besitzen aber keine Wirkung auf die feste Anbietersperre.

Der vorhandene Cache kennt keine allgemein nachgewiesene zeitgesteuerte Löschung. Seine Begrenzung auf 40 verbrauchte Historieneinträge wird beim Speichern einer neuen Charge angewendet und ist keine Löschfrist für sämtliche gespeicherten Entwürfe. Der Kandidat erzeugt gerade keine neuen externen Chargen. Vollreset, Exportkopien und bereits bei Dritten gespeicherte Daten müssen weiterhin getrennt betrachtet werden.

## 2. Konkrete Ergänzungen für STORE_FORMS

| B-Feld | Präziser Kandidatentext / Folge für die Vorbereitung |
| --- | --- |
| KI-Inhalte | „Externer Chat, externe Aufgabengenerierung und alternative externe Sprachsynthese sind in dieser Kandidatenfassung durch eine feste Richtlinie gesperrt. Elternschalter und übernommene Einstellungen können sie nicht aktivieren. Vorhandene lokale Übungen und Hilfen bleiben verfügbar.“ Den endgültigen Paket- und Laufzeitbeleg ergänzen. Daraus keine Aussage über sämtliche denkbaren KI-Funktionen oder eine endgültige IARC-Antwort ableiten. |
| Name / persönliche Informationen | Für D07/D08/D11 wird kein aktiver Empfänger aus einer bloß gespeicherten URL oder einem historischen Schalter abgeleitet. Lokale Profilangaben und mögliche Namen in LAN-/Geist-/Online-Spielwegen bleiben getrennt zu bewerten. |
| Nachrichten / sonstige nutzergenerierte Inhalte | Die bisherige Formulierung „Optionaler Proxychat sendet Text und Verlauf“ beschreibt den historischen Bestand. Für diesen Kandidaten lautet der technische Befund: „Die genannten externen KI-Transporte sind fest gesperrt; ihre Nutzdaten werden über diese Wege nicht übertragen.“ Ein appweites Nein darf daraus nicht vorweggenommen werden. |
| Audio | Die alternative TTS-Textübertragung ist gesperrt. Das ist keine zusätzliche Mikrofon-/Betriebssystemfreigabe. TTS-Text nicht mit einer hochgeladenen Mikrofonaufnahme gleichsetzen. |
| App-Aktivität | Alte KI-Aufgaben bleiben lokaler Bestand ohne Nutzung im Lern-/Tutorpfad. Lokale Lernversuche/Journal und gesonderte MLKit-Ereignisse behalten ihre bisherige Zuordnung. |
| Alle Daten bei Übertragung verschlüsselt | Ein nicht mehr erlaubter HTTPS-KI-Weg ist kein Beweis für die Verschlüsselung anderer Wege. LAN, Updates, Spielserver und SDKs bleiben gesondert zu prüfen. |
| Datenlöschung anforderbar | Die Sperre verhindert keine lokale Löschfunktion, führt aber selbst keine globale Löschung durch. Nicht behaupten, Provider- oder Exportdaten seien durch das Update entfernt worden. |
| Offene Grundlage „Cloud-/Mehrspielerwege“ | Den gemeinsamen Punkt aufteilen: Für D07/D08/D11 wurde technisch die Sperralternative implementiert; abschließende Quellen-/Test-/Paketbindung bleibt erforderlich. Mehrspieler und SDKs sind davon nicht erledigt. |

Die fachliche Grundlage der bereits dokumentierten Store- und Datenschutzanforderungen wird durch diesen technischen Vermerk nicht neu bewertet. Es wird kein Formular ausgefüllt oder abgesendet und kein pauschaler Data-Safety-Wert erteilt. Die öffentliche Datenschutzadresse, Supportadresse, Betreiberbestätigung, Rechtebelege und die übrigen Paketprüfungen bleiben eigene Aufgaben.

## 3. Fertige Textbausteine für den Datenschutzentwurf

Diese Bausteine ersetzen ausschließlich die bezeichneten, versionsabhängigen Aussagen nach Bindung an das tatsächlich auszuliefernde Paket. Die übrigen Abschnitte des B-Entwurfs einschließlich seiner offenen Kontaktdaten und getrennten Datenwege bleiben erhalten.

### Abschnitt 2: lokaler Bestand ergänzen

> Bei einer Aktualisierung können bereits gespeicherte KI-Aufgaben und frühere Einstellungen weiterhin auf dem Gerät vorhanden sein. Diese Fassung verwendet solche KI-Aufgaben nicht als Lernaufgaben und lädt über die gesperrten KI-Dienste keine neuen Aufgaben nach. Die gespeicherten Inhalte werden durch diese Sperre nicht automatisch gelöscht. Bereits exportierte Kopien oder Daten, die mit einer früheren Fassung an einen Empfänger gelangt sind, sind davon getrennt zu betrachten.

### Abschnitt 3: nachgelagerte Verwendung eines Transkripts präzisieren

> Ein erkanntes Transkript ist Text. In dieser Fassung sind die nachfolgend beschriebenen externen Chat-, Aufgaben- und alternativen Sprachdienste fest gesperrt. Eine vorhandene oder früher erteilte KI-Freigabe kann diese Dienste nicht aktivieren. Die Hinweise zur Mikrofonfunktion, zum Android-Systemdienst, zum Scanner und zu anderen ausdrücklich gewählten Zusatzfunktionen gelten unabhängig davon.

Dies ersetzt die bisherige Kandidatenunsicherheit über einen anschließenden Online-Chat, nicht die gesonderte Beschreibung oder Abnahme der eigentlichen Mikrofonfunktion.

### Abschnitt 4: Listeneintrag „Optionale Lern-KI“ ersetzen

> **Lokale Lernhilfe und gesperrte externe KI-Dienste:** Diese Fassung nutzt die eingebauten lokalen Übungen und Lernhilfen. Der externe Chat und die externe Aufgabengenerierung sind durch eine feste Richtlinie der App gesperrt. Sie lassen sich auch mit früher gespeicherten Einstellungen nicht einschalten. Die App sendet über diese beiden Wege keine Fragen, Chatverläufe oder Aufgabeninformationen an den dafür früher vorgesehenen Proxy oder KI-Anbieter. Auch Serverprüfungen und das Aufwecken dieser KI-Dienste sind gesperrt. Andere Verbindungen, beispielsweise ausdrücklich gewählte Sicherungs- oder Spielwege und Updates, werden getrennt beschrieben.

### Abschnitt 4: Listeneintrag „Alternative Online-Stimme“ ersetzen

> **Sprachausgabe:** Der gesonderte externe Sprachsyntheseweg ist in dieser Fassung fest gesperrt. Über ihn wird kein vorzulesender Text an den früher vorgesehenen Sprachproxy oder KI-Sprachdienst gesendet; auch dessen Statusabfrage ist gesperrt. Die mitgelieferten Sprachaufnahmen und der vorhandene lokale Lumo-Frei-Weg bleiben davon getrennt. Ihre tatsächliche Verfügbarkeit richtet sich nach dem installierten Paket und den angezeigten Modellbedingungen.

### Abschnitt 4: offene Empfängerangaben eingrenzen

> Die feste Sperre der genannten KI-Wege ist keine Aussage, dass die gesamte App ohne Netzwerkverbindungen arbeitet. Für andere tatsächlich nutzbare externe Funktionen sind Empfänger, Speicherfristen und weitere erforderliche Angaben weiterhin anhand der endgültigen Fassung zu bestimmen. Die Sperre löscht keine Daten, die mit früheren Appfassungen bereits an einen externen Empfänger gelangt sind.

### Abschnitt 7: Löschwirkung ergänzen

> Das Abschalten oder feste Sperren eines Dienstes ist keine automatische Löschung seiner früher lokal gespeicherten Inhalte oder von Daten beim damaligen Empfänger. Ein lokaler Reset und die Löschung bereits exportierter oder extern gespeicherter Daten sind getrennte Vorgänge.

## 4. Eltern- und Prüferinformation

Zusatz für die Elterninformation:

> Diese Fassung stellt lokale Lernhilfen bereit. Externer Chat, externe KI-Aufgaben und die alternative Online-Stimme sind fest gesperrt. Auch frühere Freigaben können diese Dienste nicht einschalten. Mikrofon, Scanner, Sicherung und Spielverbindungen haben weiterhin ihre eigenen Einstellungen und Hinweise.

Zusatz für die englische Prüferinformation:

> This candidate uses the existing local learning aids. External chat, external task generation and the alternate online speech service are disabled by a fixed application policy. Parent settings, restored preferences and stored authorization data cannot enable those routes. Their health, warmup and speech-status requests are disabled as well. Previously stored AI task drafts are retained on the device but are not used by the learning and tutor task-selection paths. This statement does not cover microphone operating-system services, scanner SDK diagnostics, exports, updates or multiplayer networking; those remain separate review items.

Der Prüfer benötigt für diese gesperrten Dienste keine erfundenen Testzugangsdaten und keinen produktiven Anbieterzugang. Die negative Prüfung muss alte aktivierte Einstellungen, direkte Methodenaufrufe und vorhandene gültige KI-Drafts einschließen. Ein frischer Standardstart allein genügt nicht.

## 5. Nachweise richtig fortschreiben

Die unveränderte B-Datei `final_source_hashes.json` enthält 13 Quelldateien. Alle 13 Größen und SHA-256-Werte wurden erneut gegen den übergebenen B-Commit `58759111f3c3d7d4f4cb1e3d3406f8977623a496` gelesen und stimmen überein. Nach der Team-A-Integration müssen unter anderem Proxy und Lernscreen andere Bytes besitzen. Das macht die alte B-Prüfquittung nicht rückwirkend falsch; sie bleibt ein Beleg ihres eigenen Quellstands.

Eine neue Hashdatei bindet deshalb die integrierten Policy-, Transport-, Cache-Verbrauchs- und UI-Dateien sowie die unveränderten vorausgesetzten lokalen Bildwege getrennt. Kein Originalhash wird überschrieben, um einen alten Validator für neue Quellen künstlich grün zu machen. Der neue Vermerk unterscheidet implementierte Quellgrenzen, tatsächlich ausgeführte Tests und noch fehlende Paket-/Gerätebelege.

Die Loopback-Testzone ist keine veröffentlichte Onlinefunktion: Sie akzeptiert nur wörtliche lokale IP-Adressen über HTTP, benötigt Assertions und weist Product-/Profile-Modi ab. Transporttests verhindern zusätzlich automatische Redirects und konfigurierte Proxys. Der gewöhnliche Kandidatenpfad bleibt auch außerhalb dieser Testzone geschlossen. Solche Testzugriffe dürfen nicht als aktive öffentliche Anbieterfreigabe in die Storebeschreibung übernommen werden.

Die pauschalen Aussagen der historischen `PRIVACY.md` vom 15. Oktober 2026 — nur drei Netzwerkziele, durch Eltern einschaltbare Online-KI, Android-System-TTS als Standard und fehlender App-Netzverkehr bei ausgeschalteter KI — werden hierdurch nicht zu aktuellen Produkteigenschaften. Die Datei bleibt historische Bestandsaufnahme; für die öffentliche Fassung sind der finale B-Entwurf, diese Ergänzung und die noch getrennt offenen Datenwege gemeinsam zu verwenden.
