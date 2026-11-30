#!/usr/bin/env python3
"""Verify documentary identities and field limits; does not certify the app."""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from collections import Counter
from html.parser import HTMLParser
from pathlib import Path


class PageInspection(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.lang = None
        self.title_count = 0
        self.external_loads: list[str] = []
        self.scripts = 0
        self.viewport = False

    def handle_starttag(self, tag: str, attributes: list[tuple[str, str | None]]) -> None:
        attrs = dict(attributes)
        if tag == "html":
            self.lang = attrs.get("lang")
        if tag == "title":
            self.title_count += 1
        if tag == "script":
            self.scripts += 1
        if tag == "meta" and attrs.get("name") == "viewport":
            self.viewport = True
        for key in ("src", "srcset"):
            if attrs.get(key):
                self.external_loads.append(str(attrs[key]))
        if tag == "link" and attrs.get("rel") == "stylesheet":
            self.external_loads.append(str(attrs.get("href")))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pub-cache", type=Path)
    args = parser.parse_args()
    here = Path(__file__).resolve().parent
    root = here.parents[4]
    failures: list[str] = []
    checked: dict[str, object] = {}

    def require(condition: bool, message: str) -> None:
        if not condition:
            failures.append(message)

    assets = json.loads((here / "asset_inventory.json").read_text())
    extra = json.loads((here / "outside_assets_media_inventory.json").read_text())
    evidence = json.loads((here / "asset_evidence_index.json").read_text())
    deps = json.loads((here / "dependency_inventory.json").read_text())
    texts = json.loads((here / "dependency_license_texts.json").read_text())["texts"]
    copy = json.loads((here / "store_copy.json").read_text())
    require(len(assets["host"]) == 677, "Host inventory count changed.")
    require(len(assets["native"]) == 3424, "Native inventory count changed.")
    require(len(extra["entries"]) == 1609, "Outside-assets inventory count changed.")
    for label, entries in [("host", assets["host"]), ("native", assets["native"])]:
        paths = [entry["path"] for entry in entries]
        require(len(paths) == len(set(paths)), f"Duplicate {label} inventory paths.")
        require(all(re.fullmatch(r"[a-f0-9]{40}", e["git_blob"]) for e in entries),
                f"Invalid {label} Git blob identity.")
    verified_host = 0
    for entry in assets["host"]:
        file = root / entry["path"]
        if not file.is_file():
            failures.append(f"Missing materialized host asset: {entry['path']}")
            continue
        data = file.read_bytes()
        blob = hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest()
        require(blob == entry["git_blob"], f"Host blob differs: {entry['path']}")
        require(len(data) == entry["source_bytes"], f"Host size differs: {entry['path']}")
        verified_host += int(blob == entry["git_blob"])
    checked["host_assets_verified_against_pinned_git_blob"] = verified_host
    checked["native_assets_metadata_only"] = len(assets["native"])
    checked["outside_assets_media_metadata_only"] = len(extra["entries"])
    checked["evidence_documents"] = len(evidence["documents"])
    require(any(e["path"] == "assets/fonts/OFL.txt" for e in evidence["documents"]),
            "Nunito OFL evidence is missing.")

    lock = (root / "pubspec.lock").read_text()
    lock_versions = {}
    for match in re.finditer(r"^  ([a-z0-9_]+):\n((?:    .*\n|\n)+)", lock, re.M):
        version = re.search(r'^    version: ["\x27]?([^"\x27\n]+)', match.group(2), re.M)
        if version:
            lock_versions[match.group(1)] = version.group(1).strip()
    records = {p["name"]: p["version"] for p in deps["packages"]}
    require(records == lock_versions, "Dependency inventory differs from the current lock.")
    require(len(records) == 103, "Expected 103 exact lock packages.")
    for digest, entry in texts.items():
        data = entry["text"].encode("utf-8")
        require(hashlib.sha256(data).hexdigest() == digest, f"License text hash differs: {digest}")
        require(len(data) == entry["bytes"], f"License text size differs: {digest}")
    hosted = [p for p in deps["packages"] if p["source"] == "hosted"]
    for package in hosted:
        require(package.get("license_sha256") in texts, f"Missing license: {package['name']}")
        require(package.get("cached_archive_hash_matches_lock") is True,
                f"No recorded archive match: {package['name']}")
    if args.pub_cache:
        matched = 0
        for package in hosted:
            folder = f"{package['name']}-{package['version']}"
            license_file = args.pub_cache / "hosted" / "pub.dev" / folder / "LICENSE"
            hash_file = args.pub_cache / "hosted-hashes" / "pub.dev" / (folder + ".sha256")
            valid = (license_file.is_file() and hash_file.is_file()
                     and hashlib.sha256(license_file.read_bytes()).hexdigest() == package["license_sha256"]
                     and hash_file.read_text().strip() == package["archive_sha256"])
            require(valid, f"Cached package evidence differs: {folder}")
            matched += int(valid)
        checked["cached_hosted_archives_and_license_files_verified"] = matched
    engine = next(p for p in deps["packages"] if p["name"] == "sky_engine")
    require(hashlib.sha256((here / "flutter_engine_LICENSE.txt").read_bytes()).hexdigest()
            == engine["license_sha256"], "Engine license aggregate differs.")
    checked["lock_packages"] = len(records)
    checked["hosted_license_expressions"] = dict(Counter(p["license"] for p in hosted))

    lengths = {}
    for locale, content in copy["locale_content"].items():
        lengths[locale] = {key: {"characters": len(value), "utf8_bytes": len(value.encode("utf-8"))}
                           for key, value in content.items() if isinstance(value, str)}
        require(len(content["title"]) <= 30, f"{locale}: Play title too long.")
        require(len(content["short_description"]) <= 80, f"{locale}: Play short text too long.")
        require(len(content["full_description"]) <= 4000, f"{locale}: Play description too long.")
        require(len(content["title"].encode("utf-8")) <= 100, f"{locale}: Samsung title too long.")
        require(len(content["full_description"].encode("utf-8")) <= 4000,
                f"{locale}: Samsung description too long.")
    checked["copy_lengths"] = lengths
    page = PageInspection()
    page.feed((here / "privacy-draft-de.html").read_text())
    require(page.lang == "de" and page.title_count == 1 and page.viewport, "Privacy page metadata.")
    require(page.scripts == 0 and not page.external_loads, "Unexpected external HTML resource.")
    checked["privacy_page"] = {"language": page.lang, "scripts": page.scripts,
                               "external_resource_loads": page.external_loads,
                               "visual_browser_review": "not_performed",
                               "publication": "not_performed"}
    source_snapshot = json.loads((here / "final_source_hashes.json").read_text())
    verified_sources = 0
    source_paths = [entry["path"] for entry in source_snapshot["files"]]
    require(len(source_paths) == len(set(source_paths)), "Duplicate final source paths.")
    for entry in source_snapshot["files"]:
        source_file = root / entry["path"]
        valid = source_file.is_file()
        if valid:
            data = source_file.read_bytes()
            valid = (len(data) == entry["bytes"]
                     and hashlib.sha256(data).hexdigest() == entry["sha256"])
        require(valid, f"Frozen source differs: {entry['path']}")
        verified_sources += int(valid)
    checked["frozen_source_files_verified"] = verified_sources
    checked["source_snapshot_head_at_read"] = source_snapshot["head_at_read"]
    report = {"audit_date": "2026-11-30", "checks": checked, "failures": failures,
              "status": "passed" if not failures else "failed",
              "scope": "Document consistency, exact source identities and field lengths only.",
              "not_verified": ["Android runtime", "final APK/AAB/PCK inclusion",
                               "native network behavior", "complete rights clearance",
                               "public privacy URL", "store approval"]}
    (here / "VALIDATION.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
    print(json.dumps({"status": report["status"], "checks": checked, "failures": failures},
                     ensure_ascii=False, indent=2))
    return 0 if not failures else 1


if __name__ == "__main__":
    sys.exit(main())
