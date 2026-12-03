# LUMO Lernen – Familien-Website (V10 Familientest)

Dieser Zweig enthält nur die fertige, statische Familien-Website. Er hat keine
gemeinsame Historie mit dem App-Quellstand und wird nicht nach `main` gemergt.

- `docs/index.html` – die Seite (Inhalte und Texte aus V10, Design modernisiert)
- Preise, fest seit 3.12.2026: Gratis-Einstieg 0 €, LUMO Lernen 9,99 € je Monat (Lern-App mit
  Nachhilfelehrer, ohne Spiele), LUMO Lernen + Spiele 14,99 € je Monat. Grundlage in der Seite:
  `stage10` (`learn:999`, `full:1499`). Startangebot und Jahrespreis aus V10 sind entfernt.
  Die Seite verkauft nichts: kein Kauf, keine Zahlung, keine Anmeldung.
- `docs/img/` – die Originalbilder der Seite als einzelne Dateien
- `docs/media/` – Werbefilm (1280×720) und sein Standbild
- `render.yaml` – Einstellungen für eine Render Static Site (Veröffentlichungsordner `docs`)

Die Seite „Anleitung“ (`#anleitung`) beginnt mit den ersten Schritten in der App und den
Einstellungen für Eltern. Dieselben Texte zeigt die App unter „Hilfe“; die App öffnet
genau diese Seite. Wer einen Text ändert, ändert ihn an beiden Stellen.

Die Seite lädt nichts von fremden Servern und setzt `noindex`: Suchmaschinen sollen
sie nicht aufnehmen. Erreichbar ist sie nur für Personen, die die Adresse kennen.

Veröffentlichung, wahlweise:

1. **Render:** New → Static Site → dieses Repository, Zweig `website-familie`,
   Publish Directory `docs`, Build Command leer (oder New → Blueprint mit `render.yaml`).
2. **GitHub Pages:** Settings → Pages → „Deploy from a branch“ → Zweig `website-familie`, Ordner `/docs`.

Keine Zugangsdaten, Schlüssel oder privaten Adressen in diesem Zweig ablegen.
