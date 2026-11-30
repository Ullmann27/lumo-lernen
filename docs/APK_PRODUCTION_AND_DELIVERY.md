# Verbindlicher APK-Produktions- und Auslieferungsstandard

Stand: 30.11.2026. Auftrag des Projektinhabers: Den nachweislich funktionierenden Ablauf für alle bestehenden und künftigen Projekte beibehalten. Diese Anweisung ergänzt die vorhandenen Projekt-, Qualitäts-, Daten- und Branchregeln. Sie erklärt keine offenen Entwicklungsaufträge oder Produktabnahmen für abgeschlossen.

## 1. Ziel und Rollen

GitHub und GitLab bleiben die Entwicklungs- und Quellcodeplattformen. Code Studio hält auf dem Handy eine unabhängige, historienerhaltende Sicherung. Render ist der gewünschte gemeinsame Cloud-Weg; für einen konkreten Auftrag werden **Bauumgebung und Download-Dienst getrennt nachgewiesen**.

Ein laufender funktionierender Bau wird weitergeführt. Eine bereits vorhandene vollständige APK wird zuerst auf Quellstand, Inhalt, Signatur und Dateiintegrität geprüft. Ist sie der richtige unveränderte Kandidat, wird sie ausgeliefert. **Ein Download-, Kopier- oder Archivierungsproblem ist allein kein Grund für einen neuen APK-Bau.**

Erfolg bedeutet eine echte, signierte, vollständig herunterladbare APK mit belegter Herkunft. Eine grüne Dienstanzeige, ein HEAD-Ergebnis, eine vorgeschlagene URL, eine ZIP-Sicherung oder ein erfolgreiches Testfixture ersetzt diesen Nachweis nicht.

## 2. Vor jedem Auftrag: bestehenden Stand übernehmen

1. Aktive Arbeitszweige, tatsächliche Commits/Trees, Versionsreservierungen, laufende Builds, lokale Änderungen und vorhandene APKs prüfen. `main` kann historisch oder nahezu leer sein; sein Name beweist keinen aktuellen Produktstand.
2. Bestehende Änderungen, Originalressourcen, Branches, Signierschlüssel und Benutzer-/Spielstände erhalten. Keine Bereinigung mit `reset --hard`, `clean -fd`, Force-Push oder unbestätigten Löschungen.
3. Vorhandene Toolchains, geprüfte native Kandidaten, Caches und Zugänge wiederverwenden. Nur wirklich fehlende Bestandteile ergänzen; keinen unnötigen vollständigen Repository- oder Asset-Download starten.
4. Vor Versionsvergabe andere laufende Kandidaten und ihre Reservierungen prüfen. Eine alte APK wird niemals durch Umbenennung oder neue Metadaten zu einer neuen Entwicklung.
5. Produktcommit, gegebenenfalls nativen Unterprojekt-Pin und separaten CI-/Controllercommit getrennt festhalten. Gleiches Tree-Objekt ersetzt keinen Nachweis identischer Commit-Herkunft.

## 3. APK bauen oder einen vorhandenen Kandidaten übernehmen

Den bereits funktionierenden projektspezifischen Produktionsbefehl benutzen. Die vorhandenen Inhalts-, Quell-, Ressourcen-, Signatur-, Laufzeit- und Qualitätsprüfungen bleiben bestehen. Keine zweite konkurrierende Baupipeline allein für eine andere Downloadplattform erfinden.

Für neue Builds Render verwenden, soweit das konkrete Profil mit benötigter Toolchain, Speicher und tatsächlichem Kontingent ausführbar ist. Ein autorisierter lokaler/Termux-/ChatGPT-Bau oder ein verfügbarer GitLab-/GitHub-Lauf bleibt der Ausweichweg. Bereits laufende funktionierende Builds nicht zugunsten eines blockierten Anbieters abbrechen. Keine kostenpflichtigen Upgrades oder Änderungen an Ausgabenlimits ohne entsprechende Autorisierung.

