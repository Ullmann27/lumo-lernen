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
