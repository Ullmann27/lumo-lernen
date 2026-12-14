import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from intro_dialog import INTRO_TITLES, intro_skip_target, tutorial_skip_target

PACKAGE = 'dev.ullmann.lumo.lumo_lernen.coachpreview'


def node(text='', **overrides):
    return {'package': PACKAGE, 'text': text, 'content-desc': '',
            'enabled': 'true', 'clickable': 'true',
            'bounds': '[500,100][800,220]', **overrides}


class IntroDialogTests(unittest.TestCase):
    def test_all_five_actual_intro_titles(self):
        for title in INTRO_TITLES:
            with self.subTest(title=title):
                self.assertEqual(intro_skip_target([
                    node(title, clickable='false'), node('Überspringen')
                ], PACKAGE), (650, 160))

    def test_combined_semantics_caption(self):
        self.assertEqual(intro_skip_target([
            node(content_desc='unused', **{'content-desc': 'Schritt 1 von 5\nHallo, ich bin Lumo!'}),
            node(**{'content-desc': 'Überspringen'})
        ], PACKAGE), (650, 160))

    def test_no_intro_or_wrong_skip_caption(self):
        for title in ['Hallo! Ich bin Lumo.', 'Dein Lumo-Tag', 'Rennen starten']:
            self.assertIsNone(intro_skip_target([node(title), node('Überspringen')], PACKAGE))
        self.assertIsNone(intro_skip_target([
            node('Hallo, ich bin Lumo!'), node('Tippen zum Überspringen')
        ], PACKAGE))

    def test_system_disabled_clipped_and_invalid_targets(self):
        for skip in [node('Überspringen', package='android'),
                     node('Überspringen', enabled='false'),
                     node('Überspringen', clickable='false'),
                     node('Überspringen', bounds='[1,2][2,3]'),
                     node('Überspringen', bounds='invalid'),
                     node('Überspringen', **{'visible-to-user': 'false'})]:
            self.assertIsNone(intro_skip_target([node('Hallo, ich bin Lumo!'), skip], PACKAGE))

    def test_multiple_distinct_targets_fail_closed(self):
        self.assertIsNone(intro_skip_target([
            node('Hallo, ich bin Lumo!'), node('Überspringen'),
            node('Überspringen', bounds='[100,100][200,200]')
        ], PACKAGE))
        self.assertEqual(intro_skip_target([
            node('Hallo, ich bin Lumo!'), node('Überspringen'), node('Überspringen')
        ], PACKAGE), (650, 160))


class TutorialDialogTests(unittest.TestCase):
    def test_bubble_opens_the_skip_question(self):
        self.assertEqual(tutorial_skip_target([
            node(clickable='false', **{'content-desc': 'Station 1 von 4'}),
            node('Hallo! Ich bin Lumo. Ich zeige dir die App.', clickable='false'),
            node('Überspringen'), node('Los geht’s', bounds='[600,2140][1020,2280]'),
        ], PACKAGE), ('skip', (650, 160)))

    def test_question_is_answered_with_back_to_start(self):
        self.assertEqual(tutorial_skip_target([
            node('Tutorial überspringen?', clickable='false'),
            node('Nein, weiterlernen', bounds='[105,1177][975,1322]'),
            node('Ja, zur Startseite', bounds='[105,1350][975,1495]'),
            node('Überspringen', clickable='false'),
        ], PACKAGE), ('confirm', (540, 1422)))

    def test_older_intro_race_preview_and_system_dialogs_are_left_alone(self):
        self.assertIsNone(tutorial_skip_target([
            node('Hallo, ich bin Lumo!'), node('Station 1 von 4'), node('Überspringen')
        ], PACKAGE))
        self.assertIsNone(tutorial_skip_target([node('Tippen zum Überspringen')], PACKAGE))
        self.assertIsNone(tutorial_skip_target([
            node('Station 1 von 4', package='android'), node('Überspringen', package='android')
        ], PACKAGE))
        self.assertIsNone(tutorial_skip_target([], PACKAGE))

    def test_unclear_or_untouchable_controls_fail_closed(self):
        self.assertIsNone(tutorial_skip_target([
            node('Tutorial überspringen?'), node('Ja, zur Startseite', enabled='false')
        ], PACKAGE))
        self.assertIsNone(tutorial_skip_target([
            node('Station 2 von 4'), node('Überspringen'),
            node('Überspringen', bounds='[100,100][200,200]')
        ], PACKAGE))
        self.assertIsNone(tutorial_skip_target([
            node('Station 2 von 4'), node('Überspringen', bounds='[1,2][2,3]')
        ], PACKAGE))


if __name__ == '__main__':
    unittest.main()
