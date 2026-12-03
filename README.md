# LUMO Lernen – Familien-Website (V10 Familientest)

Dieser Zweig enthält nur die fertige, statische Familien-Website. Er hat keine
gemeinsame Historie mit dem App-Quellstand und wird nicht nach `main` gemergt.

- `docs/index.html` – die Seite (Inhalte, Texte und Preise unverändert aus V10, Design modernisiert)
- `docs/img/` – die Originalbilder der Seite als einzelne Dateien
- `docs/media/` – Werbefilm (1280×720) und sein Standbild
- `render.yaml` – Einstellungen für eine Render Static Site (Veröffentlichungsordner `docs`)

Die Seite lädt nichts von fremden Servern und setzt `noindex`: Suchmaschinen sollen
sie nicht aufnehmen. Erreichbar ist sie nur für Personen, die die Adresse kennen.

Veröffentlichung, wahlweise:

1. **Render:** New → Static Site → dieses Repository, Zweig `website-familie`,
   Publish Directory `docs`, Build Command leer (oder New → Blueprint mit `render.yaml`).
2. **GitHub Pages:** Settings → Pages → „Deploy from a branch“ → Zweig `website-familie`, Ordner `/docs`.

Keine Zugangsdaten, Schlüssel oder privaten Adressen in diesem Zweig ablegen.
