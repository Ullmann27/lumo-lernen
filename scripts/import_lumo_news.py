#!/usr/bin/env python3
"""Append an already reviewed issue to the bundled offline library (editorial build step)."""
import argparse
import datetime as dt
import hashlib
import json
from pathlib import Path
import tempfile

import fitz
from PIL import Image


def append_issue(path, destination, number, date, title):
    if not 1 <= number <= 999 or not title.strip():
        raise ValueError("Ausgabe braucht Nummer 1–999 und Titel")
    date = dt.date.fromisoformat(date).isoformat()
    raw_pdf = path.read_bytes()
    if len(raw_pdf) > 24 * 1024 * 1024:
        raise ValueError("PDF größer als 24 MiB")
    digest = hashlib.sha256(raw_pdf).hexdigest()
    destination.mkdir(parents=True, exist_ok=True)
    master = destination / "catalog.json"
    old = json.loads(master.read_text("utf-8")) if master.exists() else {"schema": 1, "issues": []}
    if old.get("schema") != 1 or not isinstance(old.get("issues"), list):
        raise ValueError("Unbekannter Katalog")
    expected = [entry["number"] for entry in old["issues"]]
    if expected != list(range(1, len(expected) + 1)) or number != len(expected) + 1:
        raise ValueError("Archiv bleibt unverändert: nur die nächste freie Ausgabe anhängen")
    records = []
    with tempfile.TemporaryDirectory(prefix="lumo-news-", dir=destination.parent) as temp:
        staging = Path(temp)
        with fitz.open(stream=raw_pdf, filetype="pdf") as doc:
            if doc.needs_pass or not 1 <= doc.page_count <= 40:
                raise ValueError("Nur vollständige, unverschlüsselte PDFs mit 1–40 Seiten")
            for i, page in enumerate(doc, 1):
                name = f"w{number:03d}_p{i:02d}.jpg"
                if (destination / name).exists():
                    raise ValueError(f"{name} existiert bereits")
                text = page.get_text(sort=True).strip()
                if len(text) < 10:
                    raise ValueError(f"Seite {i} enthält keinen lesbaren Text")
                records.append(text)
                scale = min(1100 / page.rect.width, 1550 / page.rect.height)
                pic = page.get_pixmap(matrix=fitz.Matrix(scale, scale), alpha=False)
                Image.frombytes("RGB", (pic.width, pic.height), pic.samples).save(
                    staging / name, quality=82, optimize=True
                )
        old["issues"].append({"number": number, "date": date, "title": title.strip(),
                              "pdf_sha256": digest, "pages": records})
        proposal = staging / "catalog.json"
        proposal.write_text(json.dumps(old, ensure_ascii=False, indent=2) + "\n", "utf-8")
        new_images = []
        try:
            for img in sorted(staging.glob("*.jpg")):
                out = destination / img.name
                # Exclusive creation preserves any published page byte-for-byte.
                with out.open("xb") as target:
                    new_images.append(out)
                    target.write(img.read_bytes())
            proposal.replace(master)
        except Exception:
            for img in new_images:
                img.unlink(missing_ok=True)
            raise
    print(f"Woche {number:02d}: {len(records)} Seiten; SHA-256 {digest}")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("pdf", type=Path)
    cli.add_argument("--assets", required=True, type=Path)
    cli.add_argument("--number", required=True, type=int)
    cli.add_argument("--date", required=True)
    cli.add_argument("--title", required=True)
    args = cli.parse_args()
    append_issue(args.pdf, args.assets, args.number, args.date, args.title)
