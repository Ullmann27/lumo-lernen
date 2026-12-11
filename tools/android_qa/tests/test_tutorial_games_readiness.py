import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tutorial_games_readiness import games_page_ready, tutorial_modal_visible

PACKAGE = 'dev.ullmann.lumo.lumo_lernen.coachpreview'
TILE = 'Lumo Kart. Fahre mit Lumo um die Wette! Spielen'


def node(label, *, clickable=False, package=PACKAGE, description=False):
    return {'package': package, 'content-desc' if description else 'text': label,
            'clickable': str(clickable).lower(), 'enabled': 'true'}


class TutorialGamesReadinessTest(unittest.TestCase):
    def setUp(self):
        self.heading = node('Lumo Spielewelt')
        self.tile = node(TILE, clickable=True, description=True)
        self.modal = node('Tutorial überspringen?')

    def test_home_card_is_not_games(self):
        self.assertFalse(games_page_ready([node('Start'), self.tile], PACKAGE))

    def test_modal_masks_even_real_game_controls(self):
        for label in ('Tutorial überspringen?', 'Nein, weiterlernen',
                      'Ja, zur Startseite'):
            with self.subTest(label=label):
                self.assertTrue(tutorial_modal_visible([node(label)], PACKAGE))
                self.assertFalse(games_page_ready(
                    [self.heading, self.tile, node(label)], PACKAGE))

    def test_tutorial_overlay_is_not_ready(self):
        self.assertFalse(games_page_ready(
            [self.heading, self.tile, node('Überspringen', clickable=True)],
            PACKAGE))

    def test_visible_tutorial_station_blocks_even_without_a_skip_target(self):
        station = node('Station 2 von 4', description=True)
        self.assertFalse(games_page_ready([self.heading, self.tile, station], PACKAGE))
        self.assertTrue(games_page_ready(
            [self.heading, self.tile, dict(station, **{'visible-to-user': 'false'})],
            PACKAGE))

    def test_heading_and_separate_enabled_card_pass(self):
        self.assertTrue(games_page_ready([self.heading, self.tile], PACKAGE))
        self.assertFalse(games_page_ready([self.heading], PACKAGE))
        self.assertFalse(games_page_ready([node(
            'Lumo Spielewelt\n' + TILE, clickable=True)], PACKAGE))
        self.assertFalse(games_page_ready(
            [self.heading, node(TILE, clickable=True, package='other')], PACKAGE))
        self.assertFalse(games_page_ready(
            [self.heading, dict(self.tile, enabled='false')], PACKAGE))
