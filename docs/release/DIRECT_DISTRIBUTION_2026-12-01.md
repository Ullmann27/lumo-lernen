# LUMO Direktvertrieb – abgeschotteter Vorbereitungskanal

Stand: 01.12.2026. **Kein APK-Build, keine Storefreigabe, keine Veröffentlichung.**
Ausgangspunkt: `ba28ae6b8466c510cb8fffb29e934d812496bdfd` (Release-Draft PR #579, 0.15.23+2110).

- Der neue Kanal verwendet `dev.ullmann.lumo.lumo_lernen.direct`, eine private unabhängige Release-Signatur und Manifestwert `direct`. Der Familien-/Play-/Samsung-Kanal bleibt unverändert.
- Keine Berechtigung REQUEST_INSTALL_PACKAGES. Der Elternbereich verweist auf den Kaufbeleg/die Käuferbibliothek. Keine automatischen öffentlichen GitHub-Updates.
- Mit externem Keystore, bestätigtem SHA-256-Zertifikat und lokalem Flutter/Android/Godot-Toolchain in sauberer Checkout: `bash scripts/build_direct_apk.sh --native-candidate /absolute/candidate --godot-source /absolute/godot-checkout`. Alternativ frischer Export mittels `--godot`.
- Die vier LUMO_DIRECT_* Schlüsselvariablen und LUMO_DIRECT_CERT_SHA256 werden in der lokalen geheimen Build-Umgebung gesetzt; niemals im Repository, Chat oder CLI-Passwortargument. Vor dem ersten Verkauf Schlüssel/verschlüsseltes Backup eigenständig sichern. Eine öffentliche Testsignatur wird auch bei umgepacktem Keystore abgelehnt.
- Der Builder verwendet die vorhandenen Offline-Voice-, Notice-, PCK-, ABI-, ELF- und Ressourcenprüfungen, zusätzlich den direkten Paket-/Signatur-/Manifestvertrag. Alle Berichte bleiben lokal.
- Die neue Paketkennung installiert neben der bisherigen Test-App; sie überschreibt diese nicht. Migration von Lernständen ausschließlich nach realer Backup-/Importprüfung.
- Bezahldatei ausschließlich im geschützten Verkäuferbereich. Kein GitHub Latest, keine öffentliche APK-URL. Eine einmal erworbene Offline-APK kann kopiert werden; keine Behauptung eines Kopierschutzes. Keine laufenden Abos oder Premium-Entitlements ohne passende Implementierung.
- Vor Veröffentlichung: aktualisierten Flutter/Godot-Integrationspin binden, Rechte und Datenschutz prüfen, externe Anbietersperren des Kandidaten erhalten, Android-Smoketest und Update auf physischem Gerät, Käuferdownload/Vertragsbestätigung/Widerruf prüfen, Eigentümerfreigabe.
- Dieser vorbereitete Quellbranch ist ungebaut; keine Flutter-, Gradle- oder Android-Laufzeitabnahme in dieser Sitzung. Kein Main-Merge und keine automatisierte Veröffentlichung. [skip ci] in der Commit-Nachricht soll unnötige Push-/PR-CI vermeiden.
