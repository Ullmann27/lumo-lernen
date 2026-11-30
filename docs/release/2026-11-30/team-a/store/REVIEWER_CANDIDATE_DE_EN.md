# LUMO Lernen — Prüferhinweis zum Kandidaten / Candidate review information

**Technische Quellgrundlage / technical source:** `f4e5fa752a4d7b5a203338e17d4aed5c56003ce7`.

**Status:** Vollständig ausgearbeiteter Prüfertext für die Vorbereitung. Noch keine Storeeinreichung, kein bestätigtes finales Android-Paket und keine öffentliche Veröffentlichung. Die Paketdatei, Versionskennung, Signaturidentität, endgültige öffentliche Datenschutzadresse und bestätigte Supportadresse müssen vor der tatsächlichen Einreichung hinzugefügt werden. Es werden keine Zugangsdaten erfunden.

## Deutsch

### Zugang und Sprache

Die Oberfläche und die meisten Lerninhalte von LUMO Lernen sind auf Deutsch. Der Englischbereich enthält ausgewählte Übungen und ist keine vollständige englische Übersetzung der App.

Der geprüfte Host verwendet lokales Onboarding und lokale Kinderprofile. Er begründet keine Anmeldung an einem entfernten Benutzerkonto. Beginnen Sie mit einem neutralen Testprofil und wählen Sie eine Volksschulklasse. Verwenden Sie keine echten Angaben eines Kindes. Falls eine native Zusatzfunktion im endgültigen Paket besondere Zugangsvoraussetzungen besitzt, müssen diese gesondert dokumentiert werden; aus der lokalen Profileinrichtung wird dazu keine Aussage abgeleitet.

### Lernhilfe und fest gesperrte KI-Dienste

Dieser Kandidat verwendet die vorhandenen lokalen Lernhilfen. Externer Chat, externe Aufgabengenerierung und die alternative externe Sprachsynthese sind durch eine feste Richtlinie der App gesperrt. Elternschalter, übernommene Einstellungen, benutzerdefinierte Serveradressen und gespeicherte Autorisierungsdaten können diese Wege nicht aktivieren. Auch das Aufwecken dieser KI-Dienste, ihre Erreichbarkeitsprüfung, eine Eltern-Testantwort und die Statusabfrage des alternativen Sprachdienstes sind gesperrt.

Bereits auf dem Gerät vorhandene KI-Aufgaben bleiben als gespeicherte Daten erhalten. Sie werden über die Lern- und Tutorpfade dieses Kandidaten nicht in die Aufgabenauswahl übernommen oder verbraucht. Die Prüfung dieses Verhaltens muss deshalb auch eine Aktualisierung mit alten aktivierten KI-Einstellungen und einem gültigen vorhandenen Aufgabenentwurf umfassen. Ein frischer Standardstart allein belegt diese Grenze nicht.

Für die gesperrten KI-Dienste ist kein produktiver Anbieterzugang erforderlich. Die vorhandenen eingebauten Übungen, lokalen Erklärungen und mitgelieferten Bilder sollen weiter nutzbar bleiben. Die genaue Verfügbarkeit lokaler Sprachausgabe hängt vom tatsächlichen Paketinhalt, den lokalen Voraussetzungen und den angezeigten Modellbedingungen ab; aus diesem Text wird kein erfolgreich getesteter Audiobetrieb abgeleitet.

### Getrennte Datenwege

Die feste KI-Sperre ist keine Behauptung, dass die gesamte App ohne Netzwerkverbindungen arbeitet. Mikrofon und Android-Systemdienste, Scanner und SDK-Diagnostik, Sicherung und Export, Updates sowie Mehrspielerfunktionen sind getrennte Prüfpunkte. Mikrofon und Scanner besitzen eigene Einstellungen und können zusätzlich Android-Berechtigungen benötigen. Das Verweigern einer Berechtigung darf die vorhandenen zulässigen Eingabewege nicht unbrauchbar machen.

Eine Sicherung wird über den vom Erwachsenen gewählten Dokumentanbieter abgelegt; dies kann auch dessen selbst gewählter Cloudspeicher sein. Ein lokaler Reset löscht nicht automatisch exportierte Kopien oder Daten, die mit einer früheren Appfassung bereits bei einem externen Empfänger angekommen sind.

### Ablauf am identischen einzureichenden Paket

