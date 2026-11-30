# LUMO 2109: gemeinsamer portabler APK-Testkandidat

## Verbindliche Quellidentität

Dieser isolierte Kandidat reserviert `0.15.23+2109` für das vorhandene Paket
`dev.ullmann.lumo.lumo_lernen.coachpreview`. PR565 und die parallelen
2108-Kandidaten bleiben unverändert. Die bisherige Familien-/Testsignatur und
die bestehenden Daten-/Speichermigrationen bleiben erhalten.

| Bezug | Festgelegter Stand |
|---|---|
| Hostzweig | `integration/lumo-portable-apk-20261130`, PR567 |
| Übernommener Hostvorfahr | `b58d2fdf60d22437f9d50acccfe69a99c0cc9cd1` |
| Nativer GitHub-Commit | `bd7f66bcf20ebe05fcdadf5e751acaf7a90785cf` |
| Nativer Git-Tree | `878d95dc966481adec9500482b057a6ba2e3e234` |
| Godot | `4.6.3` |
| Originalzertifikat SHA-256 | `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702` |
| Gesamtfreigabe | **BLOCKED / NOT_RELEASE** |

Der Host erhält den fertigen PCK-Kandidaten ausschließlich über den bereits
geprüften Importvertrag aus PR567. Der Produzent bindet sämtliche echten
PCK-/Source-/Runtime-Dateien; die Android-APK muss genau diese PCK-Bytes enthalten.
Ein noch nicht exportiertes PCK erhält in dieser Reservation keine erfundene
Prüfsumme. Die tatsächliche spätere APK-Provenienz benennt den gebauten Hostcommit.

## Erhaltene parallele Arbeit

Der Vorfahr `b58d2fdf60d22437f9d50acccfe69a99c0cc9cd1` enthält den früheren gemeinsamen
Hostmerge `1bd7c7a8792dd3b8c34c67773021c211062bd890` und die vorhandene
[PR566-Unterstützung](https://github.com/Ullmann27/lumo-lernen/pull/566).
Zusätzlich wird die dort bereits implementierte explizite Flutter-Botkennung
übernommen. Sie verhindert unnötige Cloud-Metadatenabfragen beim lokalen
automatisierten Bau und behauptet keinen GitHub-/GitLab-Prüflauf.

Die Produktion bleibt beim vorhandenen direkten Bauweg:

```bash
LUMO_LOCAL_ARM64=0 LUMO_SPLIT_PER_ABI=0 \
  bash scripts/build_unified_apk.sh \
  --repo "$LUMO_NATIVE_REPO" \
  --native-candidate "$LUMO_NATIVE_CANDIDATE"
```

Das erzeugt die bestehende universelle ARM64-/x86_64-Variante. Der unveränderte
APK-Prüfer kontrolliert tatsächliche Signatur, Paket, Version, SDK, ABI,
Ressourcen und eingebettete native Quellen. `portable-android.sh preview-apk`
besitzt weiterhin keine Kandidatenverzeichnis-Weiterleitung; die obige direkte
Route ist die dafür geprüfte Schnittstelle.

## Ausstehende tatsächliche Prüfungen

Diese Reservation ist kein APK-Bau und kein Android-Lauf. Vollständige
GitHub-/GitLab-Abnahme, tatsächlicher APK-Bau, Installation, sichtbarer Start,
Kernfunktionen, Spielstände/Upgrade und Geräteperformance sind gesondert
nachzuweisen. Die vorhandenen Veröffentlichungsgates bleiben bestehen.

Der native Quellstand erhält sämtliche Produktionsmodelle. Der getrennte
V2-Cockpitprototyp wurde visuell abgelehnt und ist nicht aktiviert. Die
vollständige Flotten-Geometrie- und Sitzkontaktfreigabe bleibt offen.
Ein erfolgreicher PCK-Start würde diese Grenzen nicht aufheben.

Der Versionsabgleich vom `2026-11-30T09:38:27Z` las die aktuellen offenen PRs,
47 LUMO-Integrationsrefs, die jüngsten GitHub-Läufe/Releases und GitLab-Pipelines.
Der parallele lokale Hostzweig verwendete weiterhin 2108; GitLab enthielt
keinen 2109-Zweignamen. Diese nachvollziehbare Reservation schützt den neuen
Quellstand vor einer Verwechslung mit 2108 und muss vor dem tatsächlichen Bau
nochmals gegen neue parallele Arbeit geprüft werden.
