import datetime
import hashlib
import json
from pathlib import Path

root = Path('/tmp/lumo-release-a-20261130/games-agent/native-continuity-merge')
plan = json.loads((root / 'prepared-merge.json').read_text())
pre = json.loads((root / 'prepublication-readback-proof.json').read_text())
api = json.loads((root / 'publication-api-readbacks.json').read_text())
expected = 'a21a8b3013bd5b114dc1bf81823d93bb8013fd1a'
assert pre['commit'] == expected
assert api['before']['object']['sha'] == plan['parents'][0]
assert api['after']['object']['sha'] == expected
assert api['commit']['sha'] == expected
assert api['commit']['tree']['sha'] == plan['expected_tree']
assert [p['sha'] for p in api['commit']['parents']] == plan['parents']
pr = api['pr']
assert pr['number'] == 251 and pr['draft'] and pr['state'] == 'open' and not pr['merged']
assert pr['head'] == plan['branch'] and pr['head_sha'] == expected
assert pr['base'] == 'fix/lumo-kart-seated-root-binding-20261130'
assert pr['body'] == (root / 'pr251-body.md').read_text()
proof = dict(pre)
proof.update({'schema': 'lumo.native-continuity-integration/v1',
              'verified_at': datetime.datetime.now(datetime.timezone.utc).isoformat(),
              'branch_updated': True,
              'branch_update': {'expected_sha': plan['parents'][0], 'force': False,
                                'observed_after': expected, 'readback_passed': True},
              'pull_request': {k: pr[k] for k in ('number', 'url', 'state', 'draft', 'merged', 'base', 'base_sha', 'head', 'head_sha', 'title')},
              'independent_review': api['independent_review'],
              'tests': {'unchanged_helper_tests_passed': 39, 'skipped': 0,
                        'full_native_acceptance': False, 'android_acceptance': False},
              'canonical_tree_reproduction_script': 'prepare_merge.py',
              'input_tree_metadata': 'tree-inputs.json',
              'remote_api_readback_evidence': 'publication-api-readbacks.json'})
(root / 'native-continuity-integration-proof.json').write_text(json.dumps(proof, indent=2) + '\n')
summary = f'''# Native Continuity-Integration: gesicherter Quellcheckpoint

- Branch: {plan['branch']}
- Commit: {expected}
- Tree: {plan['expected_tree']}
- Erster Elterncommit: {plan['parents'][0]}
- Zweiter Elterncommit: {plan['parents'][1]}
- Draft-PR: {pr['url']}

Der eigene Releasezweig wurde per Fast-Forward mit erwarteter Ausgangs-SHA aktualisiert.
Die aktualisierte Branch-Ref, der Zweielterncommit und der weiterhin offene Draft-PR
wurden danach unabhängig zurückgelesen. Kein Main-, Hostpin-, PCK- oder Paketupdate.

## Erhaltung und Rücklesung

47 Eingangs-Treeobjekte wurden unabhängig kanonisch nachgehasht. Der daraus berechnete
Zieltree stimmt mit dem GitHub-Tree überein. Alle16 geänderten Unterbäume und452 direkte
Einträge wurden vollständig zurückgelesen. Der Commit-Compare enthält exakt45 geplante
Änderungspfade. Alle16 Sitz-/Hub-Pfade bleiben unverändert; insbesondere der ganze
scripts-Baum. Auch assets, scenes, ci, Engine-/Exportkonfiguration, Kandidatenadapter
und Source-/Provenance-Verträge blieben unverändert.

58 Textdateien wurden vollständig zurückgelesen und unabhängig gehasht; die7 neuen
Textdateien zusätzlich byteweise verglichen. Die3 historischen komprimierten
Belegdateien wurden mit unveränderten Git-Blob-IDs übernommen, ohne lokale Downloads
oder neue fachliche Freigabe ihrer historischen Inhalte.

## Tatsächlich geprüft und noch offen

39 unveränderte Git-Helfertests bestanden unabhängig mit temporären lokalen
Git-Repositories, ohne Skip. Der zusätzliche unabhängige Integrationsreview ist
im maschinenlesbaren Nachweis gebunden. Die vorbestehenden Sitz-/Hub-Belege bleiben
erhalten. Vollständige native Anbieter-/Ressourcen-/PCK- und Android-/Geräte-/Store-
Abnahme bleiben offen. Es wurde kein Flutter-, Godot-, JVM- oder Android-Compiler
für diese Zusammenführung gestartet.
'''
for a,b in [('Alle16', 'Alle 16'), ('und452', 'und 452'), ('exakt45', 'exakt 45'),
            ('die7', 'die 7'), ('Die3', 'Die 3')]:
    summary = summary.replace(a,b)
(root / 'native-continuity-integration-summary.md').write_text(summary)
files = ['independent-native-review.json', 'prepare_merge.py', 'finalize_evidence.py', 'tree-inputs.json', 'prepared-merge.json',
         'expected-trees.json', 'readback-text-files.json', 'prepublication-readback-proof.json',
         'pr251-body.md', 'publication-api-readbacks.json', 'native-continuity-integration-proof.json',
         'native-continuity-integration-summary.md']
files += ['remote-readback/' + f['path'] for f in pre['readback_text_files']]
(root / 'native-continuity-integration.sha256').write_text(''.join(hashlib.sha256((root / p).read_bytes()).hexdigest() + '  ' + p + '\n' for p in files))
for p in ('native-continuity-integration-proof.json', 'native-continuity-integration-summary.md', 'native-continuity-integration.sha256'):
    print(p + ' ' + hashlib.sha256((root / p).read_bytes()).hexdigest())
print('manifest_files=' + str(len(files)))
