#!/usr/bin/env python3
"""Give Git only this job's token for the one reviewed private native mirror."""
import os
import sys

if len(sys.argv) != 2 or sys.argv[1] != 'get':
    raise SystemExit(0)
request = {}
for line in sys.stdin:
    line = line.rstrip('\n')
    if not line:
        break
    key, separator, value = line.partition('=')
    if separator:
        request[key] = value
exact_path = ('continuum-devicce-ai-group1/lumo-godot.git'
              if os.environ.get('LUMO_PRIVATE_NATIVE_CANDIDATE') == '1'
              else 'continuum-devicce-ai-group1/lumo-godot-import-20261130.git')
if (os.environ.get('CI_PROJECT_ID') == '88341389'
        and request.get('protocol') == 'https'
        and request.get('host') == 'gitlab.com'
        and request.get('path') == exact_path
        and os.environ.get('CI_JOB_TOKEN')):
    print('username=gitlab-ci-token')
    print('password=' + os.environ['CI_JOB_TOKEN'])