Bei einem fehlgeschlagenen Gesamtbefehl genau ermitteln, welche Phase scheiterte. Ein bereits vollständig erzeugtes Originalpaket darf nur als nachvollziehbar wiederhergestellter Testkandidat übernommen werden, wenn sämtliche für diesen Kandidaten erforderlichen Datei-, Inhalts-, Signatur- und Herkunftsprüfungen tatsächlich bestanden sind. Den fehlgeschlagenen Gesamtbefehl weiter dokumentieren. Eine abgebrochene Ausgabekopie oder ein fehlgeschlagenes Produkt-/Signaturgate darf nicht durch diese Regel umgangen werden.

Vor Veröffentlichung mindestens ermitteln und prüfen:

- Tatsächliche APK-Datei, vollständige ZIP-Struktur, Bytezahl und SHA-256.
- Paketkennung, `versionName`, `versionCode`, Zielarchitektur und relevante Android-Anforderungen.
- Tatsächliche APK-Signatur und Zertifikatfingerprint mit geeigneten Android-Werkzeugen.
- Produktcommit/Tree, eingebettete Ressourcen, Engine-/SDK- und native Quellpins, Buildherkunft.
- Bestehende Pflichtprüfungen und ihr tatsächlicher Status; fehlende Geräte- oder visuelle Abnahme ausdrücklich ausweisen.

Bestehenden Signierer für Updates erhalten. Vorhandene sichere Konfiguration verwenden, statt erneut ein Kennwort oder ein künstliches Freigabewort zu verlangen. Schlüssel und Zugangstokens niemals in öffentliche Repositories, Protokolle oder Übergabedokumente schreiben. Ist der passende Produktionssignierer nicht verfügbar, kein kompatibles Produktionsupdate behaupten. Eine getrennte QA-/Preview-Paketkennung samt tatsächlicher Signatur muss ausdrücklich kenntlich bleiben.

## 4. Direkter Download als Standardausgabe

Der Anwender erhält einen direkten HTTPS-Link zu **einer einzelnen `.apk`**. Für den normalen Download sind keine Terminalbefehle, kein selbst auszuführender Build und kein Signaturkennwort nötig. Vorhandene Zugriffsregeln bleiben bestehen; ein privates Projekt oder Artefakt wird nicht allein für einen einfacheren Download öffentlich gemacht. Androids eigene Installations- und Berechtigungsdialoge können nicht durch diese Arbeitsanweisung abgeschaltet werden.

Bevorzugte praktische Wege:

1. Ein vorhandener, autorisierter, dauerhaft erreichbarer Artefaktspeicher oder ein bestehendes Release-/Paketregister mit direkter APK-URL.
2. Render als geschützter direkter APK-Übertragungsdienst, insbesondere wenn das lokale Paket vollständig vorliegt und nur der Download fehlt.
3. Ein direkter Chat-Dateianhang nur, wenn die Dateigröße vom aktuellen Dateidienst tatsächlich akzeptiert und die Datei erfolgreich gespeichert wurde.

Am 30.11.2026 lehnte der Chat-Dateidienst Dateien über **536.870.912 Bytes (512 MiB)** ausdrücklich mit `FILE_TOO_LARGE` ab. LUMO 2110 und die damalige IMPERATHEN-APK waren größer. Diese Grenze bei späterer Nutzung aktuell prüfen. Einen bloß vorhandenen großen Sandboxpfad nicht erneut als funktionierenden Download ausgeben. Geteilte Sicherungen sind ein Wiederherstellungsweg, kein Ersatz für eine als einzelne APK bezeichnete Auslieferung.

## 5. Nachweislich funktionierender Render-Weg

Am 30.11.2026 funktionierte ein kostenloser **image-basierter Webdienst** trotz ausgeschöpfter Build-Pipeline-Minuten im verwendeten Workspace. Das ist ein tatsächlich beobachteter Erfolg, keine Garantie für andere Kontingente, Konten oder zukünftige Plattformregeln.

