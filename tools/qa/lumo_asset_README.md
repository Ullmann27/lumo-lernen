# LUMO Asset-Gate

Python 3.10+ und PyYAML (für die Struktur des Flutter-Pubspecs). Das Prüfwerkzeug ändert keine Projektdateien und startet weder APK-Build noch Netzwerkzugriffe. Es schreibt einen JSON-Befund an den gewählten Ausgabepfad. Das Git-Objektlesen im Pin-Modus fragt nicht nach Zugangsdaten und lädt fehlende Blobs nicht still nach.

```sh
python3 -m unittest discover -s tools/qa -p 'test_lumo_asset_audit.py' -v
python3 tools/qa/lumo_asset_audit.py --kind flutter --root . --json /tmp/lumo-flutter-audit.json
python3 tools/qa/lumo_asset_audit.py --kind godot --root ../lumo-godot --json /tmp/lumo-godot-audit.json
```

## Was genau geprüft wird

- Flutter: YAML-Asset- und Fontdeklarationen, Verzeichnisse einschließlich Groß-/Kleinschreibung und direkter Verzeichnisinhalte, Literale aus Dart und JSON, standardmäßige Flutter-Auflösungsvarianten, `AssetSource`-Pfade und Sprachkataloge. Unterordner werden durch den bloßen Eintrag des Elternordners nicht automatisch paketiert.
- Godot: `res://`-Literale in Produktionsskripten, Szenen, Shadern, JSON und Projektdateien. `.import`-Metadaten müssen auf die passende Eingangsdatei verweisen. Erzeugte `.godot`-Cachepfade werden nicht als fehlende Quelldateien gezählt.
- Dynamische Pfade, alleinstehende UIDs, intern eingebettete Assetdaten und Export-Paketierung werden nicht aufgelöst. „Nicht direkt referenziert“ ist kein Beweis, dass eine Datei entbehrlich ist.
- Optionaler lokaler Bytecheck `--check-materialization`: Ist eine ausgewählte Datei nicht lesbar, leer oder nur ein Git-LFS-Zeiger? Ein positives Ergebnis beweist keine Dekodierung, Funktionsfähigkeit oder tatsächliche Aufnahme ins APK/PCK.
- Für bewusst kleine Test-Fixtures muss eine getrennt bereitgestellte Assetgruppe explizit mit `--assets-root /pfad/zur/assets` angegeben werden. Der Bericht markiert den gemischten Arbeitsstand und bestätigt keinen Release. Sonstige Symlink-Ziele werden nicht durchlaufen. Ein fehlender Dateiinhalt in diesem gemischten Testaufbau bedeutet nicht, dass er in Produktion fehlt.

## Gates

- Standardmäßig Beobachtungsmodus: Berichtet alle Befunde ohne automatisches Abbrechen; Exit 0 bedeutet dann nur, dass der Scan fertig wurde.
- `--mutation-strict` erzeugt Exit 1 bei statischen Problemen oder ungelesenen ausgewählten Quelltexten. Geeignet für neue, absichtlich saubere Teil-Fixtures.
- `--baseline vorher.json` erzeugt Exit 1 bei neuen Kombinationen aus Fehlerart, Pfad, Referenzart und Quelldatei oder bei ungelesenen ausgewählten Quelltexten. Bekannte Befunde bleiben vollständig im Bericht; nur für eine überprüfte projektspezifische Basis verwenden. Ein neuer Referenzort in derselben Datei wird nicht separat als neue Kombination bewertet. Direkte Runtime-Nachweise fehlen weiterhin.

## Exakte Referenzprüfung

`--tree <gitlab.tree.ndjson> --ref <commit>` verwendet einen separat gesicherten rekursiven GitLab-Baum mit Einträgen `[typ,pfad,blob]`. Benötigte Textblobs kommen lokal aus den Git-Objekten, dem gleichen SHA im Workspace oder optional `--overlay /pfad` mit SHA-abgeglichenen GitLab-Blobdateien. Die zwei Inventare und die ursprüngliche Klassifikation liegen im separaten LUMO Quell-Audit-Paket 2134. Nachweise dieses Durchgangs liegen im Prüfartefakt:

- Flutter: `5683098f060a8558daec257edaa724e8a2795839`, 650 ausgewählte Textquellen, 677 aufgelöste Ziele.
- Godot: `b004b1e10034ceff9371d441ef0797b5e5b010a4`, 1.777 ausgewählte Textquellen, 1.945 aufgelöste Ziele, 880 geprüfte Importdefinitionen.
- Beide behalten die vorher kategorisierten statischen Befunde; kein ungelesener ausgewählter Text und keine neue Gate-Abweichung.
- Die Stimmentest-Fixture mit bewusst separat referenziertem Assetordner hat 1.036 Byteprüfungen ohne leere Datei oder LFS-Platzhalter. Darin fehlt jedoch der Menütrack, der im exakten 2134-Stand nachweislich vorliegt: AAC Stereo, 40,0 s, 489.844 Byte, SHA-256 `381c04246652ca716c5389c870033120f5e3f2ab1fd8745cf92b462a78965f06`. Für reproduzierbare Audits sollte die Fixture nicht an die Stelle des Produkt-Bundles treten.

Zwölf isolierte Prüfungen laufen ohne Netzwerk und simulieren u. a. Löschen, falsch geschriebene Dateien und Ordner, unpassende Importquelle, unlesbares Manifest, leere Medien, LFS-Zeiger, neue Problemfälle trotz Baseline und eine entfernte Weltall-Host-Erlaubnis trotz weiterhin vorhandener Szene.
