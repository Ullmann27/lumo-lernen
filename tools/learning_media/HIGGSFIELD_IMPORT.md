# Import aus Higgsfield

Lokale, heruntergeladene PNG/JPEG/WebP-Dateien werden über eine JSON-Zuordnung (Medien-ID auf lokalen Dateipfad) verarbeitet. Beispiel: {"k3_papier": "/lokaler/export/papier.png"}. Es werden weder Anmeldedaten noch URLs benötigt.

```sh
python tools/learning_media/stage_media.py --manifest tools/learning_media/manifest.json --sources sources.json --output ./media-review
python tools/learning_media/check_media.py --root ./media-review --manifest tools/learning_media/manifest.json --provenance tools/learning_media/provenance.json
python -m unittest discover -s tools/learning_media -v
```

Der Ausgabeordner muss neu sein; die Konvertierung überschreibt keine vorhandenen Bilder. Falsche Bildverhältnisse werden nicht beschnitten. Die Herkunft der Eingangsdatei sowie die SHA-256 der WebP-Datei werden getrennt erfasst. Eine manuelle Stil-, Inhalts-, Mengen- und Rechteprüfung bleibt erforderlich. 19 lokale Tests mit Pillow 12.3.0 bestanden, darunter sieben neue Staging-Tests. Tests verwenden synthetische Fixtures; keine echten Higgsfield-Assets erzeugt oder abgenommen.
