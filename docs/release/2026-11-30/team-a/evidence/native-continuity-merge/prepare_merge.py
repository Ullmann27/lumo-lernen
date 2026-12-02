import copy
import hashlib
import json
from pathlib import Path

ROOT = Path('/tmp/lumo-release-a-20261130/games-agent/native-continuity-merge')
REVIEW = ROOT.parent / 'continuity-review'
META = json.loads((ROOT / 'tree-inputs.json').read_text())
OUT = ROOT / 'new-files'
OUT.mkdir(exist_ok=True)

def git_hash(kind, content):
    return hashlib.sha1(kind.encode() + b' ' + str(len(content)).encode() + b'\0' + content).hexdigest()

def tree_hash(entries):
    ordered = sorted(entries, key=lambda e: (e['path'] + ('/' if e['type'] == 'tree' else '')).encode('utf-8'))
    payload = b''.join(e['mode'].lstrip('0').encode() + b' ' + e['path'].encode('utf-8') + b'\0' + bytes.fromhex(e['sha']) for e in ordered)
    return git_hash('tree', payload)

for sha, tree in META['tree_objects'].items():
    assert tree_hash(tree['tree']) == sha, f'Noncanonical input tree: {sha}'

def original_entry(side, path):
    parent, _, name = path.rpartition('/')
    sha = META['paths'][side].get(parent)
    if sha is None:
        return None
    return next((e for e in META['tree_objects'][sha]['tree'] if e['path'] == name), None)

incoming = {f['path']: original_entry('theirs', f['path']) for f in META['incoming']}
for f in META['incoming']:
    assert incoming[f['path']]['sha'] == f['sha']
assert not (set(incoming) & {f['path'] for f in META['preserved']})

note_path = 'docs/engineering/TEAM_A_CONTINUITY_INTEGRATION_20261130.md'
notice = ('## Aktueller Integrationshinweis: Team A\n\n'
          'Vor der Fortsetzung den [aktuellen Integrationshinweis]('
          + note_path + ') lesen. Er ordnet die historischen Continuity-Statuswerte '
          'ein und hält die für diesen Auftrag geltende Produktionsreihenfolge fest. '
          'Bestehende Qualitäts- und Veröffentlichungsschranken bleiben erhalten.\n\n')
new_data = {}
for path in ('AGENTS.md', 'CLAUDE.md'):
    original = (REVIEW / 'native' / path).read_text()
    title, rest = original.split('\n', 1)
    new_data[path] = (title + '\n\n' + notice + rest.lstrip('\n')).encode()
    assert original.split('\n', 1)[1].lstrip('\n') in new_data[path].decode()

