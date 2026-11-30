#!/usr/bin/env python3
"""External local execution adapter: delegate Flutter, then pause after real pub success.

This does not build an APK itself or modify the repository builder. It keeps
the native-source cleanup and exact NDK restoration outside the product.
"""
from pathlib import Path
import hashlib, importlib.util, json, os, subprocess, sys, time
from datetime import datetime, timezone
import output_budget as budget

def require(ok, message):
    if not ok:
        raise RuntimeError(message)

def sha(path):
    with Path(path).open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()

def json_read(path):
    def pairs(items):
        result = {}
        for key, value in items:
            require(key not in result, "Duplicate JSON key")
            result[key] = value
        return result
    return json.loads(Path(path).read_text(), object_pairs_hook=pairs)

def regular(path):
    path = Path(path)
    require(path.is_file() and not path.is_symlink(), "Expected a regular phase input: " + str(path))
    return path

def git(root, *args):
    return subprocess.check_output(["git", *args], cwd=root, text=True).strip()

def source_state(root, expected_commit, expected_tree):
    require(git(root, "rev-parse", "HEAD") == expected_commit, "Source HEAD changed")
    require(git(root, "rev-parse", "HEAD^{tree}") == expected_tree, "Source tree changed")
    require(subprocess.run(["git", "diff", "--quiet", "HEAD", "--"], cwd=root).returncode == 0,
            "Tracked source changed")
    return {"commit": expected_commit, "tree": expected_tree, "tracked_source_clean": True}

