# Android-Tour, Upgrade und Backup: vorbereiteter Abnahmeweg

## Status und Quellbezug

Lesende Analyse des gesicherten Hostcommits
08c5286b4ec63f01b538ae65da8f041864b62e7a. Der spätere Wiederherstellungshost ist
63db27f003bc623f5033e1ebfc681d752df582c8. Vor Ausführung dessen tatsächlichen
HEAD und die betroffenen Skriptbytes nochmals binden. Kein Emulator wurde
installiert oder gestartet; keine Android-Tour hat stattgefunden.

Maßgeblicher Ablauf:
.github/workflows/lumo-intelligence-2-0.yml,
.github/probes/modernization_android_tour.py,
.github/probes/lumo_parent_insight_android_probe.py,
.github/probes/lumo_local_backup_android_probe.py,
.github/probes/lumo_intelligence_update_android_probe.py,
tools/android_qa/update_artifact_identity.py,
tools/android_qa/update_preservation.py.

## Konkrete Voraussetzungen

- Aktuelle echte x86_64-APK desselben Hostcommits und desselben geprüften PCK
  zusätzlich zur auszuliefernden ARM64-APK. Der bestehende Buildweg erzeugt
  diese im Paar mit LUMO_LOCAL_ARM64=0 und LUMO_SPLIT_PER_ABI=1.
- Unveränderte BUILD-PROVENANCE.json, SHA256SUMS.txt und vollständige
  SPLIT-APK-IDENTITY.json mit tatsächlicher Paket-/PCK-/Versionsbindung.
- Die Tour fordert x86_64 in provenance.abis; der Upgrade-Vertrag verlangt
  genau ["x86_64"]. ARM64-only erfüllt diese Gates nicht. Keine ABI-Einträge
  umschreiben und keine andere APK als identisch ausgeben.
- Echte alte x86_64-2082-Baseline aus Workflowrun45569841812, Artefakt
  LUMO-EMULATOR-APK-45569841812, mitsamt eigener BUILD-PROVENANCE.json.
  Host6574b19f92abb4f6421fd3074cec09738dc0974a,
  Native62108c0355f860ab9a0a020ecb5f3f941f1032e9.
  Die vorhandene ARM64-2044 ist kein Ersatz für diese Baseline.
- Paket dev.ullmann.lumo.lumo_lernen.coachpreview und bestehendes Testzertifikat
  SHA256a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702.
- Wegwerfbarer eigener API35-Google-APIs-x86_64-Emulator mit tatsächlich
  funktionierendem adb root. Der Backup-Test ist ausdrücklich auf API35,
  ro.kernel.qemu=1 und das fiktive vorher erzeugte Profil LumoTest begrenzt.
- Eigener UI-Test-Venv mit uiautomator2==3.7.0 und Pillow==12.3.0.
  Nach dem Reset wurden uiautomator2, das deutsche Tesseract-Modell und
  glxinfo nicht gefunden. Tesseract eng/osd, Pillow und EGL/GL/Mesa/Pulse
  existieren. Gemeinsames Xvfb:
  /workspace/scratch/2c007901863c/runtime/renderer/usr/bin/Xvfb.
  Kein fremdes Display oder fremder ADB-Transport darf übernommen werden.

## Emulator-Pin und tatsächlich gemessene Downloadgrößen

Der bestehende Diagnosevertrag verlangt Emulator36.3.10.0/build14472402.
Ein unversionierter sdkmanager emulator würde derzeit37.3.10 installieren
und erfüllt diesen Pin nicht.

| Paket | Originalquelle | Archivgröße | Offizielle Prüfsumme |
|---|---|---:|---|
| Linux-Emulator36.3.10/build14472402 | https://dl.google.com/android/repository/emulator-linux_x64-14472402.zip | 320951246 Bytes | SHA256c8ab9ffbc4c2d11c02e06e81a9d9f81970177dc5ab599e3a30eb08a4a5496a67 |
| API35Google APIs x86_64, Revision9 | https://dl.google.com/android/repository/sys-img/google_apis/x86_64-35_r09.zip | 1738815903 Bytes | SDK-SHA10103e6dab21290c4b9d16550a3ce99476f884eef |
| API35AOSP x86_64, Revision2 | https://dl.google.com/android/repository/sys-img/android/x86_64-35_r02.zip | 782404023 Bytes | SDK-SHA12d857d170c0d1b827149565da34b3383e5306f7f |

Das kleinere AOSP-Image ist eine andere System-/UI-Bedingung und kein
stillschweigender Ersatz für den vorhandenen Google-APIs-Vertrag.
Die Zahlen sind aus den offiziellen Metadaten gelesene Downloadgrößen. Entpackter Platz und AVD-Wachstum sind noch
nicht gemessen; vor dem Download zusätzlich reservieren.

Offizielle Quellen:
https://developer.android.com/studio/emulator_archive
https://dl.google.com/android/repository/repository2-3.xml
https://dl.google.com/android/repository/sys-img/google_apis/sys-img2-3.xml
https://dl.google.com/android/repository/sys-img/android/sys-img2-3.xml