| Prüfung | Beobachtung festhalten |
| --- | --- |
| Einrichtung und lokaler Lernweg | Sichtbare Bezeichnungen, vorhandene Übungen, Erklärung, falsche/richtige Antwort, Rückkehr und Wiederaufnahme. |
| Übernommene KI-Einstellungen | Nach Aktualisierung mit vorher aktivierten Einstellungen bleibt die tatsächliche Anzeige lokal; keine Möglichkeit, die gesperrten Anbieterwege über Elternoptionen wieder zu öffnen. |
| Alter KI-Aufgabenbestand | Ein gültiger gespeicherter Entwurf wird nicht als nächste Lernaufgabe verwendet oder als verbraucht markiert; die gewollt erhaltenen Cachebytes werden gesondert dokumentiert. |
| Netzwerkgrenzen | Start, Wiederaufnahme, Elternansichten, Lernhilfe sowie Sprachstatus/-synthese mit altem Freigabestand beobachten. Technische Negativtests der direkten Eintrittspunkte ergänzen die Oberflächenprüfung. |
| Lokale Stimme und Unterbrechung | Tatsächliche Paket-/Modellverfügbarkeit, Start, Abbruch, Appwechsel, Wechsel des Sprachinhabers und verständliches Fehlerverhalten aufzeichnen. |
| Mikrofon/Scanner | Berechtigung verweigern, lokale Verfügbarkeit und Fehlerfälle prüfen; Android-Systemdienst und SDK-Diagnostik getrennt erfassen. |
| Sonstige Verbindungen | Updatekanal, Exportziel und jede im Paket tatsächlich aktivierbare Spielverbindung getrennt nach Auslöser, Empfänger und Datenart dokumentieren. |

Ein Quellhash oder ein erfolgreicher Einzeltest ersetzt keine Installation, reale Geräteprüfung oder vollständige Beobachtung der Datenwege. Es liegen diesem Prüfertext keine erfundenen Testkonten, Providerfreigaben, Storezulassungen oder Leistungsversprechen zugrunde.

## English

### Access and language

The interface and most educational content of LUMO Lernen are in German. The English learning area contains selected exercises; it is not a full English translation of the app.

The reviewed host uses local onboarding and local child profiles. It does not establish a remote account sign-in requirement. Begin with a neutral test profile and select a primary-school grade. Do not enter real information about a child. If a native additional feature in the final package requires specific access, that access must be documented separately; it cannot be inferred from local profile setup.

### Learning help and disabled external AI services

This candidate uses the existing local learning aids. External chat, external task generation and the alternate external speech service are disabled by a fixed application policy. Parent controls, restored preferences, custom server addresses and stored authorization data cannot enable those routes. Their warmup and health checks, parent test-answer request and alternate speech-status request are disabled as well.

AI task drafts already present on the device are retained as stored data. The candidate's learning and tutor paths do not select or consume those drafts as exercises. Review must therefore include an update with previously enabled AI settings and a valid stored draft. A fresh default installation alone does not demonstrate this boundary.

No production provider account is required for the disabled AI services. The existing built-in exercises, local explanations and bundled learning images are intended to remain available. Actual local speech availability depends on the installed package, local prerequisites and the displayed model terms; this document does not establish a successful audio runtime test.

### Separate data paths

The fixed AI-service restriction does not mean that the entire app has no network connections. Microphone and Android operating-system services, scanner SDK diagnostics, backups and exports, updates and multiplayer features remain separate review items. Microphone and scanner have their own settings and may additionally require Android permissions. Denying a permission must not make the existing permitted input alternatives unusable.

A backup is saved through the document provider selected by the adult; this may include a cloud-storage provider chosen by that adult. A local reset does not automatically delete exported copies or information that an earlier app version already sent to an external recipient.

### Review the identical package submitted to the store

| Check | Record the observation |
| --- | --- |
| Setup and local learning | Actual labels, available exercises, explanation, incorrect/correct answer handling, return and resume. |
| Restored AI preferences | After an update with previously enabled settings, effective availability remains local and parent controls cannot re-enable the disabled provider routes. |
| Existing AI task drafts | A valid saved draft is not selected as the next learning task or marked consumed; document the intentionally retained cache bytes separately. |
| Network boundaries | Observe startup, resume, parent screens, learning help and alternate speech-status/synthesis with restored enabled preferences. Direct-entry-point negative tests supplement the screen-level review. |
| Local speech and interruptions | Record actual package/model availability, playback, cancellation, app changes, speech ownership changes and understandable failure behavior. |
| Microphone/scanner | Check denied permissions, local availability and error conditions; document operating-system service and SDK diagnostics separately. |
| Other connections | Document the update channel, export destination and each game connection actually available in the package by trigger, recipient and data type. |

A source hash or a single successful test does not replace installation, actual device testing or complete observation of data paths. No fabricated review account, provider approval, store approval or performance guarantee is supplied. The release owner must attach the final package, version, signing identity, public privacy URL and confirmed support contact before submission.