note = '''# Team A: nativer Integrationscheckpoint vom 30. November 2026

Dieser Quellcheckpoint führt den gesicherten Sitz-/Hub-Stand
54b775611e300e3b07b62a0815da434aa6c0aff0 mit dem geprüften Verfahrensstand aus
PR247, 6025663aac908667c3d4c58d0caf6af54eb5130e, zusammen. Die bestehenden
Sitz- und Hub-Produktänderungen bleiben unverändert erhalten. Der passende
Flutter-/Android-Host ist weiterhin erforderlich.

## Historische Angaben und aktueller Status

Die Dateien [CONTINUITY_ZERO_STAND.md](../CONTINUITY_ZERO_STAND.md),
[config/lumo-continuity.json](../../config/lumo-continuity.json) und das datierte
[Mängelregister](../quality/lumo-defects-20261130.json) beschreiben ihre dort
gebundenen früheren Commit- und Artefaktstände. Ihre Statuswerte sind keine
jetzige Produktfreigabe. Frühere 2110-, PCK-, Geräte- oder Testangaben dürfen
nicht auf diesen gemeinsamen Quellstand übertragen werden. Die Originalbelege
bleiben unverändert; aktuelle Arbeit und offene Gates gehören in das aktuelle
Release-Register. Neue Kandidaten benötigen ihre eigene vollständige
Source-/Tree-, Ressourcen-, PCK-/Paket- und Testbindung.

## Geltende Produktionsreihenfolge

Für den aktiven Masterauftrag ist Render der bevorzugte externe Produktions-
und Auslieferungsweg. Bei einem technischen Blocker wird der bereits
nachgewiesene vorhandene Alternativweg verwendet. Bestehende Produzenten,
verifizierte Werkzeuge und gültige laufende Builds weiterverwenden. Vorhandene
Qualitäts-, Anbieter-, Kosten-, Ressourcen- und Signaturgrenzen bleiben erhalten;
dieser Hinweis aktiviert keinen Dienst und erteilt keine öffentliche Freigabe.

## Git-Helfer und Zweiggrenzen

Alle acht gemeinsamen Helper-/README-/Testdateien aus PR247 werden gemeinsam
übernommen. git_transport.py akzeptiert weiterhin ausschließlich
integration/lumo-*; auch der beigefügte Bundle-Helfer unterstützt keinen
release/*-Quellzweig. Diese Schutzregeln bleiben unverändert. Für einen späteren
Transport einen ausdrücklich autorisierten passenden Integrationsref am selben
kanonischen Commit oder den vorhandenen regulären Git-/Reviewweg verwenden.
Kein Force-Push, Main-Update, Mirror oder Überschreiben paralleler Arbeit.

## Nachweise und noch offene Abnahme

Die unveränderten Helperdateien aus 6025663 wurden unabhängig in temporären
lokalen Git-Repositories geprüft: 15 Transport-, 15 Handoff- und 9 Vendor-Tests
bestanden, insgesamt 39 ohne Skip. [Testbindung und Rohlogs](../evidence/team-a-continuity-integration-20261130/independent-git-helper-tests.json)
dokumentieren den tatsächlichen engen Umfang. Die vorhandenen
[Hub-Nachweise](HUB_WORLD_HANDOFF_20261130.md) und
[Sitz-Nachweise](KART_SEATED_ROOT_BINDING.md) bleiben separat erhalten.

Damit sind weder die vollständigen nativen Prüfungen, die Anbieterabnahme,
ein neuer PCK-/Android-Bau noch Geräte-, Grafik- oder Storefreigaben bestanden.
Dieser Merge ändert keinen Hostpin und erzeugt kein neues Veröffentlichungspaket.
'''
new_data[note_path] = note.encode()

evidence = 'docs/evidence/team-a-continuity-integration-20261130/'
results = json.loads((REVIEW / 'independent-test-results.json').read_text())
suites = []
for result, count in zip(results, (15, 15, 9)):
    name = Path(result['log']).name
    content = (REVIEW / name).read_bytes()
    assert result['exit_code'] == 0
    assert f'Ran {count} tests'.encode() in content and content.rstrip().endswith(b'OK')
    new_data[evidence + name] = content
    suites.append({'suite': result['suite'], 'command': result['command'], 'tests_passed': count,
                   'exit_code': result['exit_code'], 'wall_seconds': result['seconds'],
                   'raw_log': name, 'raw_log_sha256': hashlib.sha256(content).hexdigest()})
shared = ['tools/ci/git_identity_guard.py', 'tools/ci/git_transport.py',
          'tools/ci/local_first_bridge/README.md', 'tools/ci/local_first_bridge/git_bridge.py',
          'tools/ci/local_first_bridge/test_git_bridge.py', 'tools/ci/local_first_handoff.py',
          'tools/ci/test_git_transport.py', 'tools/ci/test_local_first_handoff.py']
helper_files = []
for path in shared:
    data = (REVIEW / 'native' / path).read_bytes()
    assert data == (REVIEW / 'host' / path).read_bytes()
    assert git_hash('blob', data) == incoming[path]['sha']
    helper_files.append({'path': path, 'git_blob': incoming[path]['sha'],
                         'sha256': hashlib.sha256(data).hexdigest(), 'bytes': len(data)})