## CPU- und Grafikgrenzen

/dev/kvm fehlt. Die aktuelle offizielle Android-Doku bezeichnet -accel off
als sehr langsamen, nicht unterstützten Softwareweg und nennt
ANDROID_I_WANT_MY_TCG=yes als ausdrücklichen Schalter. Das ist kein
KVM-Nachweis. Der tatsächliche Start des gepinnten älteren Emulators bleibt
ungeprüft.

Die kanonische Grafik verwendet -gpu host über Xvfb/Mesa llvmpipe:
DISPLAY auf einen exklusiven eigenen X-Server,
LIBGL_ALWAYS_SOFTWARE=true, GALLIUM_DRIVER=llvmpipe, LP_NUM_THREADS=2.
Der vorhandene Workflow dokumentiert bei SwiftShader konkrete Godot-
Shader-Uniformgrenzen und leere Frames. Deshalb nicht blind auf SwiftShader
wechseln oder weiße/leere Screens als erfolgreichen Start werten.

Der vorhandene Workflow reserviert4096MiB Gast-RAM. Vor dem Reset waren nur
rund5,55GiB verfügbar; nach dem Reset wurden wieder rund8,97GiB gemessen.
Diese Budgets sind flüchtig. Emulator erst nach Abschluss der großen
Host-/Native-Kompilierung seriell starten, RAM/Platte unmittelbar erneut messen.
Alle tmpfs-Mounts teilen den wirklichen RAM. Eine kleinere Gastkonfiguration
wäre eine getrennt zu dokumentierende Diagnose, keine unveränderte CI-Bedingung.

Quellen:
https://developer.android.com/studio/run/emulator-commandline
https://developer.android.com/studio/run/emulator-acceleration
https://developer.android.com/ndk/guides/abis

## Vorbereitung nach Freigabe der großen Pakete

Der vorhandene Helfer akzeptiert ausschließlich vorhandene SDK-Lizenzen,
validiert API/ABI/Tag/Revision und die echten Image-/Userdata-Inputs. Er
nimmt keine Lizenzantworten vor. Er hat600s Gesamtbudget und180s pro
Installationsversuch; diese Grenzen nicht stillschweigend erweitern.

```bash
set -euo pipefail
source /workspace/library-files/lumo-production-a5882150/toolchain/environment.sh
lumo_host=/workspace/library-files/lumo-production-a5882150/host
lumo_qa=/workspace/library-files/lumo-production-a5882150/android-acceptance
mkdir -p "$lumo_qa"
cd "$lumo_host"
python3 tools/android_qa/prepare_system_image.py --api 35 --out "$lumo_qa/system-image" --timeout 600
```

Vor diesem späteren Aufruf die Java-Netzwerkoptionen aus der aktuellen
Umgebung setzen. Den Emulator über sein festes offizielles Archiv mit
SHA256-Prüfung installieren und anschließend tatsächliche -version sowie
source.properties prüfen. Falls der Paketmanager eine andere Emulatorversion
als Abhängigkeit zieht, diesen Befund offen behandeln; keine Metadaten fälschen.

Eigene AVD erzeugen, ohne bestehende AVD zu überschreiben:

```bash
export ANDROID_AVD_HOME=/workspace/library-files/lumo-production-a5882150/android-avd
mkdir -p "$ANDROID_AVD_HOME"
printf 'no\n' | "$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager" create avd \
  --name lumo_api35_a5882150 --package 'system-images;android-35;google_apis;x86_64' \
  --device pixel_5 --path "$ANDROID_AVD_HOME/lumo_api35_a5882150.avd"
```

Kein --force. Das no beantwortet nur die Frage nach einem eigenen Hardwareprofil.
Vor dem Start einen freien eigenen Emulator-Port und ein exklusives Display
verifizieren. Auf der eigenen AVD wäre der Softwareversuch:

```bash
export ANDROID_SERIAL=emulator-5554
export ANDROID_I_WANT_MY_TCG=yes
export LIBGL_ALWAYS_SOFTWARE=true GALLIUM_DRIVER=llvmpipe LP_NUM_THREADS=2
"$ANDROID_HOME/emulator/emulator" -avd lumo_api35_a5882150 \
  -port 5554 -memory 4096 -cores 2 -accel off -gpu host \
  -no-window -no-snapshot -noaudio -no-boot-anim \
  -camera-back none -camera-front none > "$lumo_qa/emulator.log" 2>&1 &
lumo_emulator_pid=$!
printf '%s\n' "$lumo_emulator_pid" > "$lumo_qa/owned-emulator.pid"
```

Der zugehörige eigene Xvfb/Mesa-Server muss vorher tatsächlich als llvmpipe
verifiziert und DISPLAY darauf gesetzt sein. Erst nach beobachtetem vollständigem
Boot die vorhandene Laufzeitidentitätsprüfung ausführen:

