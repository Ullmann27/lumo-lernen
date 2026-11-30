# Verbindlicher Standard für Entwicklung, Synchronisierung und Auslieferung

Stand: 30. November 2026. Gilt für alle Komponenten dieses Repositorys und alle Agenten, die im Auftrag von Heinz daran arbeiten.

## 1. Verantwortliche Quellen

GitHub ist das führende Quellrepository. GitLab ergänzt eine unabhängige Prüfung und kann autorisierte Buildaufgaben ausführen. Ein Hostingwechsel verbessert Code nicht von selbst: Ein zusätzlicher Befund entsteht durch ausgeführte Prüfungen oder andere Buildbedingungen. Die jeweilige Ursache muss im Originalprotokoll erkennbar sein.

Änderungen bleiben in den bestehenden Projektarchitekturen. Vor einer Implementierung aktuelle Integrationszweige, PRs, lokale ungesicherte Änderungen, Importzustand und laufende Prüfungen lesen. Frühere Originalmodelle, Lernstände, Signaturidentität und bestehende Schutzgrenzen bewahren.

## 2. Sicherung und Konsolidierung

Vor einer Repository-Konsolidierung ein unveränderliches Inventar anlegen:

- Repository-URL, Projekt-ID, Zeitpunkt, Defaultbranch und alle Branch-/Tag-Spitzen mit vollständiger Commit-ID.
- Commit-Abstammung und Dateibäume; gleiche Zweignamen mit unterschiedlichen Spitzen ausdrücklich erfassen.
- Ressourcenbestand einschließlich Originalmodellen, Texturen, Audio, Importmetadaten und benötigter abgeleiteter Modelle.
- LFS-Objekte, Submodule, gepinnte Fremdquellen, Generatoren, Lockfiles, Lizenzen und Werkzeugversionen.
- Eigenständige Reparaturen mit Ursprungscommit, konkretem Fehler, Abhängigkeiten, ausgeführten Prüfungen und Integrationsentscheidung.

Bestehende Repositories und Branches bleiben erhalten, solange vollständiger Sicherungs-, Inhalts- und Abhängigkeitsnachweis fehlt. Kein Force-Push, kein fremdes Zurücksetzen und keine Löschung als vermeintliche Reparatur. Ein vollständigerer Import ersetzt eigenständige Arbeiten eines älteren Repositories nicht automatisch.

Einen eigenen Integrationszweig aus dem belegten gemeinsamen Ausgangspunkt erstellen. Wertvolle Änderungen nach Quellenvergleich integrieren; Konflikte inhaltlich lösen. Eine abgelehnte Änderung braucht einen nachvollziehbaren Grund. Nicht alle Branches blind zusammenführen.

## 3. Erster vollständiger Prüflauf auf GitHub

Den finalen Kandidaten auf eine vollständige Commit-ID und Tree-ID festlegen. Verbindliche Prüffälle, Engine/SDK-Versionen und Abhängigkeiten versionieren. Die vollständige relevante Prüfung umfasst die bestehenden Produkt-, Import-, Ressourcen-, Speicher-, Runtime-, Darstellungs- und Exportgates des Projekts. Ein gezielter Reparaturtest ergänzt die gesamte Prüfung.

Fehlgeschlagene Starts ohne Runner sind keine ausgeführten Tests. Fehlende Berechtigungen, Billingblockaden, Ressourcenmangel, Netz- und Werkzeugausfälle werden als Infrastrukturproblem ausgewiesen. Ein Buildversuch ist kein gebautes Artefakt.

## 4. Unveränderte Übertragung nach GitLab

Nach bestandener erster Prüfung exakt denselben Git-Commit übertragen. Vor dem zweiten Lauf Commit-ID, Tree-ID, Quellenmanifest, Ressourcen und Abhängigkeiten erneut lesen und vergleichen. Kein Neuaufbau des Commits per Datei-API mit anschließender Behauptung identischer Commit-Provenienz. Identische Trees bei unterschiedlichen Commits belegen ausschließlich Inhaltsgleichheit und müssen so bezeichnet werden.

Die Übertragung erweitert vorhandene Referenzen. Sie überschreibt weder Entwicklung noch Sicherung. Fehlende Originalobjekte müssen nach ihren bekannten Git-/SHA-256-Identitäten beschafft werden; keine stillen Ersatzassets oder Umgehung privater Zugriffsrechte.

## 5. Zweite unabhängige Prüfung auf GitLab

GitLab verwendet einen frischen Checkout und einen neu ausgeführten Import. Vorhandene GitHub-Importcaches, fertige PCKs oder frühere PASS-Berichte ersetzen die zweite Ausführung nicht. Gemeinsam deklarierte Abhängigkeiten bleiben exakt gebunden; providerabhängige Einrichtung und zusätzliche GitLab-Prüfungen werden separat dokumentiert.

Alle identischen Pflichtfälle müssen erneut ausgeführt werden. Zusätzliche GitLab-Prüfungen dürfen den ersten Fehler sichtbar machen; der Befund heißt deshalb nicht automatisch GitLab-spezifischer Produktfehler. Ein Fehler unter einer einzigen Umgebung wird mit Engine-, SDK-, Renderer-, Treiber-, Import- und Ressourcenbedingungen reproduzierbar eingegrenzt.

## 6. Fehlerregister und Rückführung

Jeder Befund hält Quelle, tatsächlichen Lauf, Schritt, Originalfehlermeldung, reproduzierbaren Auslöser und Status fest:

| Klasse | Nachweis | Folge |
| --- | --- | --- |
| Produktfehler | Tatsächlich ausgeführter Test mit ungültigem Produktverhalten | Fehler in führender GitHub-Quelle beheben, gezielt regressieren, final beide Plattformen erneut prüfen. |
| Unterschied der Buildbedingungen | Gleiche Quelle, belegte abweichende Import-/Werkzeug-/Rendererbedingungen | Ursache isolieren; notwendigen kompatiblen Fix und Umgebungsvertrag auf GitHub sichern. |
| Zusätzlicher Prüfbefund | Zusätzlicher GitLab-Test findet zuvor ungeprüften Fehler | Reparatur und sinnvollen Test nach GitHub zurückführen; keine Gesamtabnahme aus dem isolierten PASS. |
| Infrastruktur oder Berechtigung | Kein lauffähiger Runner, fehlendes Werkzeug, Zugriff verweigert oder Hostausfall | Produktstatus bleibt ungeprüft/offen; autorisierte Infrastruktur reparieren oder konkreten Blocker melden. |
| Quellen-/Artefaktabweichung | Falscher Pin, verändertes Asset, anderer Tree, falscher Hash oder falsche Signatur | Artefakt sperren; richtige unveränderte Quelle und Identität wiederherstellen. |

Eine neue Reparatur erzeugt einen neuen Kandidaten. Ältere Belege bleiben an ihren alten Quellstand gebunden. Keine Tests löschen, Grenzwerte lockern, Ausnahmen erfinden oder übersprungene Schritte als PASS zählen.

## 7. Herkunft und Auslieferung

Vor einer PCK-/APK-Übergabe müssen vorliegen:

- Kanonisches Quellrepository, vollständiger Commit und Tree, Quellen-/Ressourcen-/Abhängigkeitsmanifest.
- Originale Provider-Läufe mit nachweislich ausgeführten Pflichtprüfungen auf genau diesem Stand.
- Werkzeugversion und Prüfsumme der tatsächlich verwendeten ausführbaren Werkzeuge.
- Tatsächlich erzeugtes Artefakt mit Bytes, SHA-256, Engine-/Native-Pin und unverändertem Exportumfang.
- Bei APK zusätzlich tatsächliche Paketkennung, Versionsname/-code, ABI, erfolgreich geprüfte Signatur und Zertifikatfingerprint; bei eingebetteten nativen Spielen der Hash des PCK **aus der fertigen APK**.
- Bestehende Android-Tour-, Datenübernahme-, Update- und Gerätekriterien entsprechend ihrem tatsächlichen Umfang.

Keine APK durch Umbenennen eines alten Builds erzeugen. Kein Signierschlüsselwechsel und keine Offenlegung von Geheimnissen. Eine Desktopprüfung, ein Emulatorlauf oder synthetischer Vertragstest beweist keine physische Fold7-Framerate, Thermik oder subjektive Audioqualität.

Der gemeinsame Evidenzvertrag heißt `game.dual-ci-provenance/v1`; die versionierte Prüfvorgabe heißt `game.dual-ci-policy/v1`. Der Prüfumfang kommt aus der unabhängig versionierten Vorgabe, nicht aus einer vom Ergebnis selbst verkürzten Liste. Fehlende, übersprungene oder nur behauptete Checks verhindern eine Freigabe. Lokale Hashprüfung ersetzt nicht die erneute Bestätigung des tatsächlichen Provider-Laufs.

## 8. Fortsetzung und Wahrheitsgrenzen

Jede Übergabe nennt genau den geprüften Pin, die echten Links, Hashes, verbleibenden Befunde und nächsten ausführbaren Schritt. Repositories bleiben unverändert verfügbar. Main-Schutz, vorhandene Signaturfreigaben, Kostengrenzen und Besitzerrechte bleiben bestehen.

Dieser Standard verlangt die technische Verankerung und die reale doppelte Produktprüfung. Das Anlegen dieses Dokuments ist die dauerhafte Arbeitsvorgabe, **keine** Behauptung, dass bestehende Altworkflows schon umgebaut, alle alten Zweige integriert oder beide Plattformen auf einem neuen Produktstand grün seien.

## Projektspezifische Zuordnung

- GitHub: https://github.com/Ullmann27/lumo-lernen
- GitLab: https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen (Projekt 88341389).
- Native Spiele: separates führendes Repository `Ullmann27/lumo-godot`; `config/godot-source.json` bindet die akzeptierte Revision. PCK und Android-Host benötigen gemeinsame Provenienz; ein historischer Native-Pin darf die neue Integration nicht ersetzen.
- LUMO Kart, World, Bauwelt und die vorhandenen Garden-Module fallen darunter. Ein eigenständiges Garden-Repository ist im abgefragten Bestand vom 30.11.2026 nicht bestätigt; keines wird erfunden.
- Schreibtrainer, Journal, Profile, Belohnungen und bestehende Kinderdaten bleiben erhalten. Der neue Standard ändert weder Produktversion noch Native-Pin automatisch.

## Ergänzender Quellen-Vorabcheck

[Technische Einbindung und Wahrheitsgrenzen](engineering/SOURCE_PROVENANCE_CHECKS.md): `tools/ci/source_parity.py` ergänzt den unveränderten gemeinsamen Abnahmevertrag um unabhängigen GitHub-Commit-/Tree-Readback und prüfbare Ressourcenquittungen. Sein Metadatenjob ist keine Produkt- oder APK-Abnahme; bestehende finale Gates bleiben erforderlich.