- Ein im Repository gespeicherter Blueprint verwendete `type: web`, `runtime: image`, `plan: free`, ein offizielles vorgefertigtes Node-Image und einen geprüften Startbefehl. Es wurde kein APK-Build im Download-Dienst ausgeführt.
- Die erste bestätigte Laufzeit war `docker.io/library/node:24.22.3-bookworm-slim`; beim damaligen Deploy meldete Render den Digest `sha256:e0e989b967dacc279681ed81774b2ce9eeebbb0efb8e0c427573235bebf1eda1`. Bei Wiederverwendung Verfügbarkeit, Herkunft und passende aktuelle Version prüfen.
- Quellcode und Konfiguration wurden vor dem Deploy versioniert; der tatsächliche Dienststart und sein HTTP-Zustand anschließend geprüft.
- Ein laufender Dienst mit vorhandener APK wird nicht wegen einer Dokumentations- oder Clientänderung neu bereitgestellt: Ein Redeploy kann die temporäre Datei verlieren.
- Upload und Download haben getrennte, zufällige Zugänge. Im Server stehen nur deren SHA-256-Prüfwerte; Rohwerte bleiben privat. Download-URLs mit Zugriffstoken gehören nicht in öffentliche Projektdateien.

### Bewährtes Übertragungsprotokoll

Die unveränderte APK wird in begrenzten Blöcken übertragen. Im geprüften LUMO-Ablauf betrug die Blockgröße 4 MiB. Jede Anfrage trägt eindeutigen Offset, Länge und Teilprüfsumme. Der Server erlaubt einen Schreiber, bestätigt erst nach erfolgreichem Schreiben und gesichertem Zustandsfortschritt und behandelt identische Wiederholungen ohne doppelte Bytes. Abgebrochene Blöcke dürfen den bestätigten Offset nicht erhöhen.

Der Client verwendet eine **wiederverwendete TLS-Verbindung**, unveränderte TLS-Prüfung und den vorhandenen Netzwerkproxy. Im erfolgreichen Transfer wurde das bereits verfügbare `httpx 0.28.1` eingesetzt. Erfolgreiche vollständige Zustandsquittungen werden direkt geprüft; nur bei unklaren Antworten oder verlorenen Quittungen ist ein zusätzlicher Statusabgleich nötig. Keine unbegrenzten Wiederholungen, keine Weiterleitung von Zugangstokens an andere Ursprünge.

Vor Freigabe prüft der Server die vollständige Bytezahl und SHA-256 und stellt die Datei atomar bereit. Downloads unterstützen GET, HEAD und Bytebereiche; Dateityp und Dateiname kennzeichnen eine APK. Große Dateien werden gestreamt, nicht vollständig in den RAM geladen.

**Referenzimplementierung:** Im öffentlichen Repository `Ullmann27/lumo-lernen`, Commit `348a074425becbf725f34696cccad266cdd27b79`, befinden sich `infra/apk-transfer/server.cjs`, `upload_client.py`, die zugehörigen Tests und `render-apk-transfer.yaml`. Der damalige Server hat SHA-256 `8987f33a85a72e08aca8b191b8796c62e4294a3bc0391710c090d3fd464e1fd3`.

Diese Referenz ist auf LUMO 2110 festgelegt. Für ein anderes Projekt oder eine andere Version Dateiname, Paketidentität, erwartete Größe/Prüfsumme und sichere Grenzen gezielt anpassen und mit kleinen sinnvollen Übertragungstests sowie dem echten vollständigen Rückdownload prüfen. Niemals eine andere APK unter der festen LUMO-Identität übertragen.

Kostenlose Render-Dateisysteme sind vorübergehend; Leerlaufabschaltung, Neustart oder Redeploy können die APK entfernen. Deshalb diesen Dienst nicht als unabhängige Sicherung bezeichnen. Keine künstlichen Daueranfragen einsetzen, um Plattformgrenzen zu umgehen. Einen verlorenen temporären Download aus gesicherten Originalbytes wiederherstellen, statt deshalb neu zu kompilieren.

## 6. Pflicht vor Ausgabe des Links: vollständiger Rückdownload

Die tatsächliche endgültige Download-URL mit der vorgesehenen Zugriffsart öffnen und **die gesamte Datei** streamend lesen. Bytezahl und SHA-256 müssen mit der geprüften lokalen APK übereinstimmen. HEAD allein reicht nicht. Weiterleitungen oder Authentifizierung dürfen keine falsche HTML-Anmeldeseite als APK verdecken.

