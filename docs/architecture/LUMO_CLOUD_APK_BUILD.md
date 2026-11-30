# Gemeinsamer nativer LUMO- und Android-Bauweg

Aktuelle Fortsetzung und tatsächliche Artefaktzuordnung: [CONTINUITY_ZERO_STAND.md](../CONTINUITY_ZERO_STAND.md). Die Commit- und Statusangaben des folgenden ursprünglichen Architekturtexts bleiben historische Kontrollpunkte.

Stand: 30.11.2026. Dieser Anschluss erhält den vollständigen Host aus dem
Fortsetzungsstand `7861021b824f32a08d7e2fecbfb9fea4adf65432` einschließlich seiner
13 Pflichtbereiche, Abschlussprüfungen und Konfliktauflösung. Er vergibt keine
neue APK-Nummer und ändert keinen aktiven Godot-Pin.

## Eine native Quelle, ein Android-Bauweg

Ein beauftragter LUMO-Bau darf in einer geeigneten lokalen oder bereits
autorisierten Cloud-Umgebung ausgeführt werden. Verfügbare Werkzeuge, freier
Speicher, tatsächliche Kontingente und erlaubte Kosten müssen vor dem Start
feststehen. Eine fehlende Laufzeit wird nicht durch einen Dokumentationsstatus
ersetzt. Mehrere RAM-Dateisysteme teilen sich denselben Arbeitsspeicher; große
Godot-, Flutter- und Gradle-Prozesse werden auf engem Speicher nacheinander
ausgeführt. Konservative Kapazitätsrichtwerte sind von gemessenen Grenzen zu
unterscheiden.

Der native Produzent bleibt `lumo-godot/tools/cloud/lumo_candidate.py`. Er
verwendet den vorhandenen `ci/dual_native/aggregate.export_and_boot`, erzeugt
einen frischen Import und exportiert das tatsächlich gestartete PCK. Sein
`candidate.json` hat das Schema `game.native-candidate/v1`, den Status
`candidate_available` und ausdrücklich `release_accepted: false`.

Der Android-Produzent bleibt `scripts/build_unified_apk.sh`. Der optionale
Parameter `--native-candidate` wird an den bestehenden
`scripts/export_embedded_game.py` weitergegeben. Damit übernimmt der Host
**dieselben bereits geprüften PCK-Bytes**, ohne erneut zu exportieren. Ohne
diesen Parameter bleibt der bisherige Exportweg unverändert.

Die Funktion ist ein vorbereiteter Anschluss. Vor einem echten Bau muss der
gemeinsam festgelegte, unveränderliche native Commit den Kandidatenadapter
enthalten und in `config/godot-source.json` stehen. Der in dieser Änderung
unveränderte frühere Pin wird nicht als neue Geometrie- oder Gesamtfreigabe
dargestellt.

## Ausführung am exakten Quellstand

Die drei Pfade werden vom ausführenden Auftrag gesetzt: vorhandener nativer
Checkout, neuer nativer Ausgabepfad und vorhandener Hostcheckout. Die Befehle
erzeugen weder einen Cloudaccount noch einen kostenpflichtigen Dienst:

```bash
set -euo pipefail
: "${LUMO_NATIVE_CHECKOUT:?Exakten nativen Checkout angeben}"
: "${LUMO_NATIVE_CANDIDATE:?Neuen nativen Ausgabepfad angeben}"
: "${LUMO_HOST_CHECKOUT:?Exakten Hostcheckout angeben}"
cd "$LUMO_HOST_CHECKOUT"
native_commit="$(python3 -c 'import json; print(json.load(open("config/godot-source.json"))["revision"])')"
python3 "$LUMO_NATIVE_CHECKOUT/tools/cloud/lumo_candidate.py" pck \
  --commit "$native_commit" --output "$LUMO_NATIVE_CANDIDATE"
LUMO_SPLIT_PER_ABI=1 bash scripts/build_unified_apk.sh \
  --repo "$LUMO_NATIVE_CHECKOUT" --native-candidate "$LUMO_NATIVE_CANDIDATE"
```

Die tatsächlichen Optionen zur Wahl eines neuen Arbeitsverzeichnisses und zu
begründeten Kapazitätsbudgets stammen aus `--help` des **exakten nativen
Commits**. Historische Laufzeitpfade oder eine theoretisch verfügbare Cloud
werden nicht vorausgesetzt.

Der vorhandene Android-Bau stellt das Gerüst her, bereitet die bestehenden
Spiele, Sprache und Launcher-Ressourcen vor, verwendet den Lockfile-Vertrag,
baut die getrennten ARM64- und x86_64-APKs und führt die bestehenden
Paket-/PCK-/Signaturprüfungen aus. Die Ausgaben bleiben
`dist/Lumo-Lernen-Neu.apk`, `dist/x86_64/Lumo-Lernen-Neu.apk`,
`APK-VERIFICATION.json`, `BUILD-PROVENANCE.json` und `SHA256SUMS.txt` in
den jeweiligen Ausgabeverzeichnissen.

