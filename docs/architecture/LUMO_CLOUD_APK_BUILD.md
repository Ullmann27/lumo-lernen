# Gemeinsamer nativer LUMO- und Android-Bauweg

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
