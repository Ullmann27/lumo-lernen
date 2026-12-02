# LUMO-Medienwerkstatt – isolierte Produktionsprüfung (2026-12-01)

Basis: `integration/lumo-grok-20261201` @ `6f386bbc14028a997f1f4cb9f18078d985d406b1`. Inventar: PR #587. Die 14 tatsächlich offenen Motive sind erfasst; das wiederverwendete Büchereibild ist nicht Teil dieses neuen Medienpakets. Figma: https://www.figma.com/design/0JFJoDxz7rZNKVNAvNYqxx?node-id=29-289

Diese Werkstatt liefert Produktionsprompts und ein manuell anzuwendendes Prüfwerkzeug. Sie ändert keine produktiven Assets, Flutter-Routen, Grok-Zweige, Signaturen, Versionsnummern oder CI-Konfigurationen. Der Bildstil sowie die fachliche Mengenneutralität werden von einem Menschen geprüft, nicht vom Skript erkannt. Ein vollständig ausgefüllter Rechtebeleg ersetzt keine tatsächliche rechtliche Prüfung. Keine generierten Produktionsbilder enthalten.

## Lokale Prüfung

Voraussetzungen: Python 3.9 oder neuer und Pillow mit WebP-Unterstützung. Aus dem Repository-Wurzelverzeichnis:

```sh
python -m unittest discover -s tools/learning_media -v
python tools/learning_media/check_media.py --manifest tools/learning_media/manifest.json --provenance tools/learning_media/provenance.json
python tools/learning_media/check_media.py --manifest tools/learning_media/manifest.json --provenance tools/learning_media/provenance.json --require-ready
```

Status `missing`: Bild fehlt. `invalid`: technische Anforderung verletzt. `review_pending`: Bild technisch gültig, jedoch fehlen Prüfnachweise. `evidence_complete`: technische Prüfung und dokumentierte manuelle Nachweise vollständig; keine automatische Produktfreigabe. Mit `--require-ready` endet eine unvollständige Prüfung mit Exit 1. Fehlerhafte Eingaben führen zu Exit 2. Die Größenobergrenze von 160 KiB ist ein neu gewähltes Arbeitsbudget, keine bestehende verbindliche Projektvorgabe.

## Herkunftsnachweis je Asset

In `provenance.json` wird nach der tatsächlichen Produktion und Sichtprüfung genau ein Objekt pro ID aufgenommen: `id`, `sha256` (der finalen WebP-Datei), `tool`, `tool_version`, `prompt`, `rights_basis`, `rights_source_url` (HTTPS), `created_on` (ISO-Datum), `reviewer`, `count_safe`, `style_match`, `rights_reviewed`. Die letzten drei Felder dürfen nur nach tatsächlicher Prüfung `true` sein. Bei neuer Bildversion muss der Hash neu ermittelt und die Freigabe erneut durchgeführt werden. Rechtedokumentation und Originaldateien zusätzlich dauerhaft sichern.

Für Original-LUMO-Motive zusätzlich die tatsächlich beim Erzeugen übergebenen Referenzbilder als `input_reference_blobs` (Pfad → Git-Blob-ID) belegen und `original_identity_reviewed` erst nach einer manuellen Gegenprüfung setzen. Eine passende Stilbewertung oder ein Prompt mit dem Namen des Fuchses allein genügt nicht. Das Werkzeug prüft diese Belege, nicht das Aussehen der Figur.

## Abgrenzung

Kein Runway-Generierungsauftrag ausgelöst (verfügbares Guthaben: ein Credit); keine kostenpflichtige Serienproduktion. Keine Bilder als freigegeben markiert. Bestehende Figma-Website unverändert. Kein neuer APK-Build und kein GitLab-Import durch dieses Paket.
