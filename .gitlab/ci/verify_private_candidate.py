"""Fail early if the tested private Godot branch cannot be read with this job's token."""
import json
import os
from pathlib import Path
import subprocess
from host_ci import (environment, private_native_candidate_ref, read_contract,
                     verify_source_contract)

root = Path(__file__).resolve().parents[2]
contract = read_contract()
if contract["native_transport_mode"] != "gitlab_private_candidate":
    raise RuntimeError("Private candidate mode required")
if not os.environ.get("CI_JOB_TOKEN"):
    raise RuntimeError("The pipeline has no scoped GitLab job token")
proof = verify_source_contract(root, contract, dict(os.environ))
env = environment(root, contract, "intelligence-tests", "")
ref = private_native_candidate_ref(contract)
actual = subprocess.check_output(
    ["git", "--no-replace-objects", "ls-remote", "--refs",
     contract["native_canonical_url"], ref], cwd=root, env=env, text=True
).strip()
if actual != contract["native_commit"] + "\t" + ref:
    raise RuntimeError("Private GitLab Godot branch missing or not pinned to the verified commit")
dest = root / ".ci-state/source/PRIVATE-GODOT-ACCESS.json"
dest.parent.mkdir(parents=True, exist_ok=True)
dest.write_text(json.dumps({**proof, "native_ref": ref, "readable_by_job": True}, indent=2) + "\n")
print("Private Godot ref confirmed; exact tree remains required on real checkout")
