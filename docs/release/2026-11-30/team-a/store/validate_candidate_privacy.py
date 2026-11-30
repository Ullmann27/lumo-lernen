#!/usr/bin/env python3
"""Validate the self-contained candidate privacy draft without browser/network I/O."""

from collections import Counter
from datetime import datetime, timezone
import difflib
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parent
ORIGINAL_REL = 'docs/release/2026-11-30/team-b/store/privacy-draft-de.html'
BASE_COMMIT = '58759111f3c3d7d4f4cb1e3d3406f8977623a496'
SOURCE_COMMIT = 'f4e5fa752a4d7b5a203338e17d4aed5c56003ce7'
VOID = {'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input',
        'link', 'meta', 'param', 'source', 'track', 'wbr'}
FORBIDDEN = {'script', 'iframe', 'object', 'embed', 'img', 'audio', 'video',
             'source', 'track', 'link', 'base', 'form', 'input', 'button',
             'svg', 'math', 'picture'}


class Page(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.tags = Counter()
        self.elements = []
        self.stack = []
        self.errors = []
        self.declarations = []
        self.title = []
        self.css = []

    def handle_decl(self, decl):
        self.declarations.append(decl.lower())

    def handle_starttag(self, tag, attrs):
        self.tags[tag] += 1
        keys = [key for key, _ in attrs]
        if len(set(keys)) != len(keys):
            self.errors.append('Duplicate attribute on ' + tag)
        self.elements.append((tag, dict(attrs)))
        if tag not in VOID:
            self.stack.append(tag)

    def handle_endtag(self, tag):
        if not self.stack or self.stack[-1] != tag:
            self.errors.append('Unexpected closing tag ' + tag)
            return
        self.stack.pop()

    def handle_data(self, data):
        if self.stack and self.stack[-1] == 'title':
            self.title.append(data)
        if self.stack and self.stack[-1] == 'style':
            self.css.append(data)


def digest(path):
    data = path.read_bytes()
    return {'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest()}


def read_page(path):
    text = path.read_text(encoding='utf-8')
    page = Page()
    page.feed(text)
    page.close()
    return text, page


def main():
    original = ROOT / 'team-b-originals' / ORIGINAL_REL
    candidate = ROOT / 'privacy-candidate-de.html'
    original_text, baseline = read_page(original)
    text, page = read_page(candidate)
    original_manifest = json.loads((ROOT / 'team-b-original-manifest.json').read_text())
    original_identity = original_manifest['files'][ORIGINAL_REL]
    checks = {}
    checks['original_git_bound_copy_unchanged'] = digest(original) == original_identity
    checks['original_commit_bound'] = original_manifest['commit'] == BASE_COMMIT
    checks['html5_doctype'] = page.declarations == ['doctype html']
    checks['balanced_explicit_structure'] = not page.errors and not page.stack
    checks['one_document_head_body_main_title_h1'] = all(
        page.tags[tag] == 1 for tag in ['html', 'head', 'body', 'main', 'title', 'h1'])
    html = [attrs for tag, attrs in page.elements if tag == 'html']
    checks['german_document_language'] = len(html) == 1 and html[0].get('lang') == 'de'
    meta = [attrs for tag, attrs in page.elements if tag == 'meta']
    checks['utf8_charset'] = sum(attrs.get('charset') == 'utf-8' for attrs in meta) == 1
    named_meta = {attrs['name']: attrs.get('content') for attrs in meta if 'name' in attrs}
    checks['responsive_viewport'] = named_meta.get('viewport') == 'width=device-width, initial-scale=1'
    checks['draft_noindex_nofollow'] = named_meta.get('robots') == 'noindex,nofollow'
    checks['meaningful_description'] = 40 <= len(named_meta.get('description', '')) <= 200
    checks['source_commit_metadata'] = named_meta.get('lumo-source-commit') == SOURCE_COMMIT
    checks['meaningful_title'] = ''.join(page.title).strip() == (
        'LUMO Lernen – Datenschutzentwurf des Veröffentlichungskandidaten')
    checks['no_forbidden_active_or_fetch_elements'] = not any(page.tags[tag] for tag in FORBIDDEN)
    checks['no_event_handlers'] = not any(
        name.startswith('on') for _, attrs in page.elements for name in attrs)
    resource_attrs = {'src', 'srcset', 'poster', 'data', 'action', 'formaction', 'manifest', 'ping', 'background'}
    checks['no_resource_attributes'] = not any(
        resource_attrs.intersection(attrs) for _, attrs in page.elements)
    checks['no_http_equiv_refresh_or_other_directives'] = not any('http-equiv' in attrs for attrs in meta)
    checks['no_non_anchor_hrefs'] = not any(
        'href' in attrs and tag != 'a' for tag, attrs in page.elements)
    links = [attrs.get('href', '') for tag, attrs in page.elements if tag == 'a']
    original_links = [attrs.get('href', '') for tag, attrs in baseline.elements if tag == 'a']
    checks['same_five_explicit_source_links'] = links == original_links and len(links) == 5
    checks['source_links_https_only'] = all(link.startswith('https://') for link in links)
    checks['no_embedded_style_attributes'] = not any('style' in attrs for _, attrs in page.elements)
    css = ''.join(page.css)
    checks['original_inline_styles_unchanged'] = page.tags['style'] == 1 and css == ''.join(baseline.css)
    checks['no_css_import_or_url_loads'] = re.search(
        r'@import|url\s*\(|(?:https?:)?//|@font-face', css, re.I) is None
    ids = [attrs['id'] for _, attrs in page.elements if 'id' in attrs]
    checks['unique_ids'] = len(ids) == len(set(ids))
    labels = [label for _, attrs in page.elements
              for label in attrs.get('aria-labelledby', '').split()]
    checks['accessible_section_labels_resolve'] = bool(labels) and all(label in ids for label in labels)
    checks['all_nine_original_sections_retained'] = page.tags['section'] == baseline.tags['section'] == 9
    checks['draft_status_and_open_contact_present'] = all(fragment in text for fragment in [
        'noch nicht veröffentlicht', 'zur Veröffentlichung bestimmte Anschrift',
        'öffentliche E-Mail-Adresse', 'sind noch nicht bestätigt',
        'öffentliche Datenschutzadresse und ein autorisiertes Hostingziel sind noch offen'])
    checks['no_unconfirmed_postal_address_block'] = page.tags['address'] == 0
    checks['fixed_chat_task_speech_boundaries_present'] = all(fragment in text for fragment in [
        'Der externe Chat und die externe Aufgabengenerierung',
        'auch mit früher gespeicherten Einstellungen nicht einschalten',
        'Serverprüfungen, Testantworten und das Aufwecken',
        'Der gesonderte externe Sprachsyntheseweg ist in dieser Fassung fest gesperrt',
        'Statusabfrage und die Anforderung einer Elternautorisierung'])
    checks['retained_unused_old_drafts_explained'] = all(fragment in text for fragment in [
        'verwendet solche KI-Aufgaben nicht als Lernaufgaben',
        'durch diese Sperre nicht automatisch gelöscht'])
    checks['other_data_paths_and_limits_retained'] = all(fragment in text for fragment in [
        'Android-Systemdienst', 'Google ML Kit', 'Freunde und Spielen',
        'Updates:', 'Android-Dokumentanbieter',
        'keine Aussage, dass die gesamte App ohne Netzwerkverbindungen arbeitet'])
    basis = re.compile(r'<section aria-labelledby="basis-title">.*?</section>', re.S)
    checks['inherited_legal_basis_section_unchanged'] = (
        basis.search(text).group() == basis.search(original_text).group())
    diff = ''.join(difflib.unified_diff(
        original_text.splitlines(keepends=True), text.splitlines(keepends=True),
        fromfile='team-b-original/privacy-draft-de.html', tofile='privacy-candidate-de.html'))
    (ROOT / 'privacy-candidate-de.diff').write_text(diff, encoding='utf-8')
    report = {
        'captured_at_utc': datetime.now(timezone.utc).isoformat(),
        'status': 'PASS_STATIC_HTML_AND_PROVENANCE' if all(checks.values()) else 'FAIL',
        'scope': 'Static HTML, metadata, embedded resource paths and original-document binding only. '
                 'No compiler, browser render, network request, public hosting, device, store or new legal review.',
        'team_b_commit': BASE_COMMIT,
        'source_commit': SOURCE_COMMIT,
        'original': digest(original),
        'candidate': digest(candidate),
        'diff': digest(ROOT / 'privacy-candidate-de.diff'),
        'reviewer_notes': digest(ROOT / 'REVIEWER_CANDIDATE_DE_EN.md'),
        'validator': digest(Path(__file__)),
        'checks': checks,
        'passed': sum(checks.values()),
        'failed': [name for name, passed in checks.items() if not passed],
        'structure_errors': page.errors,
        'automatic_resource_loads_declared': 0,
        'script_elements': page.tags['script'],
        'external_source_hyperlinks': links,
        'hyperlink_scope': 'Five unchanged explicit source hyperlinks. They are navigation links, not embedded resources.',
    }
    (ROOT / 'privacy-candidate-validation.json').write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(json.dumps({key: report[key] for key in ['status', 'passed', 'failed', 'candidate']}, ensure_ascii=False))
    return 0 if all(checks.values()) else 1


if __name__ == '__main__':
    raise SystemExit(main())
