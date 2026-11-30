# Vorbereitete Store-Angaben

Stand: 30. November 2026. Diese Datei ist eine ausfüllbare Entscheidungsgrundlage. **Kein Formular wurde abgesendet.** Quellen-IDs verweisen auf `SOURCES.md`; Funktionsbelege auf `DATA_FLOWS.md` und `FINAL_SOURCE_RECHECK.md`.

## Google Play: feste und offene Angaben

| Feld | Vorbereiteter Inhalt / belastbarer Status | Grundlage und Abschlussbedingung |
|---|---|---|
| App-Name | LUMO Lernen | Bestehender Produktname. |
| Hauptkategorie | Bildung als sachlich passender Vorschlag | Lernfächer und Klassen 1 bis 4 belegt; endgültige Console-Auswahl durch Betreiber. |
| Zielgruppe | 6–8 und 9–12 Jahre als vorbereitete Auswahl | Aufgabenauftrag ungefähr 6–12, Volksschulschwerpunkt; GP01/GP02. Elternbereich macht Erwachsene nicht automatisch zur weiteren Zielgruppe. Ein Profilminimum von 5 allein begründet keine Werbung für unter 6-Jährige. |
| Kinder als Zielgruppe | Ja | Kindliche Ansprache, Lerninhalte, Figuren und Auftrag. Families-Regeln gelten. |
| Altersfreigabe | IARC-Fragebogen offen | Spiele, Interaktionen, ggf. generative Ausgaben im finalen Paket vollständig sichten; keine PEGI-/USK-Zahl aus dem Lernzweck ableiten (GP08). |
| Werbung | Im untersuchten Hostcode und Lock keine unmittelbar erkennbaren Werbe-SDKs/Anzeigenplätze | „Enthält Werbung: Nein“ erst nach Abgleich des nativen Pakets und externer Inhalte. Das ist keine Aussage über ML-Kit-Diagnostik. |
| In-App-Käufe | Keine Kaufbibliothek im Host-Lock und kein hier nachgewiesener Kaufweg | Finale Native-/Storekonfiguration überprüfen; Apppreis wird nicht erfunden. |
| App-Zugang | Lokales Onboarding ohne im Host nachgewiesenes Serverlogin | Keine Prüfer-Zugangsdaten erfinden. Native Spiele und externe optionale Dienste separat prüfen. |
| Kontoerstellung | Lokale Kinderprofile sind vorhanden | Nicht mit einem Serverkonto gleichsetzen. Im geprüften Host kein Registrierungsdienst nachgewiesen; erst dann ist die Konto-Löschpflicht für eine Accountfunktion als nicht einschlägig einzuordnen. Lokale Datenlöschung bleibt erforderlich (GP04). |
| Datenschutz | HTML-Entwurf vorhanden, noch keine öffentliche Zieladresse | GP04/GP05: funktionsfähige öffentliche Webseite, ohne Login/PDF/Geoblock; in App auffindbar. Hosting und freigegebene Kontaktangaben offen. |
| Support-E-Mail | Offen | Keine Adresse aus Profil-/Kontodaten übernehmen oder erfinden. Betreiber muss die für Store-Support bestimmte Adresse bestätigen. |
| KI-Inhalte | Cloudchat-/Aufgabenpfade im Bestand, lokale Bildhilfe repariert | Finalen Sperrstatus aus Abschlussprüfung übernehmen. Falls generative Funktion bleibt: Anbieterfreigabe, geeignete Inhaltsgrenzen und Melden/Markieren innerhalb der App nach GP09 nachweisen. |
| Medien-/Mikrofonberechtigungen | Kamera/Bildauswahl für Scanner; Mikrofon für aktiv gestartete Spracheingabe | Manifest und Laufzeitprüfung durch Team A. Keine blanket Erklärung für alle Android-Versionen aus dem Dartcode. |

## Data Safety: keine pauschale „Nein“-Erklärung

GP03 unterscheidet die lokale Verarbeitung von Daten, die das Gerät verlassen. Eine optionale Funktion ist nicht automatisch von der Erklärung ausgenommen. Das Formular umfasst die relevante App-Verteilung, nicht nur den gerade geöffneten Standardbildschirm. Verschlüsselung, flüchtige Verarbeitung und die Dienstleister-Ausnahme sind eigenständige Sachfragen.

