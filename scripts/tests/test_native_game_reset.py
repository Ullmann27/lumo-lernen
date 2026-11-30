"""Execute the actual MainActivity reset branch against real temporary files.

Only Android's method result and event-store write are boundary adapters. The
reset branch and LumoBackupTransaction are unchanged production source. This
does not claim an Android UI/lifecycle or device test.

Run with ``python3 -m unittest discover -s scripts/tests
-p test_native_game_reset.py -v``. Java uses JAVA_HOME or PATH; the existing
Kotlin compiler is discovered through LUMO_KOTLIN_LIB_DIR, GRADLE_HOME/lib,
or the Gradle executable on PATH. Missing tools are an error, never downloaded.
The permission-denial case requires a user whose filesystem permissions can
deny unlinking; a privileged runner records that case as skipped, not passed.
Release acceptance must run it as an unprivileged user without skips.
LUMO_NATIVE_RESET_SOURCE_ROOT optionally selects the original source for the
same-test RED/GREEN comparison; it does not change the test assertions.
"""
from pathlib import Path
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(os.environ.get(
    'LUMO_NATIVE_RESET_SOURCE_ROOT', Path(__file__).resolve().parents[2]))
HARNESS = r'''
package dev.ullmann.lumo
import java.io.File

object GameEventStore {
    var writes = 0
    var failWrite = false
    fun clear(host: ResetActivity) {
        if (failWrite) throw IllegalStateException("injected event-store failure")
        File(host.filesDir, "lumo_game_events.json").writeText("{\"results\":[]}")
        writes++
    }
}
class ResetResult {
    var successes = 0
    var errors = 0
    fun success(value: Boolean) { check(value); successes++ }
    fun error(code: String, message: String, details: Any?) {
        check(code == "storage"); errors++
    }
}
class ResetActivity(val filesDir: File, val running: Boolean = false) {
    val result = ResetResult()
    fun engineProcessRunning() = running
    fun reset() {
        when ("clearGameEvents") {
__PRODUCTION_RESET_BRANCH__
        }
    }
}
object ResetContract {
    @JvmStatic fun main(args: Array<String>) {
        val root = File(args[1])
        val activity = ResetActivity(root, args[0] == "running")
        GameEventStore.failWrite = args[0] == "event-failure"
        activity.reset()
        if (args[0] == "success") {
            check(activity.result.successes == 1 && activity.result.errors == 0) {
                "reset did not report success"
            }
        } else {
            check(activity.result.successes == 0 && activity.result.errors == 1) {
                "failed reset reported success: " + args[0]
            }
        }
        if (args[0] == "running" || args[0] == "event-failure") {
            check(GameEventStore.writes == 0) { "event store was written after rejection" }
        }
        println("NATIVE_RESET_BRANCH_PASS " + args[0] + " (JVM files; no Android runtime)")
    }
}
'''


class NativeGameResetTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        jdk = Path(os.environ.get('JAVA_HOME', '/nonexistent')) / 'bin'
        cls.java = str(jdk / 'java') if (jdk / 'java').is_file() else shutil.which('java')
        javac = str(jdk / 'javac') if (jdk / 'javac').is_file() else shutil.which('javac')
        candidates = [Path(os.environ.get('LUMO_KOTLIN_LIB_DIR', '/nonexistent')),
                      Path(os.environ.get('GRADLE_HOME', '/nonexistent')) / 'lib']
        gradle = shutil.which('gradle')
        if gradle:
            candidates.append(Path(gradle).resolve().parents[1] / 'lib')
        libraries = next((path for path in candidates
                          if list(path.glob('kotlin-compiler-embeddable-*.jar'))), None)
        if not cls.java or not javac or libraries is None:
            raise RuntimeError(
                'Native reset regression requires an existing JDK and Gradle Kotlin compiler; '
                'set JAVA_HOME and LUMO_KOTLIN_LIB_DIR or GRADLE_HOME, or use PATH')
        cls.temp = tempfile.TemporaryDirectory(prefix='lumo-native-reset-jvm-')
        cls.addClassCleanup(cls.temp.cleanup)
        work = Path(cls.temp.name)
        cls.classes = work / 'classes'
        cls.classes.mkdir()
        activity = ROOT / 'tools/auto_install/MainActivity.kt'
        helper = ROOT / 'tools/auto_install/LumoBackupTransaction.java'
        source = activity.read_text()
        start = source.index('"clearGameEvents" -> {')
        end = source.index('"pendingGameEvents" -> {', start)
        harness = work / 'ResetContract.kt'
        harness.write_text(HARNESS.replace('__PRODUCTION_RESET_BRANCH__', source[start:end]))
        cls.run_checked([javac, '-d', str(cls.classes), str(helper)])
        stdlib = next(libraries.glob('kotlin-stdlib-*.jar'))
        cls.classpath = os.pathsep.join(map(str, (cls.classes, stdlib)))
        cls.run_checked([cls.java, '-cp', os.pathsep.join(map(str, sorted(libraries.glob('*.jar')))),
            'org.jetbrains.kotlin.cli.jvm.K2JVMCompiler', '-no-stdlib', '-no-reflect',
            '-classpath', cls.classpath, '-jvm-target', '1.8', '-d', str(cls.classes), str(harness)])
        print('NATIVE_RESET_SOURCES ' + ' '.join(
            path.name + '=' + hashlib.sha256(path.read_bytes()).hexdigest()
            for path in (activity, helper)))

    @staticmethod
    def run_checked(command):
        result = subprocess.run(command, capture_output=True, text=True, timeout=60)
        if result.returncode:
            raise AssertionError(result.stdout + result.stderr)
        return result

    def setUp(self):
        self.files = tempfile.TemporaryDirectory(prefix='lumo-native-reset-files-')
        self.addCleanup(self.files.cleanup)
        self.root = Path(self.files.name)

    def put(self, name, value='original saved bytes'):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(value)
        return path

    def reset(self, mode='success'):
        result = self.run_checked([self.java, '-cp', self.classpath,
            'dev.ullmann.lumo.ResetContract', mode, str(self.root)])
        self.assertIn('NATIVE_RESET_BRANCH_PASS ' + mode, result.stdout)

    def test_complete_native_reset_removes_new_and_legacy_game_saves(self):
        names = [
            'settings.cfg', 'progress.cfg', 'kart_sonnenhafen_session.cfg',
            'jump_session.cfg', 'jump_child_grade.cfg', 'kart_preferences.cfg',
            'kart_workshop_child.cfg', 'run_records.cfg', 'run_child_2_math_island.cfg',
            'run_replay_best_child_island.cfg', 'skypost_records.cfg', 'skypost_child_delivery.cfg',
            'lumo_build_child.json', 'lumo_settlement_child.json', 'lumo_puzzle_child.json',
            'lumo_rhythm_child.cfg', 'lumo_treasure_child.json', 'lumo_world_child.json',
            'lumo_cards_child.json', 'lumo_chess_child.json', 'lumo_first_run_child.cfg',
            'lumo_sternenjagd.cfg', 'lumo_soundscape.cfg', 'lumo_host_pending_rewards.cfg',
            'kart_geister/own.lumogeist', 'kart_geister/own.json',
        ]
        for name in names:
            self.put(name)
            self.put(name + '.tmp')
        self.reset()
        remaining = [name for base in names for name in (base, base + '.tmp')
                     if (self.root / name).exists()]
        self.assertEqual(remaining, [], 'full reset left supported native game saves behind')
        self.reset()

    def test_unrelated_files_and_directories_are_preserved(self):
        names = ['engine.pck', 'private.json', 'lumo_game_events.lock',
                 'private-backup/previous.pack', 'lumo_cards_table_v1/token/state.json',
                 'kart_geister/notes.txt', 'kart_geister/nested/keep.json',
                 'lumo_chess_child.json.backup', 'foreign/settings.cfg']
        for name in names:
            self.put(name)
        self.put('run_records.cfg')
        self.reset()
        for name in names:
            self.assertEqual((self.root / name).read_text(), 'original saved bytes', name)

    def test_owned_symlink_is_preserved_and_reports_storage_error(self):
        target = self.put('private/outside.cfg')
        link = self.root / 'kart_preferences.cfg'
        link.symlink_to(target)
        self.put('run_records.cfg')
        self.reset('storage-error')
        self.assertTrue(link.is_symlink())
        self.assertEqual(target.read_text(), 'original saved bytes')
        self.assertTrue((self.root / 'run_records.cfg').exists())

    def test_ghost_directory_symlink_is_preserved_without_traversal(self):
        target = self.put('private/own.lumogeist')
        link = self.root / 'kart_geister'
        link.symlink_to(target.parent, target_is_directory=True)
        self.put('run_records.cfg')
        self.reset('storage-error')
        self.assertTrue(link.is_symlink())
        self.assertEqual(target.read_text(), 'original saved bytes')
        self.assertTrue((self.root / 'run_records.cfg').exists())

    def test_ghost_file_symlink_is_preserved_without_following_it(self):
        target = self.put('private/own.json')
        directory = self.root / 'kart_geister'
        directory.mkdir()
        link = directory / 'own.json'
        link.symlink_to(target)
        self.reset('storage-error')
        self.assertTrue(link.is_symlink())
        self.assertEqual(target.read_text(), 'original saved bytes')

    def test_unrelated_symlink_is_preserved(self):
        target = self.put('private/keep.json')
        link = self.root / 'foreign-link'
        link.symlink_to(target)
        self.reset()
        self.assertTrue(link.is_symlink())
        self.assertEqual(target.read_text(), 'original saved bytes')

    def test_dangling_owned_symlink_is_preserved_and_reports_error(self):
        link = self.root / 'run_records.cfg'
        link.symlink_to(self.root / 'missing.cfg')
        self.reset('storage-error')
        self.assertTrue(link.is_symlink())

    def test_directory_with_save_filename_is_not_deleted_or_traversed(self):
        nested = self.put('lumo_chess_child.json/private.json')
        self.put('run_records.cfg')
        self.reset('storage-error')
        self.assertEqual(nested.read_text(), 'original saved bytes')
        self.assertTrue((self.root / 'run_records.cfg').exists())

    def test_delete_failure_is_reported_instead_of_success(self):
        self.put('lumo_game_events.json', '{"results":[]}')
        self.put('run_records.cfg')
        self.root.chmod(0o555)
        try:
            if os.access(self.root, os.W_OK):
                self.skipTest('Filesystem permissions cannot deny unlinking for this user; '
                              'release acceptance requires an unprivileged run with no skips')
            self.reset('storage-error')
            self.assertTrue((self.root / 'run_records.cfg').exists())
        finally:
            self.root.chmod(0o700)

    def test_live_game_is_rejected_before_any_saved_file_changes(self):
        self.put('kart_sonnenhafen_session.cfg')
        self.put('run_records.cfg')
        self.reset('running')
        for name in ('kart_sonnenhafen_session.cfg', 'run_records.cfg'):
            self.assertEqual((self.root / name).read_text(), 'original saved bytes')

    def test_event_store_failure_preserves_native_saves(self):
        self.put('kart_sonnenhafen_session.cfg')
        self.put('run_records.cfg')
        self.reset('event-failure')
        for name in ('kart_sonnenhafen_session.cfg', 'run_records.cfg'):
            self.assertEqual((self.root / name).read_text(), 'original saved bytes')


if __name__ == '__main__':
    unittest.main()