def log_prefix_with_receipt(path, receipt):
    data = regular(path).read_bytes()
    observed = []
    for line in data.splitlines():
        try:
            value = json.loads(line)
        except (ValueError, UnicodeDecodeError):
            continue
        if isinstance(value, dict) and value.get("schema") == "game.host-native-candidate-import/v1":
            observed.append(value)
    require(observed == [receipt], "Final exporter stdout receipt is absent, duplicated or differs")
    return {"path": str(path), "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()}

def validate_generated_notices(host, pin):
    spec = importlib.util.spec_from_file_location("lumo_original_package_notices", host / "scripts/package_notices.py")
    require(spec is not None and spec.loader is not None, "Original notice verifier missing")
    notices = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(notices)
    main = host / "android/app/src/main"
    class GeneratedNoticeFiles:
        def namelist(self):
            return [p.relative_to(main).as_posix() for p in
                    (main / "assets/lumo_notices").rglob("*") if p.is_file()]
        def read(self, name):
            return regular(main / name).read_bytes()
    return notices.validate_packaged_notices(
        GeneratedNoticeFiles(), (host / notices.POLICY_PATH).read_bytes(), pin)

def validate_phase(config):
    host, native, candidate = (Path(config[name]).resolve(strict=True)
                               for name in ("host", "native", "candidate"))
    require(Path.cwd().resolve() == host, "Builder working directory changed")
    host_state = source_state(host, config["host_commit"], config["host_tree"])
    native_state = source_state(native, config["native_commit"], config["native_tree"])
    require(not git(native, "status", "--porcelain", "--untracked-files=all"),
            "Unexpected native changes must be preserved before cleanup")
    pin_path = regular(host / "config/godot-source.json")
    require(subprocess.check_output(["git", "show", "HEAD:config/godot-source.json"], cwd=host)
            == pin_path.read_bytes(), "Host pin is not the committed pin")
    pin = json_read(pin_path)
    require(pin == {"repository": "https://github.com/Ullmann27/lumo-godot.git",
                    "revision": config["native_commit"], "engine": "4.6.3"}, "Unexpected host pin")
    record_path = regular(candidate / "candidate.json")
    record = json_read(record_path)
    receipt_path = regular(host / "build-proof/NATIVE-CANDIDATE-IMPORT.json")
    receipt = json_read(receipt_path)
    require(receipt.get("schema") == "game.host-native-candidate-import/v1"
            and receipt.get("release_accepted") is False, "Unexpected native handoff receipt")
    require(record.get("schema") == "game.native-candidate/v1"
            and record.get("release_accepted") is False and record.get("status") == "candidate_available",
            "Unexpected original native candidate")
    require(receipt.get("source") == record.get("source")
            and receipt["source"]["commit"] == config["native_commit"]
            and receipt["source"]["tree"] == config["native_tree"], "Candidate source differs")
    require(receipt.get("native_candidate_sha256") == sha(record_path), "Candidate record changed after import")
    require(receipt.get("pck") == record.get("artifact")
            and receipt["pck"]["sha256"] == config["pck_sha256"]
            and receipt["pck"]["bytes"] == config["pck_bytes"], "Imported PCK identity differs")
    for field in ("source_manifest", "source_sidecar"):
        require(receipt.get(field) == record.get(field), "Imported descriptor differs: " + field)
        descriptor = record[field]
        file = regular(candidate / descriptor["path"])
        require(file.stat().st_size == descriptor["bytes"] and sha(file) == descriptor["sha256"],
                "Original descriptor bytes changed")
    require(receipt.get("boot_runtime_sha256") == record["minimum_runtime"]["boot_runtime_sha256"]
            and receipt.get("boot_probe_sha256") == record["minimum_runtime"]["boot_probe_sha256"],
            "Original runtime binding differs")
    pack = regular(candidate / "lumo3d.pck")
    embedded = regular(host / "android/app/src/main/assets/lumo_game.pck")
    require(pack.stat().st_dev == embedded.stat().st_dev and pack.stat().st_ino == embedded.stat().st_ino,
            "Expected the explicitly authorized regular PCK hardlink")
    require(pack.stat().st_size == config["pck_bytes"] and sha(pack) == config["pck_sha256"],
            "Actual shared PCK bytes changed")
    sidecar = regular(host / "android/app/src/main/assets/lumo_game_source.json")
    require(sha(sidecar) == record["source_sidecar"]["sha256"], "Imported sidecar changed")
    notice_result = validate_generated_notices(host, pin)
    log_binding = log_prefix_with_receipt(config["build_log"], receipt)
    return {
        "schema": "lumo.native-consumption-pause/v1",
        "status": "native_import_and_original_notices_completed_pub_get_exit_zero",
        "created_utc": datetime.now(timezone.utc).isoformat(),
        "nonce": config["nonce"],
        "host": host_state, "native": native_state,
        "native_checkout": str(native),
        "receipt": receipt, "receipt_sha256": sha(receipt_path),
        "source_manifest_sha256": record["source_manifest"]["sha256"],
        "generated_notices": notice_result,
        "pck_hardlink": {"device": pack.stat().st_dev, "inode": pack.stat().st_ino,
                         "bytes": pack.stat().st_size, "sha256": config["pck_sha256"]},
        "build_log_prefix": log_binding,
        "actual_pub_arguments": ["pub", "get", "--enforce-lockfile"],
        "actual_pub_return_code": 0,
        "gradle_not_started_by_this_builder": True,
        "release_accepted": False,
    }

def verify_resumed_bytes(config, phase):
    host = Path(config["host"]).resolve(strict=True)
    candidate = Path(config["candidate"]).resolve(strict=True)
    receipt_path = regular(host / "build-proof/NATIVE-CANDIDATE-IMPORT.json")
    require(sha(receipt_path) == phase["receipt_sha256"]
            and json_read(receipt_path) == phase["receipt"], "Import receipt changed during pause")
    receipt = phase["receipt"]
    require(sha(regular(candidate / "candidate.json")) == receipt["native_candidate_sha256"],
            "Native candidate record changed during pause")
    embedded = regular(host / "android/app/src/main/assets/lumo_game.pck")
    pack = regular(candidate / "lumo3d.pck")
    for file in (pack, embedded):
        require(file.stat().st_dev == phase["pck_hardlink"]["device"]
                and file.stat().st_ino == phase["pck_hardlink"]["inode"]
                and file.stat().st_size == phase["pck_hardlink"]["bytes"],
                "Shared PCK file identity changed during pause")
    require(sha(pack) == phase["pck_hardlink"]["sha256"], "Shared PCK bytes changed during pause")
    for field in ("source_sidecar", "source_manifest"):
        descriptor = receipt[field]
        file = regular(candidate / descriptor["path"])
        require(file.stat().st_size == descriptor["bytes"] and sha(file) == descriptor["sha256"],
                "Original candidate descriptor changed during pause")
    sidecar = regular(host / "android/app/src/main/assets/lumo_game_source.json")
    require(sha(sidecar) == receipt["source_sidecar"]["sha256"], "Host sidecar changed during pause")
    prefix = phase["build_log_prefix"]
    with regular(prefix["path"]).open("rb") as stream:
        data = stream.read(prefix["bytes"])
    require(len(data) == prefix["bytes"] and hashlib.sha256(data).hexdigest() == prefix["sha256"],
            "Original build log prefix changed during pause")
    pin = json_read(regular(host / "config/godot-source.json"))
    require(validate_generated_notices(host, pin) == phase["generated_notices"],
            "Original generated notices changed during pause")

def wait_for_resume(control, phase_path, phase_digest, nonce, timeout_seconds):
    deadline = time.monotonic() + timeout_seconds
    ack = control / "resume.json"
    while not ack.exists():
        require(time.monotonic() < deadline, "Explicit resource-recovery resume timed out; APK build stopped")
        time.sleep(0.25)
    data = json_read(regular(ack))
    require(data.get("resume") is True and data.get("phase_sha256") == phase_digest
            and data.get("nonce") == nonce, "Resume does not bind this exact observed phase")
    require(sha(regular(phase_path)) == phase_digest, "Phase evidence changed while paused")
    return data

def output_phase(config, phase, gradle_exit_observed=False):
    plan_path = regular(os.environ["LUMO_OUTPUT_BUDGET_PLAN"])
    plan_sha = os.environ["LUMO_OUTPUT_BUDGET_SHA256"]
    plan = budget.load_plan(plan_path, plan_sha)
    require(plan["host_commit"] == config["host_commit"], "Output budget source differs")
    result = budget.evaluate(plan, budget.observe(plan), phase,
                             gradle_exit_observed=gradle_exit_observed)
    control = Path(config["control"]).resolve(strict=True)
    budget.atomic_record(control / ("output-budget-" + phase + ".json"), result)
    require(result["allowed"], "Remaining output/process reserve unavailable: "
            + ", ".join(result["blockers"]))
    budget.atomic_record(control / "budget-phase.json", {
        "phase": phase, "plan_sha256": plan_sha, "host_commit": config["host_commit"],
        "nonce": config["nonce"], "gradle_exit_observed": gradle_exit_observed})
    return result


def original_apk_build(real, args, config):
    # The original Flutter invocation is unchanged. Admission includes its
    # assemble.doLast APK copy while the Gradle JVM is still alive.
    output_phase(config, "compile")
    completed = subprocess.run([str(real), *args])
    if completed.returncode:
        return completed.returncode
    # A configured daemon=false is not an observed process exit. Wait only for
    # the owned Gradle/Kotlin identities actually recorded by this monitor.
    deadline = time.monotonic() + 10
    exited = False
    while time.monotonic() < deadline:
        exited = budget.recorded_jvm_exit(config["control"],
                    os.environ["LUMO_OUTPUT_BUDGET_SHA256"], config["host_commit"], config["nonce"])
        if exited:
            break
        time.sleep(0.25)
    output_phase(config, "verify", gradle_exit_observed=exited)
    return 0


def main():
    args = sys.argv[1:]
    config_path = regular(os.environ["LUMO_PHASE_CONFIG"])
    config = json_read(config_path)
    real = regular(config["real_flutter"])
    require(sha(real) == config["real_flutter_sha256"], "Original Flutter entry point changed")
    if args[:2] == ["build", "apk"]:
        return original_apk_build(real, args, config)
    if args != ["pub", "get", "--enforce-lockfile"]:
        os.execv(str(real), [str(real), *args])
    completed = subprocess.run([str(real), *args])
    if completed.returncode:
        return completed.returncode
    # The original builder has now returned successfully from its exporter AND
    # its genuine pub-get command. No SDK lock is held while we wait.
    phase = validate_phase(config)
    control = Path(config["control"]).resolve(strict=True)
    require(control.is_dir() and not Path(config["control"]).is_symlink(), "Unsafe phase-control directory")
    phase_path = control / "native-consumed.json"
    with phase_path.open("x") as stream:
        json.dump(phase, stream, indent=2)
        stream.write("\n")
    phase_digest = sha(phase_path)
    print("[LUMO PHASE] Actual native import, original notices and pub get completed; waiting at "
          + str(phase_path) + " sha256=" + phase_digest, flush=True)
    ack = wait_for_resume(control, phase_path, phase_digest, config["nonce"], config.get("pause_timeout_seconds", 900))
    host = Path(config["host"])
    source_state(host, config["host_commit"], config["host_tree"])
    sdk = Path(os.environ["ANDROID_SDK_ROOT"]).resolve(strict=True)
    ndk = sdk / "ndk/28.2.13676358"
    require(ndk.is_dir() and not ndk.is_symlink(), "Restore the complete exact real NDK before resume")
    preflight = subprocess.run(["bash", "scripts/install_ndk_for_build.sh", str(control / "ndk-preflight")],
                               cwd=host)
    require(preflight.returncode == 0, "Original exact NDK preflight failed; do not begin Gradle")
    verify_resumed_bytes(config, phase)
    output_phase(config, "compile")
    with (control / "resumed.json").open("x") as stream:
        json.dump({"phase_sha256": phase_digest, "ack": ack, "original_ndk_preflight_return_code": 0,
                   "handoff_bytes_and_original_log_prefix_rechecked": True,
                   "resumed_utc": datetime.now(timezone.utc).isoformat(),
                   "release_accepted": False}, stream, indent=2)
        stream.write("\n")
    print("[LUMO PHASE] Explicit resource-recovery acknowledgment and original NDK preflight passed; continuing original builder.", flush=True)
    return 0

if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, KeyError, RuntimeError, subprocess.SubprocessError) as error:
        print("[LUMO PHASE] STOP: " + str(error), file=sys.stderr, flush=True)
        raise SystemExit(1)

