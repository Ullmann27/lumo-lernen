# APK-Projektprofil: LUMO Lernen

Stand: 30.11.2026. Verbindlich zusammen mit [APK-Produktion und Auslieferung](docs/APK_PRODUCTION_AND_DELIVERY.md) und den vollständigen Regeln des tatsächlich bearbeiteten Produktzweigs.

## Quelle und richtiger Einstieg

Dieser PR richtet sich an den unten genannten aktiven Produktzweig. Er bleibt
unzusammengeführt; die aktive Quellrevision und vorhandene Kandidatenpins werden
nicht verschoben. Die separate Dokumentationsübernahme in `main` ersetzt diesen
aktuellen Produktstand nicht.

- GitHub: https://github.com/Ullmann27/lumo-lernen
- GitLab-Sicherung/Prüfquelle: https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen (Projekt 88341389).
- Beim Dokumentationsauftrag geprüfter aktiver Arbeitszweig: `fix/lumo-local-output-budget-20261130`, Kopf `083b11b39b15cba265f6ccdad4113b974349ef5e`.
- `main` stand vor dieser reinen Dokumentationsübernahme auf `b24474875fe6eb02d4de01030eab9fa4a4aa6007`. Dieser historische Hauptzweig ist kein Nachweis des aktuellen Produkts. Der Dokumentationsmerge führt keine Produktänderungen aus dem aktiven Zweig zusammen.
- Vor jedem neuen Bau aktuelle Zweige, offene PRs, `config/android-version-reservations.json` und `config/godot-source.json` am tatsächlichen Produktcommit prüfen. Die obigen Köpfe sind eine datierte Bestandsaufnahme, keine automatische Versionswahl.

## Vorhandenes Bau- und Prüfprofil

Der maßgebliche Android-Produzent bleibt `scripts/build_unified_apk.sh` im aktiven Produktzweig. Der native Produzent bleibt `lumo-godot/tools/cloud/lumo_candidate.py`; der Host übernimmt ausschließlich den im Quellstand festgelegten Godot-Pin und vollständige Kandidatenbelege. Konkrete Optionen, Toolchain- und Quellgates stehen im [geprüften Bauprofil](https://github.com/Ullmann27/lumo-lernen/blob/083b11b39b15cba265f6ccdad4113b974349ef5e/docs/architecture/LUMO_CLOUD_APK_BUILD.md). Vor Ausführung dessen aktuelle Fassung lesen.

`scripts/verify_unified_apk.py`, `scripts/verify_test_apk_candidate.py`, Quell-/Ressourcenbelege und die vorhandenen Produktgates bleiben maßgeblich. Der Kandidatenimport oder ein einzelner APK-Bauerfolg ersetzt keine vollständige Provider-, Geräte- oder Produktabnahme.

## Nachgewiesene einzelne APK vom 30.11.2026

| Merkmal | Tatsächlicher Wert |
|---|---|
| Version | `0.15.23+2110`, ARM64-Preview |
| Paket | `dev.ullmann.lumo.lumo_lernen.coachpreview` |
| Hostcommit | `2f8c667041303768eedf3cf308c98bc511a7101e` |
| Eingebetteter Godot-Pin | `9616e292c468cea6022351d0eae527248b30d3bf` |
| Bytes | 738346182 |
| APK-SHA-256 | `1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608` |
| Bestehender Testsignierer, Zertifikat-SHA-256 | `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702` |
| Tatsächlicher Bauanbieter | Lokale Buildumgebung |
| Tatsächlicher Downloadanbieter | Kostenloser Render-Image-Webdienst; vollständiger Rückdownload geprüft |

Der Gesamtbefehl endete nach vollständiger Paketerzeugung mit einem Ausgabekopierfehler. Das unveränderte vollständige Original wurde mit den vorhandenen Paket-, Inhalts-, Herkunfts- und Signaturprüfungen als Testkandidat übernommen. Render übertrug diese Originalbytes und baute die APK nicht erneut. Die neuere aktive Branchspitze ist nicht automatisch in diesem älteren gepinnten Paket enthalten. Eine Fold7-Abnahme und eine vollständige Produktfreigabe sind damit nicht nachgewiesen.

## Download und Sicherung

Die vorhandene Referenz `infra/apk-transfer/` am Commit `348a074425becbf725f34696cccad266cdd27b79` dient der begrenzten, geschützten Übertragung. Ihre feste LUMO-2110-Identität muss für einen anderen Kandidaten gezielt angepasst und erneut geprüft werden. Private Downloadtokens bleiben außerhalb des Repositories. Ein funktionierender Dienst mit noch benötigten temporären APK-Bytes wird nicht für eine Dokumentationsänderung neu bereitgestellt.

Quellhistorie und Originalartefakte unabhängig sichern, vollständige Wiederherstellbarkeit nachweisen und fünf verifizierte aktuelle APK-Versionen gemäß gemeinsamem Standard verwalten. Eine hier gespeicherte Regel beweist keinen aktiven Sicherungsdienst auf dem Handy.
