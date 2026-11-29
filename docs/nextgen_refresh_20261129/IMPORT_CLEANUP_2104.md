# Eng begrenzte Importbereinigung für Kandidat 2104

Stand: 29. November 2026. Dieser Bericht behandelt den konkreten Exportblocker von Kandidat 2103 und seine Korrektur für den exakt geprüften Godot-Pin von 2104. Er behauptet keinen bereits abgeschlossenen neuen APK-Build.

## 1. Nachgewiesene Ursache

Der Original-Log des [Buildjobs 141391968991](https://github.com/Ullmann27/lumo-lernen/actions/runs/46277055764/job/141391968991) wurde über GitHub gelesen. Am 29.11.2026 um 15:23:34 UTC stoppte `scripts/export_embedded_game.py` nach dem PCK-Export am bestehenden Dirty-Source-Gate mit exakt diesen Restdateien:

```text
M assets/characters/lumo_nextgen_chat3/Lumo-Learning-Animated.glb.import
?? assets/creative/lumo_world/meshy/lumo_house_0.png
?? assets/creative/lumo_world/meshy/market_stall_0.png
```

Der Exporter rief die vorhandene Funktion `cleanup_recovered_imports` bereits auf. Diese Funktion akzeptierte jedoch ausschließlich `76e9da9c572ddfdb050a7e5f7da3479cf8086515` und kehrte beim Kandidatenpin `c8c1ed222f73496290fbb4e0a3a24e13689586a4` sofort zurück. Die vorhandenen Prüfschritte für genau diese drei Importnebenprodukte wurden damit übersprungen. Der abschließende Integritätscheck arbeitete korrekt und verhinderte die weitere Auslieferung.

## 2. Herkunftsnachweis vor der Freigabe

Alle nachstehenden Dateien wurden unabhängig aus den Git-Objekten der drei exakten Revisionen gelesen: Basispin `76e9da9c572ddfdb050a7e5f7da3479cf8086515`, Kandidat 2103 `c8c1ed222f73496290fbb4e0a3a24e13689586a4` und neuer Kandidat 2104 `a67345d72a5c055d56fa4447c964a02deddc564e`.

**Bytezahlen und SHA-256 sind über alle drei Revisionen identisch:**

| Datei | Bytes | SHA-256 |
|---|---:|---|
| `assets/creative/lumo_world/meshy/market_stall.glb` | 3.894.360 | `1ae949b50fc26121c44ff3734eb1d3fd7f4ba5877afc77f1562e73f8a7e3e386` |
| `assets/creative/lumo_world/meshy/lumo_house.glb` | 4.998.144 | `15bea2db7cc6d5e840b6ed6216f4c90f8c110c6c379d6df7c9f2ed50467a12a7` |
| `assets/characters/lumo_nextgen_chat3/Lumo-Learning-Animated.glb` | 6.012.864 | `48801da4e10e297902d493c7d9dab6e2fac2800dd3ee6779d3f98ba6d17ffada` |
| `assets/characters/lumo_nextgen_chat3/Lumo-Learning-Animated.glb.import` | 1.083 | `b65cc6c7fd1ae782c4cf3e0e49106734c4656a6fb6a0974eb6f9bea95ebe73d6` |

Die vorhandene strenge GLB-Auswertung liest genau ein internes PNG aus dem geprüften BufferView. Die normalisierten eingebetteten Nutzdaten des neuen Pins wurden zusätzlich direkt ausgewertet:

| Quelle | PNG-Bytes ohne zulässiges Alignment | SHA-256 der normalisierten PNG-Daten |
|---|---:|---|
| `market_stall.glb` | 3.390.736 | `81950aaa0fd66513833f9eb2eba44281be1b48b87a36fbd007da2b319a0d6031` |
| `lumo_house.glb` | 4.386.624 | `342d0a2c4d3ca46e104ea36fcb685d3efe979bff24ba878e88921d20de715d75` |

Die Implementierung vergleicht die tatsächlichen PNG-Bytes direkt mit den eingebetteten Nutzdaten. Bis zu drei abschließende Alignment-Nullbytes bleiben wie bisher zulässig; andere Unterschiede sind weiterhin ein Fehler.

## 3. Änderung und unveränderte Grenzen

`scripts/lumo_recovered_import_cleanup.py` besitzt jetzt eine explizite, unveränderliche Pinmenge mit genau dem bisherigen Basispin und den beiden oben genannten, geprüften Kandidatenpins. Die bisherige Einzelvergleichsbedingung wird durch eine Mitgliedschaftsprüfung ersetzt. Es gibt keine Präfixfreigabe, keine automatische Nachfahrenfreigabe und keine zusätzliche Git-History-Anforderung im CI.

**Ein späterer anderer Godot-Pin muss weiterhin ausdrücklich nach Prüfung ergänzt werden.** Die tatsächliche Abstammung eines Commits allein erlaubt keine Bereinigung. Damit funktioniert die Regel auch mit einem flachen, exakt gepinnten CI-Checkout.

Die folgenden Schutzmechanismen bleiben erhalten:

- Der Exporter arbeitet mit der konfigurierten exakten Revision und verweigert das Ersetzen uncommitteter Quellen.
- Die konfigurierte Godot-Version wird vor dem Import geprüft; der neue Prozessfall mit 4.6.4 statt 4.6.3 wird vor dem Import abgewiesen.
- Ausschließlich die zwei exakt benannten, neu erzeugten World-PNGs können entfernt werden. Vorher vorhandene Dateien und unbekannte Namen bleiben erhalten.
- Die zugrunde liegenden GLBs müssen getrackt, reguläre Dateien und bytegenau identisch zu den vorhandenen Größen-/Hashvorgaben sein.
- Die extrahierten PNGs müssen vollständig mit dem geprüften internen PNG übereinstimmen. Symlinks und unsichere Pfade werden abgewiesen.
- Bei der Lernfiguren-Importdatei ist ausschließlich eine syntaktisch gültige neue UID unmittelbar nach `type="PackedScene"` erlaubt. Nach deren Entfernung muss der vollständige Rest exakt dem getrackten Original entsprechen; schon ein geänderter Importparameter verhindert jede Bereinigung dieses Prüfsatzes.
- Der vollständige Entfernungssatz wird validiert, bevor die erste Datei entfernt oder das Originalmetadatum zurückgeschrieben wird.
- Bereinigung erfolgt nach dem Export. Das PCK enthält dadurch weiterhin die importierten Ressourcen.
- Der abschließende `git status --porcelain`-Check und seine harte Ablehnung verbleibender Änderungen wurden nicht geändert.

Es gibt keine generische Git-Rücksetzung und kein Löschen unbekannter Arbeitsdateien. `source.revision` wird nicht umetikettiert.

Zusätzlich schließt `scripts/export_embedded_game.py` die PCK-Lesedatei nach der Hashberechnung jetzt mit einem `with`-Block. Der neue vollständige Exporttest hatte zuvor eine `ResourceWarning` für diesen offenen Stream sichtbar gemacht. Die berechnete Provenienz und alle Prüfbedingungen bleiben gleich.

## 4. Tatsächlich ausgeführte Regressionen

Vor der Korrektur bestanden die beiden bestehenden Testsammlungen **60 Tests**. Die neue gezielte Wiederholungsprüfung scheiterte anschließend erwartungsgemäß mit beiden Kandidatenpins: Die generierte UID blieb stehen. Dieser negative Vorher-Nachweis wurde protokolliert.

Nach der Korrektur bestehen **71 Testmethoden**: 14 im spezifischen Cleanup-Test und 57 im Exporttest. Hinzugekommen sind elf Methoden mit weiteren parametrisierten Fällen. Der abschließende Lauf vom 29.11.2026 endete nach 3,059 Sekunden mit `OK` und Exitcode 0:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -W error::ResourceWarning -m unittest \
  scripts.tests.test_recovered_import_cleanup \
  scripts.tests.test_export_embedded_game
```

Geprüft wurden insbesondere beide exakten neuen Pins, Wiederholbarkeit, unbekannte und nur ähnlich aussehende Pins, veränderte PNG-Daten, jeder der drei veränderten GLBs, sechs unzulässige Importmetadatenvarianten, vorhandene/zusätzliche Dateien und Symlinks.

Vier neue Exportfälle führen den tatsächlichen Exporter mit temporären Git-Repositories und einem **kontrollierten ausführbaren Importer-Testprozess** aus. Sie beweisen den erfolgreichen Ablauf einschließlich erneutem Export, das Vorhandensein der Importressourcen beim Packschritt, die weiterhin greifende finale Dirty-Source-Ablehnung einer unbekannten Datei, die vollständige Ablehnung geänderter Importparameter und den Versionsabbruch vor dem Import. Der kontrollierte Prozess ist kein echter Godot-Renderer und kein APK-Nachweis.

### Enger zusätzlicher Versuch mit echter Engine

Ein isolierter Import der drei Original-GLBs mit Godot 4.6.3 unter `/tmp/lumo-recovered-actual-f7wk1z_r` wurde durch Signal 9 (`SIGKILL`, Rückgabecode -9) beendet. Dieser Versuch wird **nicht** als erfolgreicher vollständiger Engine-Import gezählt und wurde nicht erneut gestartet.

Vor dem Abbruch waren die Haus-PNG und die echte Änderung der Lernfiguren-Importdatei vorhanden. Deren Git-Diff zeigte ausschließlich die neue Zeile `uid="uid://d14knqv7ykxll"` direkt nach `type="PackedScene"`; das bestätigt die erwartete Änderungsform am echten Original. Die Ursache des Signals wurde hier nicht nachgewiesen. Die vollständige gemeinsame Import-/Exportprüfung bleibt Bestandteil der neu zu startenden APK-Kette.

## 5. Dateien und Übergabe

Geändert wurden ausschließlich:

- `scripts/lumo_recovered_import_cleanup.py`
- `scripts/export_embedded_game.py`
- `scripts/tests/test_recovered_import_cleanup.py`
- `scripts/tests/test_export_embedded_game.py`
- dieser Bericht

Unveränderte vollständige lokale Testprotokolle liegen zur Übernahme durch die Integrationsleitung unter `/tmp/lumo-recovered-pin-red.log` und `/tmp/lumo-recovered-pin-final.log`; das Protokoll des abgebrochenen echten Importversuchs unter `/tmp/lumo-recovered-actual-import.log`. Diese temporären Pfade sind keine dauerhaften externen Nachweislinks.

Version, Godot-Request-Pin, Workflow, Commit, Signierung, Android-Tour und Veröffentlichung werden von der Integrationsleitung weitergeführt. Der hier geprüfte Fix ist bereit für deren Sicherung und die vollständige APK-Kette mit Godot `a67345d72a5c055d56fa4447c964a02deddc564e`.
