# LUMO – Fortsetzung am 1. Dezember 2026

Der Masterauftrag bleibt offen. Dieser Stand enthält keine neue APK/AAB und
keine Android-, Store- oder Gesamtfreigabe. Die ursprünglichen Belege vom
30. November bleiben unverändert unter `docs/release/2026-11-30/team-a/`.

## Wiederhergestellte Ausgangsstände

- Host: `db79c3cf59948b67bc01a1499dad1b49f079ba91`, Tree
  `67b996f26c2cdc8d412978c0a320f9b33674beb5`.
- Native: `a21a8b3013bd5b114dc1bf81823d93bb8013fd1a`, Tree
  `160d98d121087a8d193ca628890f404bc6d27fb4`.
- Produktbytes von Lernen, Nachhilfe und Spielen bleiben auf dem integrierten
  Hoststand erhalten. Der Hostpin ist weiterhin `9616e292…`; er wird erst nach
  einem vollständig geprüften neuen nativen Kandidaten geändert.
- Flutter 3.44.9/Dart 3.12.2 wurden wiederverwendet. Der ursprüngliche
  `flutter pub get --enforce-lockfile` bestand nach 293,584 Sekunden mit Exit 0.
  `pubspec.yaml` und `pubspec.lock` blieben bytegleich. Alle 99 hosted Pakete
  wurden anschließend unabhängig gegen Namen, Version und Lockfilehash geprüft.
- Die originale Godot-4.6.3-Engine wurde aus dem gesicherten Werkzeugarchiv
  wiederhergestellt und über ihre ursprüngliche SHA-256 bestätigt.

## Tatsächlicher gemeinsamer Flutterlauf und Reparaturen

Die unveränderte Auswahl von 44 Dateien lief erstmals vollständig durch:
321 sichtbare Fälle bestanden, sieben schlugen fehl, keiner wurde übersprungen.
Exit 1, finales `done.success=false`, 101,206 Sekunden, 1.929 gebundene
Quell-/Assetdateien unverändert. Kein Compiler-Signal und kein Ressourcenabbruch.
Dies ist ausdrücklich kein bestandener Gesamtlauf.

Die sieben Fehler haben drei bestätigte Testharness-Ursachen:

1. Der neue Einstellungsfall ließ den `Scaffold` weg, den die echte App-Shell
   bereitstellt. Der Test verwendet jetzt dieselbe Material-Einbettung.
2. Der Hub-Test prüfte die Unterrichtsroute während ihres ersten Offstage-
   Layoutframes. Die unveränderte Reproduktion scheiterte erneut. Eine reine
   Beobachtung zeigte eine vorhandene Unterrichtsroute und null sichtbare
   Treffer. Ein zusätzlicher Frame macht den bestehenden Sichtbarkeitstest
   korrekt; der Finder und alle Profil-/Rückgabebedingungen bleiben streng.
3. Fünf Nachhilfe-Transportfälle erwarteten `/chat`, obwohl der originale
   Client mit `replace(query: '')` exakt `/chat?` erzeugt. Der lokale Fake
   erwartet jetzt diese originale URI. Externe KI bleibt gesperrt.

Nach diesen drei Korrekturen bestanden die 17 betroffenen Fälle gemeinsam:
Exit 0, finales `done.success=true`, null Fehler, null Skips, 11,960 Sekunden.
Anschließend wurde für die Policy-Ansichten zusätzlich das echte
`LumoAppTheme.light()` eingebunden: Die vorherige Standard-Testschrift zeigte
in einigen Texten Ahem-Blöcke. Der folgende eingefrorene 44-Dateien-Lauf muss
auch diese Darstellungseinbettung erneut prüfen. Kein Produktionscode und
keine Testassertion wurden für diese Korrekturen abgeschwächt.

## Vorhandenen Render-Adapter integriert

Die genau vier zusätzlichen Dateien aus
`fc388af9b6cb7d8cf8ec34ff43b73b14639155c2` wurden geprüft übernommen.
Der gemeinsame Ausgang `223740d033d06a640f71052c566064a10e3b882c` unterscheidet
sich vom Originaladapter nur in diesen vier Dateien. Der Originalcommit wird
als zweiter Elternteil erhalten; Main und der aktive Renderzweig bleiben
unverändert.

Wrapper und Blueprint sind bytegleich zum Original. Der vorhandene Publisher
bindet den Downloadnamen jetzt zusätzlich an Version, Buildnummer, Commitpräfix
und vollständigen APK-SHA-256. Die fünf ursprünglichen und vier zusätzlichen
Prüfungen bestehen; Bash-Syntaxprüfung ebenfalls. Diese synthetischen
Publisher-Prüfungen sind keine APK- oder Signaturprüfung.

## Weiterhin konkrete Ausführungsgates

Der vollständige native Quellbaum umfasst 1.327.374.622 Bytes. Sein originaler
Produzent prüft alle echten Eingangsdateien und erzeugt einen zweiten, frischen
Arbeitsstand. Originalressourcen und Vollständigkeitsgates bleiben erhalten;
fehlende Gitblobs werden begrenzt ergänzt und vorhandene Pools nur gelesen.
Große Imports und Compiler laufen nacheinander. Git-Alternates sind keine
eigenständige vollständige Quellsicherung.

Render baut noch den alten Infrastrukturstand. Die November-Quota-Fehler sind
belegt; ein verfügbares Dezemberkontingent ist bisher nicht bestätigt. Der
Lieferdienst antwortet mit `ready:false`. Keine neue Bereitstellung gestartet.
Die vorgesehenen Play-Signierungswerte sind lokal nicht angebunden. Ein
vorhandener Familienschlüssel ist bestätigt und bleibt ein Testschlüssel.
Kein verbundenes Androidgerät, installiertes AVD oder angemeldetes Storekonto
wurde festgestellt. GitLab kennt die oben genannten exakten neuen Commit-IDs
noch nicht; der direkte Gittransport scheitert an fehlender Anmeldung.

Die neue Version ist noch nicht reserviert. Der geprüfte aktuelle Umfang von
914 GitHub-Branchrefs, aktiven PR-Versionen und letzten Läufen ergab keine
Version über 2110. Vor einem echten neuen Build wird dies erneut abgeglichen.

## Belege

`evidence/FIRST_RUN_ARCHIVE.json` bindet das verlustfrei zurückgeprüfte Archiv
der ursprünglichen Lauf-, Ressourcen-, Quellhash- und Diagnosebelege. Der
erste fehlgeschlagene Lauf bleibt vollständig als solcher erhalten. Die
ausgeschlossenen PNGs werden nicht als Android-Storeaufnahmen dargestellt.
Weitere unabhängige Werkzeug-/Produktionsbelege sind getrennt archiviert.

Als Nächstes: eingefrorene gemeinsame Flutterprüfung, vollständige Analyse und
verbindliche weitere Tests, originaler vollständiger nativer Kandidat, erst
danach neuer Hostpin und Versionsvergabe sowie die vorhandenen Paketbauer.
Die drei abschließenden Gesamtabnahmen setzen den tatsächlichen Kandidaten
voraus und sind weiterhin nicht begonnen.