summary = {'schema': 'lumo.independent-git-helper-tests/v1',
           'reviewer': '/root/games_integration_audit',
           'source_commit': META['parents'][1], 'source_tree': META['roots']['theirs'],
           'integration_parents': META['parents'],
           'execution_scope': 'Complete unchanged helper files materialized from the source commit; temporary local Git fixtures; no full repository runtime/build test.',
           'helper_files': helper_files, 'suites': suites, 'tests_passed': 39, 'tests_skipped': 0,
           'historical_product_artifacts_revalidated': False,
           'full_merged_native_suite_executed': False, 'android_acceptance': False,
           'release_accepted': False}
new_data[evidence + 'independent-git-helper-tests.json'] = (json.dumps(summary, indent=2, ensure_ascii=False) + '\n').encode()

edits = {path: dict(entry) for path, entry in incoming.items()}
new_files = []
for path, data in new_data.items():
    file = OUT / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_bytes(data)
    blob = git_hash('blob', data)
    mode = incoming[path]['mode'] if path in incoming else '100644'
    edits[path] = {'path': path.rsplit('/',1)[-1], 'mode': mode, 'type': 'blob', 'sha': blob}
    new_files.append({'path': path, 'git_blob': blob, 'mode': mode,
                      'sha256': hashlib.sha256(data).hexdigest(), 'bytes': len(data),
                      'content': data.decode('utf-8')})

dirs = set([''])
for path in edits:
    parent = path.rpartition('/')[0]
    while parent:
        dirs.add(parent)
        parent = parent.rpartition('/')[0]
state = {}
for directory in dirs:
    old_sha = META['paths']['ours'].get(directory)
    entries = META['tree_objects'][old_sha]['tree'] if old_sha else []
    state[directory] = {e['path']: dict(e) for e in entries}
for path, entry in edits.items():
    parent = path.rpartition('/')[0]
    state[parent][entry['path']] = dict(entry)
new_trees = {}
for directory in sorted(dirs, key=lambda p: len(p.split('/')) if p else 0, reverse=True):
    entries = list(state[directory].values())
    sha = tree_hash(entries)
    new_trees[directory] = {'sha': sha, 'tree': entries}
    if directory:
        parent, _, name = directory.rpartition('/')
        previous = state[parent].get(name)
        assert previous is None or previous['type'] == 'tree', directory
        state[parent][name] = {'path': name, 'mode': '040000', 'type': 'tree', 'sha': sha}

def merged_entry(path):
    parent, _, name = path.rpartition('/')
    return state[parent].get(name) if parent in state else original_entry('ours', path)

for f in META['preserved']:
    assert merged_entry(f['path']) == original_entry('ours', f['path']), f['path']
protected = ['assets', 'scenes', 'scripts', 'shaders', 'ci', 'project.godot', 'export_presets.cfg',
             'tools/cloud', 'config/dual-platform.json', 'tools/verify_dual_platform_provenance.py']
protected_entries = []
for path in protected:
    before = original_entry('ours', path)
    if before is not None:
        after = merged_entry(path)
        assert before == after, path
        protected_entries.append({'path': path, 'entry': before})
for path, expected in edits.items():
    assert merged_entry(path) == expected, path

output = {'repository': 'Ullmann27/lumo-godot', 'branch': 'release/team-a-world-handoff-20261130',
          'parents': META['parents'], 'base_tree': META['roots']['ours'],
          'expected_tree': new_trees['']['sha'],
          'input_trees_independently_reproduced': len(META['tree_objects']),
          'incoming_paths': len(incoming), 'preserved_parent_paths': META['preserved'],
          'protected_entries': protected_entries,
          'tree_elements': [{'path':p, 'mode':e['mode'], 'type':e['type'], 'sha':e['sha']} for p,e in sorted(edits.items())],
          'new_files': new_files}
(ROOT / 'prepared-merge.json').write_text(json.dumps(output, indent=2, ensure_ascii=False) + '\n')
(ROOT / 'expected-trees.json').write_text(json.dumps(new_trees, indent=2) + '\n')
print(json.dumps({k:output[k] for k in ('expected_tree','incoming_paths','input_trees_independently_reproduced')}, indent=2))
print(json.dumps({'new_text_blobs':len(new_files),'overlay_paths':len(edits),'protected_entries':protected_entries}, indent=2))
