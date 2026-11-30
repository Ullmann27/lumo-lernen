# LUMO Android-Toolchain: geprüfte Wiederherstellung

## Tatsächlicher Abschluss

Die zweite Installation nach dem Laufzeitreset ist abgeschlossen. Maßgeblich sind
RESTORATION-CHECKPOINT.json (status ready) und toolchain-ready.json. Java, javac,
Gradle, aapt2, apksigner, D8 und adb wurden tatsächlich ausgeführt. Der exakte
NDK hat eine kleine ARM64/API24-Bibliothek kompiliert und gelinkt; llvm-readelf
bestätigt AArch64/DYN. Dies ist keine APK- oder Geräteabnahme.

Eigener Pfad:
`/workspace/library-files/lumo-production-a5882150/toolchain`

Die früher bereits gefüllte Kopie ging beim Reset verloren. Die Ursache des
Runtime-Resets ist nicht gesichert. Diese lokalen Dateien deshalb zusammen mit
dem Wiederaufnahmezustand extern sichern; ihr Vorhandensein ist keine
GitHub-Sicherung.

## Direkt verwenden

```bash
source /workspace/library-files/lumo-production-a5882150/toolchain/environment.sh
```

Das setzt JAVA_HOME, ANDROID_HOME/ANDROID_SDK_ROOT, ANDROID_NDK_HOME,
ANDROID_USER_HOME, GRADLE_HOME, TMPDIR und PATH. Es startet nichts und
überschreibt weder GRADLE_USER_HOME noch PUB_CACHE oder ein Heap-Budget.

## Originaldownloads und feste Identitäten

| Bestandteil | Originalquelle | Prüfsumme |
|---|---|---|
| Temurin JDK17.0.21.1+2 | https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz | SHA256: 0b0ac5eab6db6abaec68c9913bcddb31321e5da411c45073d520d9c125e6f7b4 |
| Gradle9.1.0 | https://services.gradle.org/distributions/gradle-9.1.0-bin.zip | SHA256: a17ddd85a26b6a7f5ddb71ff8b05fc5104c0202c6e64782429790c933686c806 |
| NDK28.2.13676358 / r28c | https://dl.google.com/android/repository/android-ndk-r28c-linux.zip | SDK-Metadaten-SHA1: a7b54a5de87fecd125a17d54f73c446199e72a64 |
| Build Tools36.0.0 | https://dl.google.com/android/repository/build-tools_r36_linux.zip | SDK-Metadaten-SHA1: b0b6376977657e8ad9b969bacf4093601da2c6fb |
| Android Platform36, Revision2 | https://dl.google.com/android/repository/platform-36_r02.zip | SDK-Metadaten-SHA1: 2c1a80dd4d9f7d0e6dd336ec603d9b5c55a6f576 |
| Command-line Tools19.0 | https://dl.google.com/android/repository/commandlinetools-linux-13114758_latest.zip | SDK-Metadaten-SHA1: 5fdcc763663eefb86a5b8879697aa6088b041e70 |

JDK-Archiv: 193630735 Bytes. Gradle-Archiv: 134528013 Bytes.
NDK-Archiv: 722261334 Bytes. Build-Tools-Archiv: 63737259 Bytes.
Google veröffentlicht im verwendeten SDK-Repository SHA1; diese Angaben sind
keine erfundenen SHA256-Werte. Die Android-Installation erfolgte durch den
offiziellen SDK-Manager, nicht durch selbst erfundene Paketverzeichnisse.

Quellen:
https://gradle.org/release-checksums/
https://services.gradle.org/distributions/gradle-9.1.0-bin.zip.sha256
https://dl.google.com/android/repository/repository2-3.xml

Die aktuellen offiziellen Android-Archivmetadaten sind separat in
android-official-package-sources.json festgehalten.

## Erneut herstellen

1. Exklusiven eigenen Zielpfad und verfügbaren ext4-/RAM-Speicher prüfen.
   Kein bestehendes oder fremdes Verzeichnis überschreiben.
2. Die gesicherten Originaldateien restore_toolchain.py und
   install_ndk_for_build.original.sh nach toolchain/evidence zurückholen.
   Der NDK-Helfer stammt unverändert aus Host08c5286b4ec63f01b538ae65da8f041864b62e7a.
   SHA256: 1a7ead97b724237ade1ce938822240a482c1c5dbc8190e340c53cdf140725fe0.
3. Die eigenen leeren Unterverzeichnisse downloads, tmp, user-home,
   android-user-home, sdk und evidence vorbereiten. Das Wiederherstellungsskript
   erwartet einen frischen Zielstand; es löscht oder ersetzt keinen alten SDK.
4. Voraussetzung des Skripts sind die weiterhin vorhandenen originalen
   cmdline-tools/latest, platforms/android-36, platform-tools und licenses unter
   /workspace/scratch/4b4db79c455b/toolchain/sdk. Diese werden kopiert, niemals
   verändert. Die Platform Tools bleiben dabei bewusst37.0.1. Fehlt diese
   Originalquelle oder fehlen vorhandene akzeptierte Lizenzen, zuerst stoppen.
   Nicht stillschweigend neue Lizenzantworten geben.
5. Ausführen:

```bash
python3 /workspace/library-files/lumo-production-a5882150/toolchain/evidence/restore_toolchain.py
```

Das Skript lädt JDK und Gradle ausschließlich aus den festen Originalquellen,
prüft beide SHA256, entpackt sicher und verwendet den offiziellen SDK-Manager
für build-tools;36.0.0 sowie den unveränderten NDK-Helfer. Jeder nützliche Schritt
aktualisiert RESTORATION-CHECKPOINT.json. Downloads/Installationen laufen
sequenziell. Java ist auf384MiB Heap und zwei aktive Prozessoren begrenzt.

## Java-Netzwerk

Java übernimmt die bereitgestellten HTTPS_PROXY-/SSL_CERT_FILE-Einstellungen
nicht automatisch. Die private java-network-cacerts enthält die unveränderten
JDK-Vertrauensanker plus exakt das von der Laufzeit bereitgestellte öffentliche
CA-Zertifikat. TLS-Prüfung bleibt aktiv. java-network-options.json nennt die
erfolgreichen JVM-Parameter.

Nach jedem Reset Proxy-Port und Plattform-CA neu aus der aktuellen Umgebung
ableiten. Alte localhost-Ports nicht wiederverwenden; keine Zertifikatsprüfung
abschalten. Fremde Truststores bleiben unverändert.

Die Lizenzdateien sind nach der Installation bytegleich; die Abschlussprobe
prüft dies erneut. Flutter, Pub, Maven und Emulator werden vom Skript nicht
gestartet. Für spätere autorisierte Flutter-Aufrufe hat Root BOT=true und
FLUTTER_SUPPRESS_ANALYTICS=true festgelegt; keine Metadatenendpunkte aufrufen.

## Klein halten und sichern

Für den nächsten externen Checkpoint genügen environment.sh,
RESTORATION-CHECKPOINT.json, toolchain-ready.json, restore_toolchain.py,
install_ndk_for_build.original.sh, android-official-package-sources.json,
java-network-options.json, licenses-original-sha256.json und die kleinen
Versions-/Compilerlogs. Keine Toolchain-Binaries oder Archive in Git einchecken.
