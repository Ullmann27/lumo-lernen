# NOT_RELEASE — ausdrücklich gekennzeichneter Testdownload

Diese unveränderte, bereits gebaute ARM64-APK wird auf ausdrücklichen Nutzerauftrag als Testkandidat bereitgestellt. Eine vollständige Produktfreigabe folgt daraus nicht. Dieser separate `lumo-test-`-Tag gehört nicht zum `coachpreview-build-`-Familienupdatekanal; es wird kein Latest-Release gesetzt.

## Identität der Originaldatei

- Host: `a834dc6d143f4890c7716a3dfc3185649a8e9687`; Tree `5b9869f70eb80cd98208ea010d9fbdea1d6e09ec`.
- Native Godot-Quelle: `bd7f66bcf20ebe05fcdadf5e751acaf7a90785cf`; Tree `878d95dc966481adec9500482b057a6ba2e3e234`.
- Paket: `dev.ullmann.lumo.lumo_lernen.coachpreview`; Version `0.15.23` / `2109`; ausschließlich `arm64-v8a`.
- Originaldatei: `Lumo-Lernen-Neu.apk`; `738343334` Bytes.
- APK SHA-256: `3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2`.
- PCK SHA-256: `a155e1b96061db709e8ec14d89d1129b23244b7084675eb3e881e311ffed52d4`; `479104212` Bytes.
- Signaturzertifikat SHA-256: `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702`.

Die vier beigefügten Originalberichte stammen unverändert aus diesem Bau. Der Transport prüft die echte APK-Signatur, die kompilierten Paketdaten, die APK- und PCK-Bytes sowie diese Berichte erneut. Vor Veröffentlichung müssen sämtliche hochgeladenen Assets vollständig zurückgelesen und bytegenau bestätigt werden.

## Offene Abnahmen — keine PASS-Behauptung

- **STALE_REQUEST:** Die ursprünglichen Bauaufträge 88/32 stehen im Hoststand weiterhin auf 2108; der Intelligence-Auftrag enthält noch Native `fcf371340b027d232197c82fdc7765d93cc39575`. Sie bestätigen diese 2109-APK nicht. Die Aufträge und `publish:false` bleiben unverändert.
- Reale Android-Installation, Start und vollständige App-Tour dieser Bytes sind nicht abgenommen.
- Upgrade der bestehenden Installation auf 2109, Profile, Spielstände, Belohnungen sowie Sicherung und Wiederherstellung sind nicht abgenommen. Die tatsächlich installierte Ausgangsversion ist hier nicht belegt.
- Vollständige, exakt quellgebundene GitHub- **und** GitLab-Abnahme ist nicht belegt. Frühere Ergebnisse ersetzen diesen Nachweis nicht.
- Die vollständige native Geometrie-, Bild- und Produktfreigabe für `bd7f66` ist nicht erteilt.
- Reale Geräteperformance einschließlich 60 FPS, hörbare Wiedergabe und Touch-Bedienung sind nicht bestätigt. Die Paketprüfung der Sprachdateien ist kein Hörtest.

Alle bestehenden vollständigen Release-Gates bleiben unverändert. Dieser Download ist keine Empfehlung für ein ungeprüftes Familienupdate und keine neue APK-Variante. Die Ausnahme für einen wahrheitsgetreu gekennzeichneten Testkandidaten steht in der nativen [AGENTS.md](https://github.com/Ullmann27/lumo-godot/blob/bd7f66bcf20ebe05fcdadf5e751acaf7a90785cf/AGENTS.md).