## Was der neue Import tatsächlich prüft

`scripts/lumo_native_candidate.py` vergleicht den Kandidaten mit dem gesamten
sauberen nativen Git-Checkout: Commit, Tree, Ressourcen, Abhängigkeiten,
vollständige Dateiliste und native Prüfrichtlinie. Das gilt vor und nach dem
Kopieren. Der Host-Pin muss seiner committed Datei entsprechen.

PCK, Sidecar und Quellmanifest benötigen exakte Byteanzahl und SHA-256. Die
Sidecar muss die kanonische Repository-URL, Revision, Tree, Godot-Version und
tatsächlichen Enginehash enthalten. PCK-Header und Engineversion müssen zum
Host passen. Der erfolgreiche Import-/Export-/Startlauf, Originalprüfer und
Laufzeitbericht müssen vollständig zusammenpassen. Die ursprünglichen nativen
Startprüfer werden in einem isolierten Python-Prozess ohne Bytecode-Schreibzugriff
erneut auf die Belege angewendet.

Falsche oder veränderte Dateien, unvollständige Ergebnisse, doppelte JSON-Felder,
symbolische Links in der Übergabe, Zeitüberschreitungen, veränderte Quellen und
andere bereits vorhandene Android-Nativeingaben führen zum Abbruch. Der Import
ersetzt keine abweichende vorhandene Datei. Er schreibt zusätzlich
`build-proof/NATIVE-CANDIDATE-IMPORT.json`, weiterhin mit
`release_accepted: false`.

## Identität und Daten bleiben verbindlich

Der Familien-/Testbau verwendet weiterhin das bestehende Paket
`dev.ullmann.lumo.lumo_lernen.coachpreview` und den bereits vorhandenen
LUMO-Testsignierer mit Zertifikats-SHA-256
`a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702`.
Dies ist keine Play-Produktionssignatur. Es wird kein Ersatzschlüssel erzeugt,
kein Schlüssel fremder Projekte verwendet und kein Schlüsselmaterial ausgegeben.

Vor einem neuen APK-Kandidaten werden
`config/android-version-reservations.json`, aktuelle parallele Zweige und
vorhandene Binärartefakte beider Plattformen erneut geprüft. Eine bereits
belegte Versionsnummer wird nicht mit anderen Binärbytes überschrieben.
Profile, Lernstände, Journale, Belohnungen und Spielstände bleiben im
vorhandenen Upgrade-/Sicherungsverfahren. Eine Geräteinstallation oder
Deinstallation ist kein Bestandteil dieses Importers.

## Kandidat und Veröffentlichung

Ein erzeugtes PCK und eine signierte Test-APK sind prüfbare Artefakte. Ein
erfolgreicher Import, Vertragstest oder Start ist keine vollständige Produkt-
oder Gerätefreigabe. Vollständige GitHub-Prüfung, unabhängige frische GitLab-
Prüfung, passende Originalartefakte, Android-Update-/Backup-/Tour-Nachweise und
die bestehenden Abschluss-/Veröffentlichungsregeln bleiben verbindlich.

Belege werden ihrem tatsächlichen Quellstand und Lauf zugeordnet. Billing,
Quote, fehlende Berechtigungen, Betriebssystemgrenzen und Produktfehler werden
getrennt dokumentiert. Die automatische öffentliche Veröffentlichung und
Produktionsbranches werden durch diesen Anschluss nicht geändert.

## Gezielte Anschlussprüfung

```bash
python3 -m unittest discover -s scripts/tests -p test_lumo_native_candidate.py -v
```

Diese Tests benutzen kleine ausdrücklich synthetische Git-/PCK-Fixtures. Sie
prüfen insbesondere Quellbindung, ursprüngliche Startprüfer, unveränderte
Übernahme und negative Manipulationsfälle. Sie erzeugen keine echte Spiel-,
Grafik-, Android- oder Providerabnahme.

## Gemeinsamer Hoststand aus PR566 und PR567

