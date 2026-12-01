# LUMO 2113 — release-quality integration audit

No release, no store publication, no main merge. 2112 must finish successfully before 2113 APK production. Existing family package and signer unchanged; direct-distribution work must not switch package or signing implicitly.

## Verified source recovery
- Both 2111 build/export commits are ancestors of this branch: 1407cb669dbd7f3d115bd8ed2457649fdc6d93a0 and b19ae6e02e8d19e521a9eef15f52c0cad941dd4d.
- 2112 host 057d4466e83ab8bd8a057c00f7d2a7ea9b1ef6f0 is preserved.
- Native 2113 d406333c88fd9d4dd701b34ef15bbf46263110ac changes only the rendered Fold pause-layout test watchdog, 180→600s. Assets and scripts trees identical to bf49931c0354a4b97c7b35b6dcfa682201c73cd7.
- GitLab 2112 job 18533994939: native PCK boot PASS (28 checks), JumpTests PASS, KartTests PASS, candidate policy PASS; failed in real-render pause layout at 180s. Retry pipeline 3138589248 uses unchanged product sources and bounded controller-only time budget. No APK verified yet.

## Branch review evidence
- GitHub live ref census before native 2113 creation: 944 host and 412 native branch refs. GitLab projects 88341389 (505), 88341388 (148), 89650561 (381) are private and need separate mirror checks; census is not proof of synchronization.
- Confirmed by GitHub compare: host #550, #566, #573, #574, #577, #555 and current Grok abnahme/media-tool changes are already ancestors; native #233/#234/#235/#236 are already ancestors, including 24 motor voices and 20 tracks.
- Native #252: old 480s import change present; current Jump test uses shared teardown including release_audio; actual 2112 JumpTests PASS. Do not copy obsolete test helper over newer teardown.
- Host #530: newer #588 documented equivalent tutor functionality; current visual tutoring code is newer. #557: original Baby-LUMO conversation avatar and controller present, current playbackRequestRevision guard stronger; verify remaining paths before closing.
- Native checkpoint/team-a-native-preparation-20261201 differs only in historical evidence documents; retain them, do not claim new runtime acceptance.
- Host #571 and native checkpoint/lumo-offline-intro-20261130 are divergent paired cinematic work. Native frame rendering succeeded, but film quality/full release not accepted. Do not enable a black-only handoff or treat it as ready. Needs actual compatible integrated native/host checks and visual acceptance.
- prep/lumo-direct-launch-20261201 integrated into the 2113 history: all five existing file blobs exactly matched its original parent and three new files were absent; all eight source blobs and original file modes copied without overwriting newer work. The direct package and private certificate remain opt-in, never activate in the family preview build. No release signer supplied or created. Full Flutter/Android and direct-channel security checks remain pending.
- Website branches are separate web deliverables, not Android gameplay changes; no silent replacement or deletion.

## Full-history audit
tools/release/audit_release_refs.py inventories every supplied branch/PR ref; groups exact heads, tests ancestry, compares the changed paths of divergent heads against the candidate (file mode and blob SHA). All unresolved differences remain review_required, including historical or unrelated roots. A changed-path match is source evidence, not runtime acceptance. A failed gate must lead to explicit path-by-path review and corrected source, not branch deletion or marking everything integrated.

The script passed a local real-Git fixture for ancestor, identical independently committed patch, conflicting branch, and fail/pass gate behavior. SHA256 b11c0a9e9d7a6a220531c5368a037c6c9d1c8fafce6449e73c8e1dca16d5c4d9. No Flutter or Godot SDK in local audit environment. Full repository audit still required.

## Acceptance
No 2113 APK production until 2112 success and the full relevant-branch review is complete. Require exact native/host pins; complete existing Flutter, Godot, package/signature, device, save/update and provider gates; release-quality evidence and appropriate store/privacy/signing review. Do not represent preparation as a final release.

## 2112 compact selection recovery (new checkpoint)

2113 inherits actual 2112 compact fleet layout correction (c5655a96149054eb8e4e8f21aaed73e7519fe655, native fcfef4b398e876bc0c7a0805d671e46e1e1681c0, tree 4f0941954ec16de05305285992cef74ac210f498). Failure job 18534813007 showed clipped kart cards in six cases; the new shared toolbar frees drawer height and retains all 24 cards and 48/72/90dp minima. Test assertions extended, no bypass. All native assets unchanged. Corrected 2112 pipeline 3138742587 is running; 2113 release audit must be rebound to current heads and no 2113 APK before 2112 success and closure of relevant branch differences.

Earlier audit pipeline 3138657128 applies to older heads only; its results cannot approve this revision.

## Prüflauf am 01.12.2026 (nach dem TrackActionRefresh-Fehler)

**Status: keine APK-Freigabe.** Der übermittelte GitLab-Abschlussbeleg ersetzt die ältere Angabe „running“: 2112-Pipeline 3138742587, Job 18536092201, Exit 1; keine APK. Reproduktion, Reparatur, exakte native Identität und Fahrmessungen: [gemeinsame 2112-Übergabe](LUMO_2112_INTEGRATION_HANDOFF.md). Der 2113-Zweig enthält den reparierten 2112-Host `473d0153515eab6fa8a69be4d6cd8709c4274a9c` als Vorfahren. Die beiden Versionen behalten ihre eigenen Requests und Workflows.