Eine Quittung speichert mindestens: Projekt, APK-Dateiname, Paket-/Versionsidentität, Produktcommit, gegebenenfalls nativen Pin, tatsächlichen Bauanbieter, Bytezahl, SHA-256, Zertifikatfingerprint, Downloadanbieter/URL, Prüfzeit und Ergebnis des vollständigen Rückdownloads. Private URLs oder Tokens ausschließlich privat sichern. Geräteabnahme nur als bestanden führen, wenn sie tatsächlich durchgeführt wurde.

Erst danach den direkten Link ausgeben. Bau, APK-Prüfung, Veröffentlichung, Rückdownload, unabhängige Sicherung, Aufbewahrungsrotation und Geräte-/Produktabnahme haben getrennte Statusfelder. Ein späterer Archivierungsfehler macht eine bestätigte APK-Auslieferung nicht ungeschehen; er wird als eigener offener Fehler festgehalten. Umgekehrt ist ein erfolgreicher Upload keine Produktfreigabe.

## 7. Unabhängige Sicherung und fünf aktuelle Versionen

Code Studio sichert Repository-Identitäten getrennt einschließlich erreichbarer Historie, Branches, Tags und vorhandener Git-LFS-Inhalte. Bestehende lokale Änderungen und frühere Referenzen bei Force-Push oder gelöschten Remotezweigen erhalten. Submodule, fehlende LFS-Objekte und externe Originalressourcen ausdrücklich ausweisen; reine Quell-Metadaten sind keine vollständige Assetsicherung.

Den jüngsten erfolgreich geprüften Stand regelmäßig inkrementell auf dem Handy sichern, sobald der dortige Dienst tatsächlich eingerichtet und aktiv ist. Eine hier gespeicherte Anleitung oder ein Updatepaket beweist keinen laufenden Dienst auf dem Handy. Neue Projekte bei Anlage registrieren; automatische Erkennung durch die vorhandenen Zugänge ersetzt keine Übernahme aller privaten Ressourcen.

Die unveränderten APK-Originale und ihre Herkunftsnachweise zusätzlich unabhängig vom Downloadanbieter sichern. Wenn ein Sicherungsdienst die Gesamtdatei ablehnt, verlustfreie Teile mit Reihenfolge, Originalname, Offset, Abschnittsgröße, Abschnitts-SHA-256 und Gesamtgröße/-SHA-256 erstellen. Vollständige Wiederherstellung muss exakt die Originalbytes ergeben; nicht neu signieren. Zusammengehörige Teile zählen als **eine APK-Version**.

**Aufbewahrung: pro Projekt fünf neueste erfolgreich geprüfte APK-Versionen.** Erst wenn eine sechste Version vollständig geprüft, herunterladbar und unabhängig gesichert ist, die älteste zuvor verwaltete APK-Version mitsamt ihren zusammengehörigen Artefakten nach bestätigter Bestandsprüfung aus der rollierenden Ablage entfernen. Fehlversuche ersetzen keinen guten Stand. Originalquellcode, Originalassets, Branchhistorie und Signierschlüssel sind nicht Teil dieser APK-Löschregel. Bei unklarer Identität, fehlender Sicherung oder fehlenden Löschrechten nichts auf Verdacht löschen; Rotation als blockiert melden und die geprüfte neue Datei behalten.

## 8. Projektbezug und tatsächliche Referenzläufe

