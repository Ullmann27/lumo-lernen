"""Recognize the installed app's accessible games page, not home cards."""
TUTORIAL_SKIP = 'Überspringen'
TUTORIAL_CONFIRM = 'Ja, zur Startseite'
_MODAL_LABELS = ('Tutorial überspringen?', 'Nein, weiterlernen', TUTORIAL_CONFIRM)
_GAME_HEADING = 'Lumo Spielewelt'
_KART_TILE = 'Lumo Kart. Fahre mit Lumo um die Wette! Spielen'


def _label(node, package, label):
    return node.get('package') == package and any(
        label in {part.strip() for part in (node.get(field) or '').splitlines()}
        for field in ('text', 'content-desc')
    )


def observed_button(nodes, package, label):
    return any(_label(n, package, label) and n.get('clickable') == 'true'
               and n.get('enabled') != 'false' for n in nodes)


def tutorial_modal_visible(nodes, package):
    return any(_label(n, package, label) for n in nodes for label in _MODAL_LABELS)


def games_page_ready(nodes, package):
    if tutorial_modal_visible(nodes, package) or observed_button(
            nodes, package, TUTORIAL_SKIP):
        return False
    return any(
        _label(heading, package, _GAME_HEADING)
        and observed_button([n for n in nodes if n is not heading], package, _KART_TILE)
        for heading in nodes
    )
