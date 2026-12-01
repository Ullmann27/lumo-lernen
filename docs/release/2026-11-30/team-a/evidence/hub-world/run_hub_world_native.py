"""Run exact native handoff code with explicit, small boundary adapters.

No assets, scene rendering, PCK export, Android runtime or release gates are
substituted by this method-level check. The checked-in helper also runs from
the existing complete host_bridge_regression on a fully materialized project.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
NATIVE = HERE.parent / 'hub-world-native'
ENGINE = Path('/tmp/lumo-release-a-20261130/production-agent/tools/native-tools/bin/'
              'Godot_v4.6.3-stable_linux.x86_64')
BASE = '9616e292c468cea6022351d0eae527248b30d3bf'

parser = argparse.ArgumentParser()
parser.add_argument('--original', action='store_true')
args = parser.parse_args()
available = int(next(line.split()[1] for line in Path('/proc/meminfo').read_text().splitlines()
                     if line.startswith('MemAvailable:'))) * 1024
if available < 768 * 1024 * 1024:
    raise SystemExit('Less than 768 MiB available; small native method check not started')

def sha(data):
    return hashlib.sha256(data).hexdigest()

def source(path):
    if args.original:
        return subprocess.check_output(['git', 'show', BASE + ':' + path], cwd=NATIVE)
    return (NATIVE / path).read_bytes()

bridge = source('scripts/systems/host_bridge.gd')
hub = source('scripts/games/game_hub.gd')
routes = source('scripts/games/game_hub_routes.gd')
helper = (NATIVE / 'scripts/tests/helpers/hub_world_handoff_checks.gd').read_bytes()
text = hub.decode()
start = text.index('func _open_game(destination: String) -> void:')
end = text.index('\n\nfunc ', start)
click = text[start:end] + '\n'
wrapper = '''extends Node3D
const PORTALS = preload("res://scripts/games/game_hub_routes.gd")
var _subtitle: Label
var _grade: OptionButton
var _subject: OptionButton
var _choice_buttons: Array[Button] = []
''' + click
router = '''extends Node
const SCENES = {"world": "res://scenes/creative/lumo_world.tscn"}
var launch_options: Dictionary = {}
var navigations: Array[String] = []
func goto(destination: String) -> void:
	navigations.append(destination)
func should_return_to_world(_destination: String) -> bool:
	return false
'''
driver = '''extends SceneTree
const CHECKS = preload("res://scripts/tests/helpers/hub_world_handoff_checks.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var passed: bool = CHECKS.run(self)
	quit(0 if passed else 1)
'''
report = {
    'scope': 'Godot 4.6.3 actual HostBridge and exact Hub._open_game body; observable host/router adapters',
    'base_commit': BASE, 'original_sources': args.original, 'available_bytes_before': available,
    'engine_sha256': sha(ENGINE.read_bytes()),
    'source_hashes': {'host_bridge.gd': sha(bridge), 'game_hub.gd': sha(hub),
                      'game_hub_routes.gd': sha(routes), 'checks.gd': sha(helper)},
    'adapter_hashes': {'exact_click_body': sha(click.encode()), 'hub_wrapper': sha(wrapper.encode()),
                       'router': sha(router.encode()), 'driver': sha(driver.encode())},
    'full_game_import_tested': False, 'apk_tested': False, 'pck_tested': False,
}
with tempfile.TemporaryDirectory(prefix='lumo-hub-world-methods-') as name:
    root = Path(name)
    files = {
        'scripts/systems/host_bridge.gd': bridge,
        'scripts/games/game_hub.gd': wrapper.encode(),
        'scripts/games/game_hub_routes.gd': routes,
        'scripts/tests/helpers/hub_world_handoff_checks.gd': helper,
        'router.gd': router.encode(), 'run.gd': driver.encode(),
        'project.godot': b'''config_version=5
[application]
config/name="Lumo hub World method regression"
[autoload]
HostBridge="*res://scripts/systems/host_bridge.gd"
SceneRouter="*res://router.gd"
[rendering]
renderer/rendering_method="gl_compatibility"
''',
    }
    for path, data in files.items():
        target = root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
    result = subprocess.run([str(ENGINE), '--headless', '--path', str(root), '--script', 'run.gd'],
                            capture_output=True, text=True, timeout=30,
                            env={**os.environ, 'XDG_DATA_HOME': str(root / 'user-data')})
    report.update(exit_code=result.returncode, stdout=result.stdout, stderr=result.stderr)
print(result.stdout + result.stderr)
label = 'red' if args.original else 'green'
(HERE / ('hub-world-native-' + label + '.json')).write_text(json.dumps(report, indent=2) + '\n')
failed = result.returncode or 'SCRIPT ERROR:' in result.stderr or 'ERROR:' in result.stderr
raise SystemExit(1 if failed else 0)
