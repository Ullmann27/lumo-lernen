"""Recognize the installed app's accessible games page, not home cards."""
from intro_dialog import TUTORIAL_SKIP, tutorial_visible

_GAME_HEADING = 'Lumo Spielewelt'
_KART_TILE = 'Lumo Kart. Fahre mit Lumo um die Wette! Spielen'


def _label(node, package, label):
    return (node.get('package') == package
            and node.get('visible-to-user') != 'false' and any(
        label in {part.strip() for part in (node.get(field) or '').splitlines()}
        for field in ('text', 'content-desc')
    ))


def observed_button(nodes, package, label):
    return any(_label(n, package, label) and n.get('clickable') == 'true'
               and n.get('enabled') == 'true' for n in nodes)


def tutorial_modal_visible(nodes, package):
    return tutorial_visible(nodes, package)


def games_page_ready(nodes, package):
    if tutorial_modal_visible(nodes, package) or observed_button(
            nodes, package, TUTORIAL_SKIP):
        return False
    return any(
        _label(heading, package, _GAME_HEADING)
        and observed_button([n for n in nodes if n is not heading], package, _KART_TILE)
        for heading in nodes
    )
