"""Identify only the actual, optional first-run Lumo introduction."""
from __future__ import annotations

import re

INTRO_TITLES = frozenset((
    'Hallo, ich bin Lumo!', 'Wähle ein Fach', 'Ich helfe dir',
    'Sammle Sterne', 'Und dann: Spielen!',
))


def intro_skip_target(nodes: list[dict], package: str) -> tuple[int, int] | None:
    """Require the intro's title and one enabled, clickable app-owned Skip.

    Never dismiss a system dialog, an ordinary welcome screen, or a race
    preview merely because it contains a similarly named control.
    """
    def captions(node):
        return {line.strip() for key in ('text', 'content-desc')
                for line in (node.get(key) or '').splitlines() if line.strip()}

    app = [node for node in nodes if node.get('package') == package
           and node.get('visible-to-user') != 'false']
    if not any(captions(node) & INTRO_TITLES for node in app):
        return None
    targets = set()
    for node in app:
        if ('Überspringen' not in captions(node)
                or node.get('enabled') != 'true'
                or node.get('clickable') != 'true'):
            continue
        bounds = re.fullmatch(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]',
                              node.get('bounds') or '')
        if bounds is None:
            continue
        x0, y0, x1, y1 = map(int, bounds.groups())
        if x1 - x0 >= 48 and y1 - y0 >= 48:
            targets.add(((x0 + x1) // 2, (y0 + y1) // 2))
    return next(iter(targets)) if len(targets) == 1 else None


# The guided first-run tutorial (lib/features/tutorial) starts for a newly
# created profile instead of the older intro. Its bubble carries the station
# indicator "Station n von 4"; its own skip asks "Tutorial überspringen?" and
# only "Ja, zur Startseite" ends it. Run 48555166316 stopped inside that
# question because no probe answered it.
TUTORIAL_QUESTION = 'Tutorial überspringen?'
TUTORIAL_CONFIRM = 'Ja, zur Startseite'
TUTORIAL_SKIP = 'Überspringen'
TUTORIAL_MODAL_LABELS = {TUTORIAL_QUESTION, 'Nein, weiterlernen', TUTORIAL_CONFIRM}
TUTORIAL_STATION = re.compile(r'Station [1-9] von 4')


def _captions(node: dict) -> set[str]:
    return {line.strip() for key in ('text', 'content-desc')
            for line in (node.get(key) or '').splitlines() if line.strip()}


def _visible_app_nodes(nodes: list[dict], package: str) -> list[dict]:
    return [node for node in nodes if node.get('package') == package
            and node.get('visible-to-user') != 'false']


def tutorial_visible(nodes: list[dict], package: str) -> bool:
    # An overlay still blocks the tour when its controls cannot be tapped.
    captions = set().union(*map(_captions, _visible_app_nodes(nodes, package)))
    return bool(captions & TUTORIAL_MODAL_LABELS) or any(
        TUTORIAL_STATION.fullmatch(caption) for caption in captions)


def _single_touch_target(app: list[dict], caption: str) -> tuple[int, int] | None:
    targets = set()
    for node in app:
        if (caption not in _captions(node)
                or node.get('enabled') != 'true'
                or node.get('clickable') != 'true'):
            continue
        bounds = re.fullmatch(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]',
                              node.get('bounds') or '')
        if bounds is None:
            continue
        x0, y0, x1, y1 = map(int, bounds.groups())
        if x1 - x0 >= 48 and y1 - y0 >= 48:
            targets.add(((x0 + x1) // 2, (y0 + y1) // 2))
    return next(iter(targets)) if len(targets) == 1 else None


def tutorial_skip_target(nodes: list[dict], package: str
                         ) -> tuple[str, tuple[int, int]] | None:
    """Return the next real control that ends the guided tutorial.

    ('confirm', point) answers the open skip question with "Ja, zur
    Startseite"; ('skip', point) opens it from a visible tutorial bubble.
    Anything else, including the older intro, a race preview or a system
    dialog, is left alone (None).
    """
    app = _visible_app_nodes(nodes, package)
    captions = set().union(*map(_captions, app))
    if TUTORIAL_QUESTION in captions:
        target = _single_touch_target(app, TUTORIAL_CONFIRM)
        return ('confirm', target) if target else None
    if captions & INTRO_TITLES:
        return None
    if any(TUTORIAL_STATION.fullmatch(caption) for caption in captions):
        target = _single_touch_target(app, TUTORIAL_SKIP)
        return ('skip', target) if target else None
    return None