| Datenkategorie / mögliche Zuordnung | Codebefund | Zulässige Vorbereitung |
|---|---|---|
| Name / persönliche Informationen | Lokaler Profilname; Baseline-Bildhilfe enthielt einen möglichen Namens-Upload, den der konkrete Lernscreen bereits deaktivierte. Der latente Servicepfad wurde entfernt. Freie Eingaben können Namen enthalten. | Lokal allein kein Erhebungs-Ja; bei Chat/Spielaustausch separate Prüfung. Kein allgemeines Nein vor Abschlussabgleich. |
| Nachrichten / sonstige nutzergenerierte Inhalte | Optionaler Proxychat sendet Text und Verlauf; Aufgabenextras enthalten ggf. eigene Eingaben. | Bei aktivem Weg: Verarbeitung als Appfunktion dokumentieren; tatsächlichen Formtyp anhand des finalen Fragebogens wählen. Dienstleisterrolle/Weitergabe, Retention und Löschung belegen. |
| Fotos und Videos | Scanner verarbeitet lokale Bilddatei; Code enthält keinen Bild-Upload. | Für den OCR-Inhalt keine Serverübertragung aus diesem Code ableiten; Cache und SDK-Diagnostik getrennt prüfen. |
| Audio | Host fordert lokale Spracherkennung; SDK besitzt Standard-Fallback. | Kein globales „Audio verlässt nie das Gerät“ bis native Auswahl und Fehlerfälle geprüft sind. Cloud-TTS überträgt Text, nicht automatisch Mikrofonaufnahmen. |
| App-Aktivität | Lokale Lernversuche/Journal; ML Kit beschreibt Funktionsereignisse/Metriken. | Eigene lokale Lernstände von externen SDK-Ereignissen trennen. Keine Gleichsetzung „keine Werbeanalyse = keine Analyse“. |
| App-Informationen und Leistung / Diagnostik | ML Kit nennt Gerätemodell, Versionen, Latenzen, Konfiguration, Fehlerereignisse; lokales Fehlerprotokoll wird nur aktiv kopiert. | ML01 für exakte aufgelöste SDK-Version bestätigen. Native SDK-Datenoffenlegung bleibt vor Ausfüllen offen. |
| Geräte- oder andere IDs | ML Kit beschreibt je SDK installbezogene Kennungen; native Spiele möglicherweise Verbindungs-/Sitzungskennungen. | Familien-Datenregeln prüfen. Keine Werbe-ID-Erhebung aus Package-Namen unterstellen und keine Abwesenheit ohne Nativebefund behaupten. |
| Standort | Im untersuchten Dartcode kein Standortdienst belegt | IP-basierte Informationen durch externe Dienste nicht ohne Empfängernachweis einordnen. Keine Standortfreigabe behauptet. |
| Finanzdaten, Kontakte, Gesundheitsdaten | Keine entsprechenden Hostfunktionen nachgewiesen | Vorbereiteter Befund „im geprüften Umfang nicht festgestellt“; keine erdachte Kontodaten-/Gesundheitsfunktion. |
| LAN-/Geist-Austausch | Nutzeraktivierter Austausch von Name/Kart/Fahrlinie laut Host | Auch direkte Geräteweitergabe erfassen; Ausschluss-/Ausnahmekriterien in GP03 anhand tatsächlichem Ablauf prüfen. |
| Alle Daten bei Übertragung verschlüsselt | HTTPS für Proxy, WSS für Online-URL; lokale/LAN-Wege und SDKs nicht vollständig geprüft | Nicht pauschal Ja ankreuzen. Finaler Netzpfad und Testprotokoll entscheiden. |
| Datenlöschung anforderbar | Lokaler Gesamtreset vorhanden; keine verifizierte serverseitige Löschschnittstelle | Lokales Löschen konkret beschreiben; externe Exporte und Providerdaten gesondert klären. |

Die genaue Zuordnung von App-/Geräteinformationen zu den angebotenen Unterkategorien muss beim endgültigen Formular anhand GP03 und ML01 erfolgen. Die Tabelle erfindet keine derzeit nicht sichtbaren Console-Feldbezeichnungen.

## Samsung Galaxy Store

| Frage / Gate | Vorbereitung |
|---|---|
| Verkäuferkonto | Berechtigung und tatsächlicher Status im Seller Portal offen; kein Storezugang wurde benutzt. |
| Kategorie und Zielalter | Lern-/Kinderangebot sachgerecht deklarieren. SA01 beschreibt Kids für unter 13-Jährige und untersagt dort externe Links. Externe Update-/Browserwege sowie Datenschutzdarstellung am Samsungkanal abstimmen; nicht durch eine falsche Kategorie umgehen. |
| Sprachmetadaten | DE und EN geliefert; Oberfläche überwiegend deutsch ausdrücklich benennen. Bei mehreren Ländern Englisch als Standard (SA01/SA03). |
| Inhalte und Screenshots | Nur reale Funktionsaufnahmen des finalen Pakets. Keine anderen Stores in Metadaten bewerben (SA01). |
| Datenschutz | Öffentliche URL und passende Angaben innerhalb der App. Entwurf ist vorhanden, Veröffentlichung und finales Datenverhalten offen. |
| Android-Updateweg | Host kennt family/play/unavailable. Team A muss einen passenden Galaxy-Store-Kanal bestätigen; kein eingebauter APK-Download im eingereichten Samsungkandidaten (SA01). |
| Tests | Installation/Start/Beenden, Rotation, Unterbrechungen, Berechtigungsablehnung, Audio/Stillmodus und echte Inhalte prüfen (SA02). Der B3-Quellaudit ersetzt diese Tests nicht. |
| Rechte | Inventare und Nachweistexte beigefügt. Ungeklärte Meshy-/Referenzrechte und finales Notice-Bundle bleiben konkrete Abschlussaufgaben. |

## Konkrete noch fehlende Freigabegrundlagen

1. Identischer signierter Kandidat samt finalem Manifest, aufgelöstem Gradle-/Native-Inventar, Notices und Paketressourcen.
2. Netzwerkbeobachtung der Standardfunktionen und sämtlicher aktivierbarer Netzwerk-/Sprach-/SDK-Wege; Empfänger, Daten und Freigabezustand protokollieren.
3. Entscheidung und Beleg für Cloud-/Mehrspielerwege: wirksame Sperre oder vollständige Empfänger-/Kinderbetriebs-/Retentionsgrundlage.
4. Betreiberbestätigung der öffentlichen Supportadresse sowie eines bestehenden autorisierten Hostingziels für die Datenschutzseite.
5. Historische Generierungs-/Lizenzbelege für die wesentlichen Meshy-Modelle und verifizierte Hinweise im Paket.

Das sind die konkreten offenen Voraussetzungen dieses Produkts, keine behauptete Storeablehnung.
