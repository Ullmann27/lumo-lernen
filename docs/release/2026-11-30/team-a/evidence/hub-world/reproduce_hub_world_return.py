"""Reproduce the original hub-to-World return mismatch using production Kotlin.

Android and Godot classes use the existing project's explicit JVM adapters.
No Android runtime, PCK or game scene is executed by this probe.
"""
from pathlib import Path
import hashlib
import json
import os
import subprocess
import sys

HOST = Path('/tmp/lumo-release-a-20261130/host')
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HOST))
from scripts.tests import test_embedded_android as fixture

os.environ['JAVA_HOME'] = '/workspace/scratch/4b4db79c455b/toolchain/jdk21'
os.environ['GRADLE_HOME'] = '/workspace/scratch/4b4db79c455b/toolchain/gradle-8.11.1'
os.environ['LUMO_TEST_JSON_JAR'] = ('/workspace/scratch/4b4db79c455b/toolchain/gradle-cache/'
    'caches/modules-2/files-2.1/org.json/json/20240303/'
    'ebb88e8fb5122b7506d5cf1d69f1ccdb790d22a/json-20240303.jar')

extra = r'''
            "hub-world-return" -> {
                val session = "11111111-1111-4111-8111-111111111111"
                val activity = launch(JSONObject().put("game", "games").put("grade", 2)
                    .put("sessionId", session).toString())
                val plugin = activity.getHostPlugins(activity.engine!!).single() as LumoHostPlugin
                val mission = JSONObject("""{"version":1,"id":"school_numbers","requestId":"world-school-native-001","subject":"Mathematik","grade":2,"returnGame":"world"}""")
                val payload = JSONObject().put("sessionId", session).put("worldMission", mission).toString()
                val accepted = plugin.returnToApp("learn", payload)
                println("HUB_WORLD_OBSERVED host_game=" + JSONObject(activity.options()).getString("game") +
                    " accepted=" + accepted + " stored_returns=" + GameEventStore.returns)
                check(accepted) { "Hub-entered World cannot open its school lesson through this host session" }
            }
'''
original = fixture.WINDOW_ADAPTERS['CardsWindowRegression.kt']
needle = '            "world-return" -> {'
assert original.count(needle) == 1
fixture.WINDOW_ADAPTERS['CardsWindowRegression.kt'] = original.replace(needle, extra + needle)
suite = fixture.EmbeddedCardsWindowTest
report = {
    'scope': 'Production Kotlin Activity/plugin and WorldMissionContract; existing JVM adapters only',
    'native_commit': '9616e292c468cea6022351d0eae527248b30d3bf',
    'source_hashes': {name: hashlib.sha256((HOST / name).read_bytes()).hexdigest()
                      for name in ['tools/auto_install/LumoGameActivity.kt',
                                   'tools/auto_install/GameEventStore.kt']},
    'runs': [],
}
suite.setUpClass()
try:
    for scenario in ['world-return', 'hub-world-return']:
        result = subprocess.run([suite.java, '-cp', suite.classpath,
            'dev.ullmann.lumo.CardsWindowRegression', scenario],
            capture_output=True, text=True, timeout=60)
        report['runs'].append({'scenario': scenario, 'exit': result.returncode,
                              'stdout': result.stdout, 'stderr': result.stderr})
        print(scenario, 'exit', result.returncode)
        print(result.stdout + result.stderr)
finally:
    suite.doClassCleanups()
(HERE / 'hub-world-original-reproduction.json').write_text(json.dumps(report, indent=2) + '\n')
assert report['runs'][0]['exit'] == 0, 'The direct World positive control failed'
raise SystemExit(report['runs'][1]['exit'])
