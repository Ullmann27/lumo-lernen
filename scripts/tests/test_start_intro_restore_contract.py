"""Lumos Einstieg nur beim Öffnen der App (Heinz, 11.12.2026).

Der Android-Host meldet Dart eine bloß wiederhergestellte Oberfläche (Rückkehr
aus einem Spiel oder einer Aufgabe, nachdem Android Speicher freigegeben hat)
über ein Startargument. Dieser Vertrag prüft beide Seiten im Quelltext: die
Kotlin-Vorlage, aus der scripts/prepare_android.py die MainActivity erzeugt,
und die Dart-Seite, die das Argument liest. Er ersetzt keinen Gerätetest.
"""
from pathlib import Path
import re
import unittest


ROOT = Path(__file__).resolve().parents[2]
ACTIVITY = ROOT / 'tools/auto_install/MainActivity.kt'
INTRO = ROOT / 'lib/features/intro/lumo_start_intro.dart'
MAIN = ROOT / 'lib/main.dart'


class StartIntroRestoreContract(unittest.TestCase):
    def setUp(self):
        self.activity = ACTIVITY.read_text(encoding='utf-8')
        self.intro = INTRO.read_text(encoding='utf-8')
        self.main = MAIN.read_text(encoding='utf-8')

    def argument(self):
        found = re.search(r"restoredHostArgument = '([^']+)'", self.intro)
        self.assertIsNotNone(found, 'Dart-Seite nennt kein Startargument')
        return found.group(1)

    def test_host_marks_restored_screen_before_flutter_starts(self):
        on_create = self.activity[self.activity.index('override fun onCreate(savedInstanceState: Bundle?)'):]
        on_create = on_create[:on_create.index('\n    }\n')]
        self.assertIn('restoredHost = savedInstanceState != null', on_create)
        self.assertLess(on_create.index('restoredHost = savedInstanceState != null'),
                        on_create.index('super.onCreate(savedInstanceState)'))

    def test_host_passes_the_same_argument_dart_reads(self):
        self.assertIn('override fun getDartEntrypointArgs(): List<String>?', self.activity)
        self.assertIn('super.getDartEntrypointArgs()', self.activity)
        self.assertIn(f'restoredHostArgument = "{self.argument()}"', self.activity)
        method = self.activity[self.activity.index('override fun getDartEntrypointArgs()'):]
        method = method[:method.index('\n    }\n')]
        self.assertIn('if (!restoredHost) return args', method)

    def test_dart_reads_arguments_before_the_app_runs(self):
        self.assertIn('Future<void> main([List<String> args = const <String>[]]) async', self.main)
        prepare = self.main.index('await LumoStartIntroGate.prepareStart(args);')
        self.assertLess(prepare, self.main.index('runApp(const LumoApp());'))
        decision = self.intro[self.intro.index('final wanted = LumoStartIntroGate.enabled'):]
        decision = decision[:decision.index(';')]
        self.assertIn('!LumoStartIntroGate.hostRestored', decision)
        self.assertIn('!LumoStartIntroGate.recentlyActive(DateTime.now())', decision)
        self.assertIn('!LumoStartIntroGate._playedThisStart', decision)


if __name__ == '__main__':
    unittest.main()
