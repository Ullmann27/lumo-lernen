import importlib.util
from pathlib import Path
import tempfile
import unittest
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('embedded', ROOT / 'scripts/prepare_embedded_games.py')
embedded = importlib.util.module_from_spec(spec)
spec.loader.exec_module(embedded)


class EmbeddedAndroidTest(unittest.TestCase):
    def test_same_package_private_engine_repeatable_preparation(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            main = root / 'android/app/src/main'
            main.mkdir(parents=True)
            manifest = main / 'AndroidManifest.xml'
            manifest.write_text('<manifest xmlns:android="http://schemas.android.com/apk/res/android"><application><activity android:name=".MainActivity" android:exported="true" /></application><queries><package android:name="dev.ullmann.lumo3d" /></queries></manifest>')
            gradle = root / 'android/app/build.gradle.kts'
            gradle.write_text('android { namespace = "dev.ullmann.lumo.lumo_lernen"\n defaultConfig { applicationId = "dev.ullmann.lumo.lumo_lernen.coachpreview" } }')
            templates = root / 'tools/auto_install'
            templates.mkdir(parents=True)
            for filename in ('GameEventStore.kt', 'LumoGameActivity.kt', 'CardsTableBridge.kt', 'CardsAuthorityService.kt', 'CardsAuthorityRegistry.java', 'ConnectFourBridge.kt', 'ConnectFourAuthorityService.kt', 'ConnectFourGameActivity.kt', 'TableGamesBridge.kt', 'TableAuthorityService.kt', 'TableGameActivity.kt', 'TableGameIntent.java'):
                (templates / filename).write_text((ROOT / 'tools/auto_install' / filename).read_text())
            # Upgrade a host already prepared by the old script. Existing app
            # rules and its reflected plugin rule must survive the JNI fix.
            rules = root / 'android/app/proguard-rules.pro'
            original_rules = ('# Existing application rules\n'
                              '-keep class example.CustomBridge { *; }\n'
                              '-keep class dev.ullmann.lumo.lumo_lernen.LumoHostPlugin { *; }\n')
            rules.write_text(original_rules)
            embedded.prepare(root)
            first_manifest, first_gradle, first_rules = manifest.read_bytes(), gradle.read_bytes(), rules.read_bytes()
            embedded.prepare(root)
            self.assertEqual(first_manifest, manifest.read_bytes())
            self.assertEqual(first_gradle, gradle.read_bytes())
            self.assertEqual(first_rules, rules.read_bytes())
            self.assertTrue(rules.read_text().startswith(original_rules))
            self.assertEqual(rules.read_text().count('-keep class org.godotengine.godot.** { *; }'), 1)
            self.assertEqual(rules.read_text().count('-keep class dev.ullmann.lumo.lumo_lernen.LumoHostPlugin { *; }'), 1)
            self.assertEqual(rules.read_text().count(
                '-keep class * implements com.google.firebase.components.ComponentRegistrar { *; }'), 1)
            doc = ET.parse(manifest).getroot()
            attr = lambda name: '{http://schemas.android.com/apk/res/android}' + name
            activities = doc.findall('application/activity')
            self.assertEqual(len(activities), 4)
            engine = activities[1]
            self.assertEqual(engine.get(attr('exported')), 'false')
            self.assertEqual(engine.get(attr('process')), ':lumo_game')
            self.assertEqual(engine.get(attr('resizeableActivity')), 'true')
            services = doc.findall('application/service')
            self.assertEqual(len(services), 3)
            self.assertEqual(services[0].get(attr('name')), 'dev.ullmann.lumo.lumo_lernen.CardsAuthorityService')
            self.assertEqual(services[0].get(attr('exported')), 'false')
            self.assertIsNone(services[0].get(attr('process')), 'Authority must share the Dart main process')
            c4 = activities[2]
            self.assertEqual(c4.get(attr('name')), 'dev.ullmann.lumo.lumo_lernen.ConnectFourGameActivity')
            self.assertEqual(c4.get(attr('exported')), 'false')
            self.assertEqual(c4.get(attr('process')), ':lumo_game')
            self.assertEqual(c4.get(attr('screenOrientation')), 'sensor')
            self.assertEqual(services[1].get(attr('name')), 'dev.ullmann.lumo.lumo_lernen.ConnectFourAuthorityService')
            self.assertEqual(services[1].get(attr('exported')), 'false')
            self.assertIsNone(services[1].get(attr('process')))
            self.assertIn('-keep class dev.ullmann.lumo.lumo_lernen.ConnectFourHostPlugin { *; }', rules.read_text())
            table = activities[3]
            self.assertEqual(table.get(attr('name')), 'dev.ullmann.lumo.lumo_lernen.TableGameActivity')
            self.assertEqual(table.get(attr('exported')), 'false')
            self.assertEqual(table.get(attr('process')), ':lumo_game')
            self.assertEqual(table.get(attr('screenOrientation')), 'sensor')
            self.assertEqual(table.get(attr('resizeableActivity')), 'true')
            self.assertEqual(table.get(attr('configChanges')), engine.get(attr('configChanges')))
            self.assertEqual(services[2].get(attr('name')), 'dev.ullmann.lumo.lumo_lernen.TableAuthorityService')
            self.assertEqual(services[2].get(attr('exported')), 'false')
            self.assertIsNone(services[2].get(attr('process')), 'Table authority must share the Dart main process')
            self.assertEqual(rules.read_text().count('-keep class dev.ullmann.lumo.lumo_lernen.TableGamesHostPlugin { *; }'), 1)
            for name in ('TableGamesBridge.kt', 'TableAuthorityService.kt', 'TableGameActivity.kt'):
                generated = main / 'kotlin/dev/ullmann/lumo/lumo_lernen' / name
                self.assertTrue(generated.is_file())
                self.assertTrue(generated.read_text().startswith('package dev.ullmann.lumo.lumo_lernen\n'))
            table_intent = main / 'java/dev/ullmann/lumo/lumo_lernen/TableGameIntent.java'
            self.assertTrue(table_intent.is_file())
            self.assertTrue(table_intent.read_text().startswith('package dev.ullmann.lumo.lumo_lernen;\n'))
            self.assertFalse(doc.findall('uses-permission'), 'No new background/wake/network permissions')
            service_file = main / 'kotlin/dev/ullmann/lumo/lumo_lernen/CardsAuthorityService.kt'
            self.assertTrue(service_file.is_file())
            self.assertIn('package dev.ullmann.lumo.lumo_lernen', service_file.read_text())
            registry_file = main / 'java/dev/ullmann/lumo/lumo_lernen/CardsAuthorityRegistry.java'
            self.assertTrue(registry_file.is_file())
            self.assertTrue(registry_file.read_text().startswith('package dev.ullmann.lumo.lumo_lernen;\n'))
            self.assertFalse(doc.findall('queries/package'))
            renderer = [entry for entry in doc.findall('application/meta-data')
                        if entry.get(attr('name')) == 'io.flutter.embedding.android.EnableImpeller']
            self.assertEqual(len(renderer), 1)
            self.assertEqual(renderer[0].get(attr('value')), 'false')
            self.assertIn('org.godotengine:godot:4.6.3.stable', gradle.read_text())
            self.assertIn('.coachpreview', gradle.read_text())
            self.assertIn('noCompress += "pck"', gradle.read_text())
            self.assertIn('if (project.findProperty("split-per-abi") != "true") {', gradle.read_text())
            self.assertIn('abiFilters.addAll(listOf("arm64-v8a", "x86_64"))', gradle.read_text())
            self.assertNotIn('ndk { abiFilters.clear(); abiFilters.addAll', gradle.read_text())
            self.assertIn('android.applicationVariants.configureEach {', gradle.read_text())
            self.assertIn('apkOutput.versionCodeOverride = flutter.versionCode', gradle.read_text())
            self.assertEqual(gradle.read_text().count('apkOutput.versionCodeOverride = flutter.versionCode'), 1)
            self.assertNotIn('afterEvaluate {', gradle.read_text())
            self.assertNotIn('androidComponents {', gradle.read_text())
            self.assertIn('tasks.register("verifyLumoSplitVersionCodes")', gradle.read_text())
            self.assertIn('apkOutput.versionCodeOverride == expected', gradle.read_text())
            self.assertIn('project.findProperty("lumoLocalArm64")?.toString() ?: "false"', gradle.read_text())
            self.assertIn('lumoLocalArm64Value == "true" || lumoLocalArm64Value == "false"', gradle.read_text())
            self.assertIn('check(project.findProperty("target-platform") == "android-arm64")', gradle.read_text())
            self.assertIn('val expectedAbis = if (lumoLocalArm64) setOf("arm64-v8a")', gradle.read_text())
            self.assertIn('else setOf("arm64-v8a", "x86_64")', gradle.read_text())
            self.assertIn('check(releaseOutputs.size == expectedAbis.size)', gradle.read_text())
            self.assertIn('check(observedAbis == expectedAbis)', gradle.read_text())


# Compile the real embedded Activity against small observable JVM adapters.
# These adapters model call boundaries, not Android rendering or actual insets.
# The clean-source AAR compilation and exact-source Android run remain required.
class EmbeddedCardsWindowTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import os
        import shutil
        import subprocess
        from scripts.tests.test_game_return_contract import prepare_json_jar, world_mission_contract_source

        cls.os = os
        cls.subprocess = subprocess
        cls.temp = tempfile.TemporaryDirectory(prefix='lumo-cards-window-')
        cls.addClassCleanup(cls.temp.cleanup)
        cls.work = Path(cls.temp.name)
        configured = Path(os.environ.get('JAVA_HOME', '/nonexistent')) / 'bin/java'
        cls.java = str(configured) if configured.is_file() else shutil.which('java')
        if not cls.java:
            raise RuntimeError('A JDK is required for the embedded Activity regression')
        gradle = shutil.which('gradle')
        candidates = [Path(os.environ.get('LUMO_KOTLIN_LIB_DIR', '/nonexistent')),
                      Path(os.environ.get('GRADLE_HOME', '/nonexistent')) / 'lib']
        if gradle:
            candidates.append(Path(gradle).resolve().parents[1] / 'lib')
        libraries = next((p for p in candidates if list(p.glob('kotlin-compiler-embeddable-*.jar'))), None)
        if libraries is None:
            raise RuntimeError('Set LUMO_KOTLIN_LIB_DIR or use the verified Gradle installation on PATH')
        json_jar = prepare_json_jar(cls.work / 'json.jar')
        # Keep caller-session validation real while observing store boundaries.
        store = (ROOT / 'tools/auto_install/GameEventStore.kt').read_text()
        session_validator = store.split('    fun validCallerSession(', 1)[1].split('\n\n', 1)[0]
        adapters = dict(WINDOW_ADAPTERS)
        adapters['HostDependencies.kt'] = adapters['HostDependencies.kt'].replace(
            'fun validCallerSession(value: String) = true',
            'fun validCallerSession(' + session_validator)
        main = (ROOT / 'tools/auto_install/MainActivity.kt').read_text()
        returned = main.split('    override fun onActivityResult(', 1)[1].split(
            '    override fun onResume()', 1)[0]
        adapters['MainReturnProbe.kt'] = (MAIN_RETURN_ADAPTER +
            '    override fun onActivityResult(' + returned + '\n}\n')
        sources = []
        for name, source in {**adapters,
                             'WorldMissionContract.kt': world_mission_contract_source()}.items():
            path = cls.work / name
            path.write_text(source)
            sources.append(str(path))
        classes = cls.work / 'classes'
        classes.mkdir()
        stdlib = next(libraries.glob('kotlin-stdlib-*.jar'))
        cls.classpath = os.pathsep.join(map(str, [classes, json_jar, stdlib]))
        cls.run_checked([cls.java, '-cp', os.pathsep.join(map(str, libraries.glob('*.jar'))),
                         'org.jetbrains.kotlin.cli.jvm.K2JVMCompiler', '-no-stdlib', '-no-reflect',
                         '-classpath', cls.classpath, '-jvm-target', '1.8', '-d', str(classes),
                         str(ROOT / 'tools/auto_install/LumoGameActivity.kt'), *sources])

    @classmethod
    def run_checked(cls, arguments):
        result = cls.subprocess.run(arguments, capture_output=True, text=True, timeout=60)
        if result.returncode:
            raise AssertionError(result.stdout + result.stderr)
        return result

    def scenario(self, name):
        result = self.run_checked([self.java, '-cp', self.classpath,
                                   'dev.ullmann.lumo.CardsWindowRegression', name])
        self.assertIn('CARDS_WINDOW_CALLS_PASS ' + name, result.stdout)
        print(result.stdout.strip())

    def test_cards_initializes_real_start_flags_and_resume_window_calls(self):
        self.scenario('cards')

    def test_cards_waits_for_engine_and_dispatches_main_loop_window_calls_on_ui_thread(self):
        self.scenario('delayed-engine')

    def test_other_games_keep_their_original_arguments_and_window_lifecycle(self):
        self.scenario('non-cards')

    def test_cards_window_hook_keeps_live_authority_pause_resume_and_stop_guards(self):
        self.scenario('authority')

    def test_world_plugin_rejects_foreign_and_unearned_school_returns(self):
        self.scenario('world-return')

    def test_hub_world_handoff_returns_once_to_the_original_caller(self):
        self.scenario('hub-world-handoff')

    def test_hub_world_handoff_rejects_foreign_or_missing_session_and_other_games(self):
        self.scenario('hub-world-guards')

    def test_hub_world_handoff_keeps_storage_failure_retryable(self):
        self.scenario('hub-world-storage')

    def test_hub_exit_stays_generic_and_cannot_promote_a_late_world_request(self):
        self.scenario('hub-world-after-exit')

    def test_hub_cannot_submit_school_missions_under_its_original_session(self):
        self.scenario('hub-world-mission-rejected')

    def test_main_forwards_only_a_successfully_committed_hub_request(self):
        self.scenario('hub-main-return')

    def test_main_rejects_foreign_canceled_uncommitted_and_other_scene_handoffs(self):
        self.scenario('hub-main-guards')

    def test_main_waits_for_engine_shutdown_before_world_handoff(self):
        self.scenario('hub-main-engine')

    def test_main_retries_a_failed_commit_without_unlocking_or_losing_the_owner(self):
        self.scenario('hub-main-storage')

    def test_recreated_host_preserves_the_durable_generic_fallback(self):
        self.scenario('hub-main-recreated')


WINDOW_ADAPTERS = {
    'KartFriendsBridge.kt': r'''
package dev.ullmann.lumo
// Teilen-Menü des Geister-Duells ist Android; hier nur die Signatur für LumoHostPlugin.
object KartFriendsBridge { fun share(activity: Any, base64: String, fileName: String, title: String): Boolean = false }
''',
    'AndroidActivity.kt': r'''
package android.app
open class Activity : android.content.Context() {
    companion object { const val RESULT_OK = -1 }
    var intent = android.content.Intent()
    var resultIntent: android.content.Intent? = null
    fun setResult(code: Int, intent: android.content.Intent) { resultIntent = intent }
    fun finish() {}
    fun runOnUiThread(action: Runnable) { org.godotengine.godot.Calls.ui.add(action) }
    open fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {}
}
''',
    'AndroidContext.kt': r'''
package android.content
import android.os.IBinder
import org.godotengine.godot.Calls
open class Context {
    companion object { const val BIND_AUTO_CREATE = 1 }
    val filesDir = java.io.File(".")
    val applicationContext: Context get() = this
    var connection: ServiceConnection? = null
    fun bindService(intent: Intent, service: ServiceConnection, flags: Int): Boolean {
        connection = service
        Calls.events.add("bind")
        return true
    }
    fun unbindService(service: ServiceConnection) { Calls.events.add("unbind") }
}
class Intent() {
    constructor(context: Context, cls: Class<*>) : this()
    private val extras = mutableMapOf<String, Any?>()
    fun getStringExtra(key: String): String? = extras[key] as? String
    fun getIntExtra(key: String, fallback: Int): Int = extras[key] as? Int ?: fallback
    fun putExtra(key: String, value: String?): Intent { extras[key] = value; return this }
    fun putExtra(key: String, value: Int): Intent { extras[key] = value; return this }
}
class ComponentName
interface ServiceConnection {
    fun onServiceConnected(name: ComponentName, service: IBinder)
    fun onServiceDisconnected(name: ComponentName)
    fun onNullBinding(name: ComponentName)
    fun onBindingDied(name: ComponentName)
}
''',
    'AndroidOs.kt': r'''
package android.os
interface IBinder
class Bundle
class Looper { companion object { fun getMainLooper() = Looper() } }
class Handler(looper: Looper) {
    fun removeCallbacks(action: Runnable) {}
    fun postDelayed(action: Runnable, delay: Long): Boolean {
        org.godotengine.godot.Calls.delayed.add(action)
        return true
    }
}
object Process {
    fun myPid(): Int = 1
    fun killProcess(pid: Int) {}
}
''',
    'AndroidLog.kt': r'''
package android.util
object Log {
    fun e(tag: String, message: String, error: Throwable): Int = 0
    fun w(tag: String, message: String): Int = 0
}
''',
    'AndroidEdgeToEdge.kt': r'''
package androidx.activity
fun org.godotengine.godot.GodotActivity.enableEdgeToEdge() {
    org.godotengine.godot.Calls.events.add("android-edge")
}
''',
    'Godot.kt': r'''
package org.godotengine.godot
import android.os.Bundle
import org.godotengine.godot.plugin.GodotPlugin
object Calls {
    val events = mutableListOf<String>()
    val ui = mutableListOf<Runnable>()
    val delayed = mutableListOf<Runnable>()
    fun reset() { events.clear(); ui.clear(); delayed.clear() }
    fun dispatch() { val pending=ui.toList(); ui.clear(); pending.forEach { it.run() } }
    fun dispatchDelayed() { val pending=delayed.toList(); delayed.clear(); pending.forEach { it.run() } }
    fun window() = events.filter { it.startsWith("immersive:") || it.startsWith("edge:") || it == "bars" }
}
class Godot {
    var edge = false
    var immersive = false
    fun isInEdgeToEdgeMode() = edge
    fun isInImmersiveMode() = immersive
    fun enableEdgeToEdge(value: Boolean, override: Boolean) { edge=value; Calls.events.add("edge:"+value+":"+override) }
    fun enableImmersiveMode(value: Boolean, override: Boolean) { immersive=value; Calls.events.add("immersive:"+value+":"+override) }
    fun setSystemBarsAppearance() { Calls.events.add("bars") }
}
open class GodotActivity : android.app.Activity() {
    var engine: Godot? = Godot()
    val inheritedArguments = mutableListOf("--existing-host-argument")
    var startedArguments: List<String> = emptyList()
    open fun onCreate(saved: Bundle?) {
        Calls.events.add("super:create")
        startedArguments = getCommandLine().toList()
        engine?.edge = "--edge_to_edge" in startedArguments
    }
    open fun onStart() { Calls.events.add("super:start") }
    open fun onStop() { Calls.events.add("super:stop") }
    open fun onResume() { Calls.events.add("super:resume") }
    open fun onPause() { Calls.events.add("super:pause") }
    open fun onDestroy() { Calls.events.add("super:destroy") }
    open fun onGodotMainLoopStarted() { Calls.events.add("super:main-loop") }
    open fun getCommandLine(): MutableList<String> = inheritedArguments
    open fun getHostPlugins(engine: Godot): Set<GodotPlugin> = emptySet()
    fun getGodot(): Godot? = engine
    open fun onGodotForceQuit(instance: Godot) {}
    open fun onGodotRestartRequested(instance: Godot) {}
}
''',
    'GodotPlugin.kt': r'''
package org.godotengine.godot.plugin
open class GodotPlugin(engine: org.godotengine.godot.Godot) { open fun getPluginName() = "" }
annotation class UsedByGodot
''',
    'HostDependencies.kt': r'''
package dev.ullmann.lumo
import android.content.Context
import android.os.IBinder
import org.godotengine.godot.Calls
class CardsAuthorityService {
    companion object { fun available(binder: IBinder?, token: String) = binder != null && token.length == 32 }
}
object CardsTableBridge {
    fun pulse(directory: java.io.File, token: String, active: Boolean): Boolean {
        Calls.events.add("pulse:"+active)
        return true
    }
    fun state(directory: java.io.File, token: String) = "{}"
    fun submit(directory: java.io.File, token: String, payload: String) = true
}
class LumoLearningSpeech(context: Context, options: org.json.JSONObject) {
    init { Calls.events.add("speech:create") }
    fun setActive(active: Boolean) { Calls.events.add("speech:active:"+active) }
    fun destroy() { Calls.events.add("speech:destroy") }
    fun speak(payload: String) = true
    fun status() = "{}"
    fun stop() {}
}
class LumoLearningConversation(context: Context, options: org.json.JSONObject, stopAudio: () -> Unit) {
    init { Calls.events.add("conversation:create") }
    fun setActive(active: Boolean) { Calls.events.add("conversation:active:"+active) }
    fun destroy() { Calls.events.add("conversation:destroy") }
    fun updateContext(payload: String) = true
    fun request(payload: String) = true
    fun startListening(payload: String) = true
    fun status() = "{}"
    fun stop() {}
}
object GameEventStore {
    const val CALLER_RETURN_SESSION = "callerReturnSession"
    var returns = 0
    var rewards = 0
    var failReturn = false
    var completed = 0
    var commitMatches = true
    var failCommit = false
    fun validCallerSession(value: String) = true
    fun recordReturn(context: Context, target: String, session: String?) {
        if (failReturn) throw java.io.IOException("injected return storage failure")
        returns++
    }
    fun recordReward(context: Context, payload: String): Boolean { rewards++; return true }
    var discarded = 0
    fun discardCallerReturn(context: Context, session: String): Boolean { discarded++; return true }
    fun completeCallerReturn(context: Context, target: String, session: String): Boolean {
        if (failCommit) throw java.io.IOException("injected completion storage failure")
        completed++
        return commitMatches
    }
}
''',
    'CardsWindowRegression.kt': r'''
package dev.ullmann.lumo
import android.content.ComponentName
import android.content.Intent
import android.os.IBinder
import org.godotengine.godot.Calls
import org.godotengine.godot.Godot
import org.json.JSONObject
object CardsWindowRegression {
    private val originalArguments = listOf("--existing-host-argument", "--main-pack", "res://lumo_game.pck",
                                           "--rendering-method", "gl_compatibility")
    private val windowCalls = listOf("immersive:false:true", "edge:true:true", "bars")
    private val cards = """{"game":"cards","cardsToken":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"}"""
    private val session = "11111111-1111-4111-8111-111111111111"
    private fun hub(game: String = "games", owner: String? = session,
                    launchSession: String = session): Pair<LumoGameActivity, LumoHostPlugin> {
        val activity = launch(JSONObject().put("game", game).put("grade", 2)
            .put("sessionId", launchSession).toString())
        activity.intent.putExtra(GameEventStore.CALLER_RETURN_SESSION, owner)
        return activity to (activity.getHostPlugins(activity.engine!!).single() as LumoHostPlugin)
    }
    private fun requestWorld(plugin: LumoHostPlugin, value: String = session): Boolean {
        // Reflection keeps the same regression executable on the original
        // host, where the safe handoff is absent rather than a compile error.
        val method = plugin.javaClass.methods.singleOrNull { it.name == "requestWorldFromHub" &&
            it.parameterTypes.toList() == listOf(String::class.java) }
        check(method != null) { "Hub has no caller-owned World handoff" }
        check(method.isAnnotationPresent(org.godotengine.godot.plugin.UsedByGodot::class.java))
        return method.invoke(plugin, value) as Boolean
    }
    private fun launch(raw: String): LumoGameActivity {
        Calls.reset()
        val activity=LumoGameActivity()
        activity.intent=Intent().putExtra("lumoLaunchOptions", raw)
        activity.onCreate(null)
        return activity
    }
    @JvmStatic fun main(args: Array<String>) {
        when (args[0]) {
            "hub-main-return", "hub-main-guards", "hub-main-engine", "hub-main-storage",
            "hub-main-recreated" -> MainReturnRegression.run(args[0])
            "hub-world-handoff" -> {
                val (activity, plugin) = hub()
                check(requestWorld(plugin))
                check(requestWorld(plugin)) { "Same accepted handoff must be idempotent" }
                check(GameEventStore.returns == 1 && GameEventStore.rewards == 0)
                check(activity.resultIntent == null) { "Result must be dispatched on the UI thread" }
                Calls.dispatch()
                val result = activity.resultIntent!!
                check(result.getStringExtra("destination") == "games")
                check(result.getStringExtra("openGame") == "world")
                check(result.getStringExtra(GameEventStore.CALLER_RETURN_SESSION) == session)
                check(result.getStringExtra("worldMission") == null && result.getStringExtra("learningResult") == null)
            }
            "hub-world-guards" -> {
                for ((game, owner, launchSession, requested) in listOf(
                    listOf("games", null, session, session),
                    listOf("games", session, session, "22222222-2222-4222-8222-222222222222"),
                    listOf("games", session, "22222222-2222-4222-8222-222222222222", session),
                    listOf("games", "", "", ""),
                    listOf("games", "not-a-session", "not-a-session", "not-a-session"),
                    listOf("kart", session, session, session),
                    listOf("run", session, session, session),
                    listOf("world", session, session, session),
                    listOf("learning", session, session, session),
                    listOf("cards", session, session, session))) {
                    val (activity, plugin) = hub(game!!, owner, launchSession!!)
                    check(!requestWorld(plugin, requested!!)) { "Foreign handoff accepted: $game/$owner/$launchSession/$requested" }
                    check(GameEventStore.returns == 0 && GameEventStore.rewards == 0)
                    check(Calls.ui.isEmpty() && activity.resultIntent == null)
                }
            }
            "hub-world-storage" -> {
                val (activity, plugin) = hub()
                GameEventStore.failReturn = true
                check(!requestWorld(plugin)) { "A failed durable return must keep the hub open" }
                check(GameEventStore.returns == 0 && Calls.ui.isEmpty() && activity.resultIntent == null)
                GameEventStore.failReturn = false
                check(requestWorld(plugin)) { "Retry after storage recovery was lost" }
                Calls.dispatch()
                check(GameEventStore.returns == 1 && activity.resultIntent!!.getStringExtra("openGame") == "world")
            }
            "hub-world-after-exit" -> {
                val (activity, plugin) = hub()
                check(plugin.returnToApp("games", "{}"))
                check(!requestWorld(plugin)) { "An already accepted generic exit cannot become a World handoff" }
                Calls.dispatch()
                check(GameEventStore.returns == 1)
                check(activity.resultIntent!!.getStringExtra("destination") == "games")
                check(activity.resultIntent!!.getStringExtra(GameEventStore.CALLER_RETURN_SESSION) == session)
                check(activity.resultIntent!!.getStringExtra("openGame") == null)
            }
            "hub-world-mission-rejected" -> {
                val (activity, plugin) = hub()
                val mission = JSONObject("""{"version":1,"id":"school_numbers","requestId":"world-school-native-001","subject":"Mathematik","grade":2,"returnGame":"world"}""")
                val payload = JSONObject().put("sessionId", session).put("worldMission", mission).toString()
                check(!plugin.returnToApp("learn", payload)) { "Hub must not bypass the original WorldMissionContract" }
                check(GameEventStore.returns == 0 && GameEventStore.rewards == 0 && activity.resultIntent == null)
            }
            "world-return" -> {
                val session = "11111111-1111-4111-8111-111111111111"
                val activity = launch(JSONObject().put("game", "world").put("grade", 2)
                    .put("sessionId", session).toString())
                activity.intent.putExtra(GameEventStore.CALLER_RETURN_SESSION, session)
                val plugin = activity.getHostPlugins(activity.engine!!).single() as LumoHostPlugin
                val mission = JSONObject("""{"version":1.0,"id":"school_numbers","requestId":"world-school-native-001","subject":"Mathematik","grade":2.0,"returnGame":"world"}""")
                val payload = JSONObject().put("sessionId", session).put("worldMission", mission).toString()
                val foreign = JSONObject(payload).put("sessionId", "22222222-2222-4222-8222-222222222222").toString()
                val unearned = JSONObject(payload).put("status", "completed").put("game", "world")
                    .put("resultId", "should-never-pay").put("stars", 100).toString()
                for (bad in listOf("{", foreign, unearned, payload.padEnd(2001),
                    JSONObject(payload).put("worldMission", JSONObject(mission.toString()).put("grade", 3)).toString(),
                    JSONObject(payload).put("worldMission", JSONObject(mission.toString()).put("owner", "child-b")).toString())) {
                    check(!plugin.returnToApp("learn", bad)) { "Malformed or foreign school return accepted" }
                    check(GameEventStore.returns == 0 && GameEventStore.rewards == 0) { "Rejected school return reached storage" }
                    check(activity.resultIntent == null)
                }
                check(!plugin.returnToApp("games", payload)) { "School mission entered the generic games return" }
                check(plugin.returnToApp("learn", payload)) { "Legitimate saved-number request rejected" }
                check(GameEventStore.returns == 1 && GameEventStore.rewards == 0)
                Calls.dispatch()
                val result = activity.resultIntent!!
                check(result.getStringExtra(GameEventStore.CALLER_RETURN_SESSION) == session)
                check(result.getStringExtra("destination") == "learn")
                val returned = JSONObject(result.getStringExtra("worldMission")!!)
                check(returned.opt("grade") == 2 && returned.opt("version") == 1)
                check(returned.getString("requestId") == "world-school-native-001")
            }
            "cards" -> {
                val activity=launch(cards)
                check(Calls.events.take(2)==listOf("android-edge","super:create")) { "Cards window initialization must precede Godot creation" }
                check(activity.startedArguments==originalArguments+listOf("--edge_to_edge")) { "Cards must expose actual insets while keeping its full viewport" }
                repeat(2) { check(activity.getCommandLine()==activity.startedArguments) }
                check(activity.inheritedArguments==listOf("--existing-host-argument")) { "Mutated inherited launch arguments" }
                activity.onResume()
                check(Calls.window()==windowCalls) { "Missing or incorrect Cards resume initialization" }
                check(Calls.events.indexOf("super:resume")<Calls.events.indexOf("immersive:false:true"))
                activity.onGodotMainLoopStarted()
                check(Calls.window()==windowCalls && Calls.ui.size==1) { "Main-loop callback must dispatch to the UI thread" }
                Calls.dispatch()
                check(Calls.window()==windowCalls+windowCalls)
                activity.onPause(); activity.onResume()
                check(Calls.window()==windowCalls+windowCalls+windowCalls) { "Resume must reapply current engine flags" }
                check(activity.engine?.immersive==false && activity.engine?.edge==true)
            }
            "delayed-engine" -> {
                val activity=launch(cards)
                activity.onStart()
                check("bind" in Calls.events)
                activity.engine=null
                activity.onResume()
                check(Calls.window().isEmpty()) { "Engine not available yet" }
                check("pulse:true" !in Calls.events) { "Missing authority must not start an active Cards lease" }
                activity.connection!!.onServiceConnected(ComponentName(), object : IBinder {})
                check(activity.engine==null && Calls.window().isEmpty()) { "Authority binding must not invent an engine" }
                check(Calls.events.last()=="pulse:true") { "Live authority must renew Cards even before the engine is available" }
                activity.engine=Godot().apply { edge=true }
                activity.onGodotMainLoopStarted()
                check(Calls.window().isEmpty())
                Calls.dispatch()
                check(Calls.window()==windowCalls) { "Main-loop start must recover the late engine" }
            }
            "non-cards" -> {
                for (raw in listOf("""{"game":"kart"}""", """{"game":"learning"}""",
                                   """{"game":"build"}""", """{"game":"jump"}""", "{}", "malformed")) {
                    val activity=launch(raw)
                    check(activity.startedArguments==originalArguments) { "Changed non-Cards arguments: "+raw }
                    check(activity.getCommandLine()==originalArguments)
                    activity.onResume(); activity.onGodotMainLoopStarted(); activity.onPause()
                    check("android-edge" !in Calls.events && Calls.window().isEmpty() && Calls.ui.isEmpty()) { "Changed non-Cards window lifecycle: "+raw }
                    check(Calls.events.count { it=="super:resume" }==1 && Calls.events.count { it=="super:main-loop" }==1)
                    val speech=raw.contains("learning") || raw.contains("build")
                    check(("speech:create" in Calls.events)==speech)
                    if (speech) check(Calls.events.filter { it.startsWith("speech:") }==
                        listOf("speech:create","speech:active:true","speech:active:false")) { "Changed speech lifecycle" }
                }
            }
            "authority" -> {
                val activity=launch(cards)
                activity.onStart()
                check("bind" in Calls.events)
                activity.connection!!.onServiceConnected(ComponentName(), object : IBinder {})
                activity.onResume()
                check(Calls.events.last()=="pulse:true") { "Live authority must remain active after window initialization" }
                activity.onPause()
                check(Calls.events.takeLast(2)==listOf("pulse:false","super:pause"))
                activity.onResume()
                check(Calls.events.last()=="pulse:true")
                activity.onStop()
                check(Calls.events.takeLast(3)==listOf("pulse:false","unbind","super:stop")) { "Window hook bypassed authority release" }
            }
            else -> error("Unknown window regression")
        }
        println("CARDS_WINDOW_CALLS_PASS "+args[0]+" (JVM boundary adapters; no Android pixels or measured insets)")
    }
}
''',
}


MAIN_RETURN_ADAPTER = r'''
package dev.ullmann.lumo
import android.app.Activity
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.util.Log
import org.godotengine.godot.Calls

// Only Android/Flutter/store/process boundaries are adapters. The complete
// production onActivityResult method is appended verbatim below.
class TestReply {
    val values = mutableListOf<Any?>()
    fun success(value: Any?) { values.add(value) }
    val errors = ArrayList<String>()
    fun error(code: String, message: String?, details: Any?) { errors.add(code) }
}
class ResultReceiver {
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) = false
}
object GameStartJournal {
    fun finish(context: Any, id: String, time: Long, outcome: String, note: String?) {}
}
object MainReturnRegression {
    private val session = "11111111-1111-4111-8111-111111111111"
    private fun newHost(scene: String = "games"): MainReturnProbe {
        Calls.reset()
        GameEventStore.completed = 0
        GameEventStore.commitMatches = true
        GameEventStore.failCommit = false
        return MainReturnProbe().apply {
            pendingGame = TestReply()
            pendingGameScene = scene
            pendingCallerReturnSession = session
        }
    }
    private fun data(destination: String = "games", owner: String? = session,
                     openGame: String? = "world") = Intent()
        .putExtra("destination", destination).putExtra("openGame", openGame)
        .putExtra(GameEventStore.CALLER_RETURN_SESSION, owner).putExtra("gamePid", 123)
    private fun response(reply: TestReply): Map<*, *>? = reply.values.single() as? Map<*, *>
    fun run(mode: String) {
        when (mode) {
            "hub-main-return" -> {
                val host = newHost()
                val reply = host.pendingGame!!
                host.onActivityResult(host.gameRequest, Activity.RESULT_OK, data())
                check(response(reply) == mapOf("destination" to "games", "openGame" to "world"))
                check(GameEventStore.completed == 1)
                check(host.pendingGame == null && host.pendingGameScene == null && host.pendingCallerReturnSession == null)
            }
            "hub-main-guards" -> {
                for (scene in listOf("world", "kart", "run", "learning", "cards")) {
                    val host = newHost(scene)
                    val reply = host.pendingGame!!
                    host.onActivityResult(host.gameRequest, Activity.RESULT_OK, data())
                    check(response(reply)?.containsKey("openGame") != true) { "Promoted source $scene" }
                }
                for ((target, next, code) in listOf(Triple("learn", "world", Activity.RESULT_OK),
                        Triple("games", "kart", Activity.RESULT_OK), Triple("games", "world", 0))) {
                    val host = newHost()
                    val reply = host.pendingGame!!
                    host.onActivityResult(host.gameRequest, code, data(target, openGame = next))
                    check(response(reply)?.containsKey("openGame") != true)
                }
                val unmatched = newHost()
                val unmatchedReply = unmatched.pendingGame!!
                GameEventStore.commitMatches = false
                unmatched.onActivityResult(unmatched.gameRequest, Activity.RESULT_OK, data())
                check(response(unmatchedReply) == mapOf("destination" to "games"))
                val foreign = newHost()
                val foreignReply = foreign.pendingGame!!
                foreign.onActivityResult(foreign.gameRequest, Activity.RESULT_OK,
                    data(owner = "22222222-2222-4222-8222-222222222222"))
                check(foreignReply.values.isEmpty() && GameEventStore.completed == 0)
                val missing = newHost()
                val missingReply = missing.pendingGame!!
                missing.onActivityResult(missing.gameRequest, Activity.RESULT_OK, data(owner = null))
                check(response(missingReply) == mapOf("destination" to "games"))
                check(GameEventStore.completed == 0)
            }
            "hub-main-engine" -> {
                val host = newHost()
                val reply = host.pendingGame!!
                host.engineRunning = true
                host.onActivityResult(host.gameRequest, Activity.RESULT_OK, data())
                check(reply.values.isEmpty() && Calls.delayed.size == 1 && GameEventStore.completed == 0)
                host.engineRunning = false
                Calls.dispatchDelayed()
                check(response(reply)?.get("openGame") == "world")
                val stuck = newHost()
                val stuckReply = stuck.pendingGame!!
                stuck.engineRunning = true
                stuck.onActivityResult(stuck.gameRequest, Activity.RESULT_OK, data())
                repeat(100) { Calls.dispatchDelayed() }
                check(response(stuckReply) == mapOf("destination" to "games")) {
                    "Engine wait limit must not authorize World while the old engine still runs"
                }
            }
            "hub-main-storage" -> {
                val host = newHost()
                val reply = host.pendingGame!!
                GameEventStore.failCommit = true
                host.onActivityResult(host.gameRequest, Activity.RESULT_OK, data())
                check(reply.values.isEmpty() && host.pendingGame === reply &&
                    host.pendingCallerReturnSession == session && Calls.delayed.size == 1)
                GameEventStore.failCommit = false
                Calls.dispatchDelayed()
                check(response(reply)?.get("openGame") == "world" && GameEventStore.completed == 1)
            }
            "hub-main-recreated" -> {
                val host = newHost()
                val oldReply = host.pendingGame!!
                host.pendingGame = null
                host.pendingGameScene = null
                host.pendingCallerReturnSession = null
                host.onActivityResult(host.gameRequest, Activity.RESULT_OK, data())
                check(oldReply.values.isEmpty() && GameEventStore.completed == 0 && Calls.delayed.isEmpty())
                val destroyed = newHost()
                val destroyedReply = destroyed.pendingGame!!
                destroyed.isDestroyed = true
                destroyed.onActivityResult(destroyed.gameRequest, Activity.RESULT_OK, data())
                check(destroyedReply.values.isEmpty() && GameEventStore.completed == 0)
            }
        }
    }
}
class MainReturnProbe : Activity() {
    companion object { const val RESULT_OK = Activity.RESULT_OK }
    var localBackup: ResultReceiver? = null
    var kartFriends: ResultReceiver? = null
    val gameRequest = 77
    var pendingGame: TestReply? = null
    var pendingGameScene: String? = null
    var pendingCallerReturnSession: String? = null
    var pendingStartId: String? = null
    var isDestroyed = false
    var engineRunning = false
    fun engineProcessRunning(pid: Int? = null) = engineRunning
    fun journal(block: () -> Unit) { block() }
    fun refreshLoadTimes(log: String) {}
    fun readOwnLog() = ""
'''


if __name__ == '__main__':
    unittest.main()