- Beide angegebenen Website-Refs zeigten denselben Tree. Die [Soll-Ist-Matrix](LUMO_2113_WEBSITE_MATRIX.md) trennt Website-Demos, App-Pfade und ausstehende Android-Evidenz.
- Der Werkstatt-Katalogtest verifizierte 238 Führungen (70/59/56/53 pro Schulstufe), darunter nun 18 mit gebundenem interaktivem Modell. Zwei vorhandene Bruchführungen können ein markiertes Stück halbieren, ohne den farbigen Anteil zu verändern. Das 6 + 5-Modell behandelt die Zwischenantwort 10 als noch fehlenden Rest; das neue 8 + 7-Beispiel verwendet 2 und 5. Die Stichprobe des vorhandenen Aufgabengenerators über 238 Fach-/Stufen-/Themenfamilien erzeugte 7.616 Aufgaben ohne Vertragsfehler. Das sind weder eine mathematische Einzelprüfung jeder möglichen Variante noch eine österreichische Lehrplanzertifizierung.
- Der gezielte Test zum Tagesziel prüfte abgewiesene Schreibversuche und erneutes Laden nach erfolgreicher Speicherung. Der Nachhilfeplayer prüfte für 8 + 7 beide Lösungswege. 55 unterschiedliche lokale Audio-Schlüssel entsprechen den 55 vorhandenen M4A-Dateien; sämtliche Audios ließen sich vollständig dekodieren. Das ist keine Hörprüfung des gesprochenen Wortlauts und kein Beleg für vollständige Vertonung.
- Die historische Medienkorrektur `c78ddb27` wurde nach Dateivergleich übernommen. Zehn abgelehnte Bilder bleiben außerhalb der App-Assets. Für die 14 ausstehenden Motive gilt jetzt: ohne die gepinnten Originalreferenzen als Eingaben **und** dokumentierte manuelle Identitätsprüfung keine positive Medienprüfung. Keine Produktion, Credits oder neue Medienfreigabe.
- Je Hostzweig: 57 Export-, 22 Import-Cleanup- und 80 GitLab-Controllerprüfungen lokal bestanden. Kein Gerät, kein Android-Update, keine Signaturprüfung dieser APK. Der lokale Provider-Test erwartet bewusst nicht mehr, dass jede neue APK-Nummer einen neuen Runner-Zweig autorisiert: geprüft werden die exakte Projekt-/Controller-Allowlist, Auslösearten, kein Auto-Abbruch, verbotene Variablenweitergabe und die pauschale Ablehnung anderer Zweige. Die Pipeline-Regeln selbst wurden nicht geöffnet.

### Grundlagen und Grenzen

Der [IES-Leitfaden zum Bruchrechnen](https://ies.ed.gov/ncee/wwc/practiceguide/15) empfiehlt, die Bedeutung von Bruchrechenverfahren verständlich zu machen; das Halbieren markierter Stücke konkretisiert diesen Zusammenhang. Der [IES-Überblick zur Unterrichtsgestaltung](https://ies.ed.gov/rel-pacific/2025/01/faq-5) beschreibt das Verbinden konkreter und abstrakter Darstellungen. Diese Empfehlungen sind keine Wirksamkeitsstudie zu LUMO. Der [österreichische Volksschullehrplan im RIS](https://www.ris.bka.gv.at/GeltendeFassung.wxe?Abfrage=Bundesnormen&Gesetzesnummer=10009275) ist Grundlage für fachliche Einzelzuordnungen; eine vollständige Zuordnung für AT/DE/CH wurde nicht nachgewiesen.

Für eine Store-Freigabe gelten unter anderem die [Google-Play-Familienrichtlinien](https://support.google.com/googleplay/android-developer/answer/9893335) und der [Samsung-Vertriebsleitfaden](https://developer.samsung.com/galaxy-store/distribution-guide.html). Zielaltersgruppen, Datenschutzangaben, Berechtigungen und SDK-Datenflüsse sind am final signierten Store-Build zu prüfen. Samsung verlangt u. a. erfolgreiche Installation, Start, Beenden und Deinstallation; die Familien-Test-APK ist kein zulässiger Ersatz für die fertige Store-Fassung.

GitLab-Projekt/Pipeline/Job-API antworteten aus dieser Umgebung mit HTTP 404, die Webroute mit 403; Render-Dienstinventar mit 401. Der vorhandene separate Render-Adapter war noch auf den 2111-Host gepinnt. Kein Nachweis eines aktuellen Render-Deployments, kein neuer Lauf ausgelöst. GitHub Actions meldete vor Ausführung von Job 142817379508: „The job was not started because your account is locked due to a billing issue.“ Fehlende Provider-Nachweise können nicht durch lokale Ergebnisse ersetzt werden.