```bash
python3 tools/android_qa/emulator_diagnostics.py --out "$lumo_qa/emulator" --verify-emulator --headless
``` Diese Befehle wurden hier nicht ausgeführt. Bei Boot-,
Speicher-, Rendering- oder Zeitfehlern Original-Logs erhalten und nicht
durch eine Pause oder einen leeren Startbildschirm ersetzen.

## Echte Abnahmereihenfolge

Aus genau dem Produktcheckout arbeiten; verify_apk_identity bindet die APK
an git rev-parse HEAD, pubspec, nativen Pin, Zertifikat und echte Hashes.
ANDROID_SERIAL muss auf ausschließlich den eigenen Emulator zeigen.

```bash
set -euo pipefail
export LUMO_CANDIDATE_SOURCE_SHA="$(git rev-parse HEAD)"
export LUMO_NATIVE_START_DIAGNOSTICS=1 LUMO_NATIVE_START_WAIT=35
export LUMO_NATIVE_START_BUDGET=1200 LUMO_ANDROID_SKYPOST_PROBE=1
lumo_x86="$lumo_host/dist/x86_64"
lumo_python="$lumo_qa/venv/bin/python"
mkdir -p "$lumo_qa/tour"
awk '{print $1 "  dist/x86_64/Lumo-Lernen-Neu.apk"}' "$lumo_x86/SHA256SUMS.txt" > "$lumo_qa/ANDROID-TOUR-SHA256SUMS.txt"
"$lumo_python" .github/probes/modernization_android_tour.py \
  --apk "$lumo_x86/Lumo-Lernen-Neu.apk" --provenance "$lumo_x86/BUILD-PROVENANCE.json" \
  --sums "$lumo_qa/ANDROID-TOUR-SHA256SUMS.txt" --out "$lumo_qa/tour"
"$lumo_python" .github/probes/lumo_parent_insight_android_probe.py \
  --apk "$lumo_x86/Lumo-Lernen-Neu.apk" --provenance "$lumo_x86/BUILD-PROVENANCE.json" \
  --sums "$lumo_qa/ANDROID-TOUR-SHA256SUMS.txt" --out "$lumo_qa/tour/parent-insight"
"$lumo_python" .github/probes/lumo_local_backup_android_probe.py \
  --apk "$lumo_x86/Lumo-Lernen-Neu.apk" --provenance "$lumo_x86/BUILD-PROVENANCE.json" \
  --sums "$lumo_qa/ANDROID-TOUR-SHA256SUMS.txt" --out "$lumo_qa/tour/local-backup"
python3 scripts/verify_native_start_diagnostics.py "$lumo_qa/tour/native-starts.json" \
  --out "$lumo_qa/tour/NATIVE-GAME-STARTS.json"
```

Jeder Fehler stoppt die Kette. Vor dem Upgrade nur auf dieser eigenen,
durch die Tour mit LumoTest gefüllten Wegwerf-AVD den Kandidaten entfernen;
kein Deinstallieren während des eigentlichen Upgrade-Schritts:

```bash
set -euo pipefail
test "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1
adb uninstall dev.ullmann.lumo.lumo_lernen.coachpreview
"$lumo_python" .github/probes/lumo_intelligence_update_android_probe.py \
  --baseline "$lumo_qa/baseline/x86_64/Lumo-Lernen-Neu.apk" \
  --candidate "$lumo_x86/Lumo-Lernen-Neu.apk" --out "$lumo_qa/tour/update"
```

Die2082-Baseline samt Originalprovenienz muss vorher unter diesem eigenen
baseline-Verzeichnis verifiziert bereitliegen. Der Workflow nennt diese historische
Artefaktquelle; ihre heutige Verfügbarkeit und tatsächlichen Downloadbytes wurden
in dieser Vorprüfung noch nicht abgerufen. Das Upgrade-Skript installiert
die Baseline, erzeugt durch reale Touch-Eingaben eine gelernte Antwort und
Belohnung, sichert beobachtete Daten, installiert den Kandidaten mit install -r
und fordert unveränderte userId/firstInstallTime sowie erhaltene Lern-/Wallet-
Daten nach Offline-Start, Kart, Neustart und Displaywechsel.

Das Backup-Gate verlangt echte SAF-Dateiauswahl/Export/Import, sichtbare
Erwachsenenbestätigung, Prozessende und Rückkehr mit wiederhergestellten
Einstellungen und Daten. Alle acht verpflichtenden Phasen müssen PASS sein.

## Verbleibende Grenzen

Kein solcher Lauf wurde hier ausgeführt. Es gibt weiterhin keinen Nachweis
für physisches ARM64, Samsung-Scharnierverhalten, Audioausgabe, GPU-Frametimes
oder60FPS. Die modernisierte Tour selbst weist die vollständige Zwei-Runden-
Rennbelohnung als separaten Test aus. Vorhandene weitere Pflichtgates bleiben
verbindlich. Weder Testgrenzen erhöhen noch fehlende Ergebnisse als bestanden
klassifizieren. Die vollständige Dual-Provider-Freigabe bleibt separat.