Der unveränderte Supportzweig aus [PR566](https://github.com/Ullmann27/lumo-lernen/pull/566)
wird mit seinem exakten Kopf
`d7e73163ff3a2cf453af68f383750269848cbfd9` als zweiter Elterncommit in
[PR567](https://github.com/Ullmann27/lumo-lernen/pull/567) übernommen. Der erste
Elterncommit ist `ebf0862bdbcd232392276565204bab69b4c1b48e`. Beide beruhen auf
`7861021b824f32a08d7e2fecbfb9fea4adf65432`. Der Supportzweig selbst und der
aktive PR565-Zweig werden dadurch nicht verändert.

Der gemeinsame Builder unterstützt weiterhin eine Universal-APK mit ARM64 und
x86_64. Für den vorhandenen nativen Kandidaten ist der konkrete Anschluss:

```bash
LUMO_LOCAL_ARM64=0 LUMO_SPLIT_PER_ABI=0 \
  bash scripts/build_unified_apk.sh \
  --repo "$LUMO_NATIVE_REPO" \
  --native-candidate "$LUMO_NATIVE_CANDIDATE"
```

Die beiden LUMO-Pfadvariablen benennen den sauberen exakten nativen Checkout und
dessen vollständigen Kandidatenordner. Der Import akzeptiert nur den bereits
committeten nativen Pin im Host. Ein ARM64-Handykandidat lässt sich über
`LUMO_LOCAL_ARM64=1` auswählen; zwei getrennte Pakete über
`LUMO_LOCAL_ARM64=0 LUMO_SPLIT_PER_ABI=1`. Die bestehende echte Prüfung von
Signatur, Paketkennung, Version, ABI, PCK, Ressourcen und ELF-Ausrichtung bleibt
vor dem zusätzlichen Kandidatenbeleg erhalten.

Der übergeordnete Befehl `scripts/portable-android.sh preview-apk` nimmt in
diesem Stand genau seinen Modus an. Er führt seine bisherigen Prüfungen und
einen erneuten Export aus; der hier dokumentierte Kandidatenimport ist über
`scripts/build_unified_apk.sh` angeschlossen. Es wird keine Weiterleitung des
Kandidatenordners durch den übergeordneten Wrapper behauptet. Das einzelne
Builder-Ergebnis ersetzt dessen Tests oder die vollständige Freigabe nicht.

Die kombinierte gezielte Prüfung bestand am 30. November 2026 mit **86 Tests,
0 Fehlern und 0 übersprungenen Fällen**. Sie umfasst die 55 Supporttests,
29 Importgrenzen und zwei tatsächliche Shell-Weiterleitungstests mit
Befehlsattrappen für ARM64 und Universal. Die vorhandene offizielle
Godot-Datei wurde für den Motoridentitätstest tatsächlich nachgehasht und
unverändert verwendet. Auswahl und Originalprotokolle liegen unter
`docs/evidence/portable-native-handoff-20261130/`. Die kleine Prüfumgebung
ist ausdrücklich kein vollständiger Produktcheckout.

### Übergabe an LUMO Lernen

Der gemeinsame Ausgangspunkt ist PR567 einschließlich beider oben genannten
Eltern. Vor einem neuen Produktbau werden der endgültige korrigierte native
Commit, dessen PCK-/Quellbelege und die dann aktuell freie Buildnummer gemeinsam
festgelegt. In diesem Merge bleiben `fcf371340b027d232197c82fdc7765d93cc39575`
und `0.15.23+2108` erhalten. Die historische Quelle `96a1a23f` wird nicht
reaktiviert. Originalsignatur, bestehende Paketkennung, Ressourcen und
Spielstandverarbeitung werden durch diese Zusammenführung nicht geändert.

Am Prüfzeitpunkt war adb37.0.1 ausführbar, seine Geräteliste jedoch leer;
`/dev/kvm`, Emulator, AVD und Systemimage waren nicht vorhanden. Die
GitLab-Androidtour des historischen Builds2106 scheiterte vor dem Start am
fehlenden KVM-Gerät, die Androidtour2107 wurde nicht ausgeführt. Es liegt damit
aus diesen Läufen kein neuer Androidstart- oder Spielstand-Updatebeleg vor.

Ein späterer x86_64-Emulatorlauf kann Installation, Start und Kernfunktionen der
Universal-APK untersuchen. Er weist weder ARM64-Geräteperformance noch eine
vollständige Gerätefreigabe nach. Ein neuer APK-Bau und diese Laufzeitprüfung
sind in diesem Merge **nicht ausgeführt**; die Gesamtfreigabe bleibt offen.

## Automatischer Flutterstart in einer lokalen ChatGPT-Laufzeit

Beide vorhandenen Build-Einstiege setzen `BOT=true` und
`FLUTTER_SUPPRESS_ANALYTICS=true`, bevor sie Flutter aufrufen. In der geprüften
Flutter-Version 3.44.9 beendet der explizite Botstatus die Erkennung vor dem
Azure-Metadatenzugriff in `packages/flutter_tools/lib/src/base/bot_detector.dart`.
Der vorherige automatische Zugriff wurde von der Laufzeit-Sicherheitsprüfung
abgewiesen. Der Build benötigt keine Instanzmetadaten oder Cloudzugangsdaten.
Es wird weder ein GitHub-/GitLab-Lauf behauptet noch eine Provider-Prüfung
ersetzt. Direkte vorbereitende Flutterbefehle brauchen dieselben beiden
Umgebungsvariablen.

Ein Laufzeitneustart kann lokale Werkzeuge, Caches und noch nicht gesicherte
Prüfausgaben entfernen. Ein beschreibbares Dateivolumen ist kein Nachweis ihrer
dauerhaften Sicherung. Quellen werden deshalb vor langen Läufen auf dem
isolierten Integrationszweig gesichert; fertige Originalbelege und Artefakte
werden gesondert gesichert und nach einer Wiederaufnahme erneut überprüft.
