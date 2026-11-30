# LUMO 2109 Größenanalyse – Reviewpaket

Startpunkt: [REPORT.md](REPORT.md).

Dieses Paket dokumentiert die abgeschlossene lesende Analyse der echten APK mit SHA256 3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2. Es enthält keinen APK-/PCK-Patch, keine neu erzeugte APK und keine Freigabe.

- **raw/** enthält vier vollständige, vor dieser Ablage erhaltene Originalstdout-Strings, unverändert gespeichert.
- **derived/REPORTED-MEASUREMENTS.json** enthält ausdrücklich nur berichtete Werte aus weiteren abgeschlossenen Messungen, deren vollständige Originalausgabe nicht separat erhalten war. Diese Datei ist neu verfasst und keine Rohdatendatei.
- **parameters/** enthält eine Beschreibung der bereits ausgeführten Methoden und den exakt erhaltenen gemeinsamen Parserpräfix. Der Präfix ist kein vollständiger Messrunner.
- **sources/SOURCE-BINDINGS.json** nennt konkrete Quellrevisionen, Git-Blob-IDs und URLs.
- **PROVENANCE.json** klassifiziert jede Eingabedatei nach ihrer tatsächlichen Herkunft.
- **DOCUMENTATION-WRITE-RECEIPT.json** protokolliert ausschließlich die Ablage und ihre lesenden Statuskontrollen.
- **FILE-MANIFEST.json** und **SHA256SUMS** sichern die jetzt gespeicherten Dateibytes.

Für diese Ablage wurden keine aufwendigen Größenmessungen wiederholt und keine fehlenden Originallogs rekonstruiert. Ein vollständiger verlustfreier Bau unter 512 MiB ist weiterhin nicht nachgewiesen. Insbesondere wurden das Löwenbeispiel und die 463 Importkonfigurationen nicht in eine erfundene globale Einsparung hochgerechnet.

Root übernimmt die Git-Sicherung. Dieses Paket selbst hat keine GitHub-/GitLab-Refs, Commits oder Uploads verändert.
