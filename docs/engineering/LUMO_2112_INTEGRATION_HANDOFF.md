# LUMO 2112 – konsolidierter Testkandidat

Stand: 2026-12-01. Kein Release und keine Gerätefreigabe.

- Flutter-Quellbasis: de09c8ee6d6e725263757726c349470d15bad5bc; Merge eb9175d11be2793813d2e0f76ed310488efa7b73 enthält A/B und Grok, inklusive 55 Sprachdateien.
- Godot: bf49931c0354a4b97c7b35b6dcfa682201c73cd7, Tree 0946a7136d48194c3da65f3903da2561c0f077f1, Godot 4.6.3.
- Build: 0.15.23+2112, bestehendes Preview-Paket und bestehender Testsignierer. 2111 bleibt reserviert.
- Sternenflug, Garagen-Auswahl, zwei Strecken-Actionkandidaten, Nachhilfe, Audio-Text-Zuordnung und Menüregressionen enthalten. Kein Zurückkopieren alter divergierter Grafikzweige.
- Aktuelle Runtime-, Sicht-, Spiel-, Signatur- und Geräteprüfung nicht bestanden/nicht durchgeführt; frühere Prüfergebnisse sind keine Abnahme dieses Commits.
- Nur der vorhandene native Kandidatenproduzent und APK-Builder dürfen bauen. Die Pinänderung betrifft ausschließlich diesen isolierten Kandidaten. Der PCK muss vor Übernahme erfolgreich erzeugt und geprüft werden.
- GitLab-Diagnose muss den unveränderten exakten GitHub-Commit und Tree verwenden und vom CI-Controller unterscheiden. Das ersetzt keine vollständige Spiegelung oder unabhängige Freigabe. Kein Upload in Stores, keine neue Signatur.

```bash
# Beide Repositories zuerst auf die hier gebundene Revision auschecken.
python3 "$NATIVE/tools/cloud/lumo_candidate.py" pck --commit bf49931c0354a4b97c7b35b6dcfa682201c73cd7 --output "$CANDIDATE_DIR"
cd "$HOST"
LUMO_LOCAL_ARM64=1 bash scripts/build_unified_apk.sh --repo "$NATIVE" --native-candidate "$CANDIDATE_DIR"
```

## Korrektur nach GitLab-Job 18534813007

2112 compact-layout recovery: job 18534813007 failed all six compact selection cases because the drawer was shorter than the kart cards (40/76.25/80.57dp versus 72/90dp). The new native pin fcfef4b398e876bc0c7a0805d671e46e1e1681c0, tree 4f0941954ec16de05305285992cef74ac210f498, moves the inspection/parts controls into the navigation row on short wide landscapes and keeps the original card minima and all 24 vehicles. Adds actual safe-area, non-overlap and 48dp touch assertions. The native asset tree is unchanged (fd0d25cfd197bc7fae83e04d000f58fb1c407bc1). Preserve prior failed evidence, version 2112, package/signature and every full regression gate; no runtime or APK acceptance yet.

Der oben dokumentierte alte Pin ist historisch. Der korrigierte Kandidat verwendet ausschließlich den neuen Pin.

## Streckenkorrektur nach Job 18536092201 – 01.12.2026

Laut übermitteltem GitLab-Abschlussbeleg endete Pipeline 3138742587 am 01.12.2026 um 16:27:38 UTC mit Exit 1. Die Fahrzeugauswahl hatte bestanden. Es gab keine APK. Lokal auf Godot 4.6.3 am Ausgangscommit `fcfef4b398e876bc0c7a0805d671e46e1e1681c0` unabhängig reproduziert: beide TrackActionRefresh-Fehler, drei nicht platzierte Elemente. Das private ZIP wurde in dieser Umgebung nicht heruntergeladen.

Der gemeinsame Reparaturcommit ist `eaf73bcee7e65f8c2de7121e483e73f9871f0a93`, Tree `eadd068b9ad1e1e374295f937c8ed4a6e1bc67cd`. Die Auswahl der freien Abschnitte scheiterte nicht an einem zu kurzen Timeout: Auf Holo City blieben vor der Reparatur maximal 86 m am Stück; die neue Rampe benötigt mit Anfahrt und Auslauf 159 m. Der westliche Bogen wurde verbreitert und die Anker bestehender Aktionen wurden neu aufgeteilt. In Crystal Canyon wurden die Kuppe und die Risikokante versetzt. Keine Sicherheitsabstände verkleinert, keine Elemente entfernt, kein Physikparameter geändert. Die alte Rekordversion bleibt gespeichert; ein laufendes Rennen wird nicht an einer überholten Streckenposition fortgesetzt.

Auf beiden Kursen: zwei physisch gesteuerte Runden, je 16 Checkpoints, ohne Rücksetzung. Der Controller löste alle drei neuen Turbofelder pro Kurs tatsächlich aus. Neon-Sprung: Absprunglippe 1840 m, Landung nach rund 39 m auf der Straße. Kristall-Sprung: Lippe 902 m, Landung nach rund 55 m. Beide Landungen blieben innerhalb der vorgesehenen Landestrecke. Separat bestanden: TrackActionRefresh, die 66 Fahrspaßprüfungen, die 11 Abenteuerrouten und 330 Rekord-/Fortsetzungsprüfungen. Originalassets, Familienpaket und Signierer unverändert. Kein Nachweis einer Android- oder Fold7-Abnahme.

Reproduktion im importierten nativen Checkout, ohne APK:
```sh
godot --headless --path . --script res://scripts/tests/kart_track_action_refresh_regression.gd
godot --headless --path . --script res://scripts/tests/kart_courses_driving_regression.gd -- --tracks=holo_city,crystal_canyon
godot --headless --path . --script res://scripts/tests/kart_track_excitement_regression.gd -- holo_city crystal_canyon
```

Vor einem einzelnen 2112-Wiederanlauf denselben Hostcommit und Tree im autorisierten GitLab-Zugang bestätigen, aktiven Controller/Läufe und Render abgleichen und das Originalverfahren samt allen Gates verwenden. Die alten Jobs/Controller nicht überschreiben. 2113 bleibt bis zur erfolgreichen 2112-Abnahme und dem vollständigen relevanten Zweigabgleich gesperrt.

## Rendered menu journey follow-up

GitLab job 18539601879 independently passed TrackActionRefresh, CompactKartSelection, KartPartsFlow, KartMenuViews and KartRecordRevisions, then failed the obsolete hidden-garage assertion in the complete rendered journey at line 80. The actual shared spatial menu keeps the live preview visible and hides setup controls on the landing; Back returns directly from every section. Native 5e3e136ce99c2c44db27152b911281de4909200c updates the rendered regression to these real behaviors, retains all four sizes, physical input, settings, all five pages, snapshots and configured race, and verifies the selected 3D course overview. Compared with eaf73bcee7e65f8c2de7121e483e73f9871f0a93, only two regression files differ; all product files and the entire native assets tree fd0d25cfd197bc7fae83e04d000f58fb1c407bc1 are unchanged. The new regression has not yet been executed. No APK or device acceptance claimed.