| Projekt | Nachgewiesener Ablauf am 30.11.2026 | Grenze des Nachweises |
|---|---|---|
| LUMO Lernen | Lokaler Originalbau; vollständiges Originalpaket nach Ausgabekopierfehler übernommen und geprüft; unveränderte 2110-APK über Render übertragen und vollständig zurückgeprüft. Host `2f8c667041303768eedf3cf308c98bc511a7101e`, nativer Pin `9616e292c468cea6022351d0eae527248b30d3bf`; 738.346.182 Bytes, SHA-256 `1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608`. | Render war hier Download-Dienst. Kein neuer Render-APK-Bau, keine nachgewiesene Fold7-Abnahme. Spätere Entwicklungszweige sind nicht automatisch in 2110 enthalten. |
| LUMO Godot | Native Quelle, Ressourcen und PCK der gemeinsamen LUMO-APK eindeutig pinnen und prüfen. | Eine neue Godot-Branchspitze verändert nicht rückwirkend den eingebetteten Pin einer vorhandenen APK. Kein zusätzliches eigenständiges Spiel-APK behaupten. |
| IMPERATHEN | GitLab-Job `18493189240` baute Produktcommit `bd4b711560ca798d6163f2f30682d41ebef2606a`; tatsächliche QA-APK im Generic Package Registry veröffentlicht und vollständig unabhängig heruntergeladen; 1.158.523.435 Bytes, SHA-256 `0733952b12a4facf6afea91e933f57ef80b2b24fc26d5fb472a7279297ac142e`. | QA-Paket `at.heinz.imperathen.qa`, keine bestätigte ursprüngliche Produktionssignatur oder Fold7-Abnahme; 540 strenge Bewegungs-/Abdeckungsbefunde blieben offen. Nachgelagerte Rotation und zusätzliches Job-ZIP scheiterten; die geprüfte Datei blieb erhalten. |
| CONTINUUM | Vorhandenes projektspezifisches Android-Profil, Originalpaket und Originalsignierer übernehmen; denselben geprüften Download- und Sicherungsablauf anwenden. | Kein neuer CONTINUUM-Bau durch diese Dokumentation nachgewiesen. Historische Render-Versionen nicht über einen neueren vorhandenen Stand installieren. |
| Code Studio | Arbeitszentrale für Historien-/Quellsicherung, Projektprofile und nachvollziehbare APK-Import-/Prüf-/Downloadschritte. | Ein vorbereitetes Update ist noch keine nachgewiesene Installation oder aktive Sicherung auf dem Handy. |

## 9. Für jedes neue Projekt übernehmen

Bei Projektanlage diese Datei sowie einen Verweis aus `AGENTS.md` übernehmen; vorhandene `CLAUDE.md` und andere KI-Einstiegsdateien ergänzen, nicht ersetzen. Zusätzlich projektbezogen festlegen: tatsächliche Quellrepositories und aktiver Branch, Buildprofil, Paketkennung, Signiererquelle, Ressourcen-/Native-Pins, APK-Prüfbefehl, autorisierter Downloadanbieter, private Ablage der Zugänge und unabhängiges Sicherungsziel.

Die wiederverwendbare Vorlage ersetzt keine Plattformverbindung und startet selbst weder Builds noch Hintergrunddienste. Vorhandene Automatisierung nur in ihrem belegten Umfang behaupten. Branchschutz, bestehende Arbeitsstände und laufende Kandidaten erhalten. Dokumentation über isolierte, nachvollziehbare Änderungen integrieren; keine Produktzweige nebenbei zusammenführen.

## 10. Abschlussmeldung an Heinz

Zuerst den tatsächlich geprüften direkten APK-Link nennen, dazu Version, Dateigröße und ehrlichen Teststatus. Keine Terminalanleitung als Ersatz für eine erreichbare Datei. Keine zusätzliche Bestätigung für bereits autorisierte Routinearbeit verlangen. Echte Berechtigungs-/Verbindungsgrenzen oder notwendige neue Kosten nicht umgehen; den konkreten Grund nennen und alle bereits zulässigen Vorarbeiten fertigstellen.

Eine installierbare Zwischenversion beendet keinen weiterhin offenen Entwicklungsauftrag. Kein vollständiger Nullerstand ohne Umsetzung und tatsächliche Abnahme sämtlicher dafür maßgeblichen Anforderungen.

### Offizielle technische Referenzen

- Render: https://render.com/docs/deploying-an-image
- Render Blueprint-Schema: https://render.com/docs/blueprint-spec
- Einschränkungen kostenloser Instanzen: https://render.com/docs/free
- Referenzcode: https://github.com/Ullmann27/lumo-lernen/tree/348a074425becbf725f34696cccad266cdd27b79/infra/apk-transfer
