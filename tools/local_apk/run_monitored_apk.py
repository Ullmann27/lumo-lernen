#!/usr/bin/env python3
"""Observe the existing LUMO builder and stop only owned processes on resource exhaustion."""
from pathlib import Path
import os, sys, json, time, signal, subprocess, hashlib, argparse, shlex
import output_budget as budget
from datetime import datetime, timezone

CONTROL = HOST = PRODUCTION = CONFIG = None
PAGE = os.sysconf("SC_PAGE_SIZE")

def now():
    return datetime.now(timezone.utc).isoformat()

def processes():
    rows = {}
    for path in Path("/proc").iterdir():
        if not path.name.isdigit():
            continue
        try:
            text = (path / "stat").read_text()
            fields = text[text.rfind(")") + 2:].split()
            rows[int(path.name)] = {
                "ppid": int(fields[1]), "group": int(fields[2]),
                "session": int(fields[3]), "start": int(fields[19]),
                "rss": max(0, int(fields[21])) * PAGE,
            }
        except (FileNotFoundError, ProcessLookupError, PermissionError, ValueError, IndexError):
            continue
    return rows

def private_memory_from_rollup(text, observed_rss):
    values = {}
    for line in text.splitlines():
        fields = line.split()
        if fields and fields[0] in ("Pss:", "Private_Clean:", "Private_Dirty:"):
            budget.require(len(fields) == 3 and fields[2] == "kB", "Invalid smaps memory unit")
            budget.require(fields[0] not in values, "Duplicate smaps memory field")
            values[fields[0]] = int(fields[1]) * 1024
    budget.require(set(values) == {"Pss:", "Private_Clean:", "Private_Dirty:"},
                   "Missing smaps PSS/private-memory observation")
    budget.require(all(v >= 0 for v in values.values()), "Negative smaps memory observation")
    pss = values["Pss:"]
    uss = values["Private_Clean:"] + values["Private_Dirty:"]
    # USS excludes shared pages entirely. Cap at PSS and the same PID's sampled
    # RSS as additional protection against non-atomic cross-process samples.
    return {"pss_bytes": pss, "uss_bytes": uss,
            "credited_bytes": min(uss, pss, observed_rss)}


def process_start(pid):
    text = Path("/proc", str(pid), "stat").read_text()
    return int(text[text.rfind(")") + 2:].split()[19])


def owned_memory_credit(rows, pids):
    result = {"pss_bytes": 0, "uss_bytes": 0, "credited_bytes": 0,
              "missing_pid_observations": []}
    for pid in pids:
        try:
            expected = rows[pid]["start"]
            budget.require(process_start(pid) == expected, "Process identity changed before smaps")
            text = Path("/proc", str(pid), "smaps_rollup").read_text()
            value = private_memory_from_rollup(text, rows[pid]["rss"])
            budget.require(process_start(pid) == expected, "Process identity changed after smaps")
            for key in ("pss_bytes", "uss_bytes", "credited_bytes"):
                result[key] += value[key]
        except (OSError, ValueError, KeyError, budget.BudgetError):
            # Missing/inaccessible/recycled identities receive zero credit.
            result["missing_pid_observations"].append(pid)
    return result


def resource_snapshot():
    memory = {}
    for line in Path("/proc/meminfo").read_text().splitlines():
        key, value = line.split(":", 1)
        memory[key] = int(value.split()[0]) * 1024
    disks = {}
    for path in [Path("/workspace"), Path("/run"), Path("/tmp"), PRODUCTION]:
        stat = os.statvfs(path)
        disks[str(path)] = stat.f_bavail * stat.f_frsize
    return {"mem_available_bytes": memory["MemAvailable"], "free_bytes": disks}

def owned(rows, child_pid, observed):
    # The root and every previously seen PID retain their original start time.
    # A recycled PID/session number must never acquire new ownership here.
    root = rows.get(child_pid)
    root_live = root is not None and observed.get(child_pid) == root["start"]
    selected = {pid for pid, row in rows.items() if observed.get(pid) == row["start"]}
    if root_live:
        selected |= {pid for pid, row in rows.items()
                     if row["session"] == child_pid and pid not in observed}
    while True:
        more = {pid for pid, row in rows.items() if row["ppid"] in selected
                and (pid not in observed or observed[pid] == row["start"])}
        if more <= selected:
            break
        selected |= more
    for pid in selected:
        observed.setdefault(pid, rows[pid]["start"])
    return selected


def monitored_exit_code(child_returncode, blocked):
    if blocked is not None and child_returncode == 0:
        return 2
    return child_returncode if child_returncode >= 0 else 128 - child_returncode


def stop_owned(observed, child_pid, sig):
    rows = processes()
    for pid in owned(rows, child_pid, observed):
        if pid == os.getpid():
            continue
        try:
            # A reused PID is never considered an owned child.
            if processes().get(pid, {}).get("start") == observed[pid]:
                os.kill(pid, sig)
        except ProcessLookupError:
            pass

def stop_original_child(child, observed, sig):
    try:
        stop_owned(observed, child.pid, sig)
    finally:
        # The actual Popen child remains our responsibility even if /proc was
        # unavailable immediately after launch. Popen checks its own wait status;
        # it must not be replaced with an unbound numeric-PID kill.
        if child.poll() is None:
            child.send_signal(sig)


def start_original_builder(plan, command, cwd, env, log):
    # This admission check precedes the only Popen that starts the original builder.
    assessment = budget.guard(plan, "prepare")
    budget.atomic_record(CONTROL / "initial-output-budget.json", assessment)
    return subprocess.Popen(command, cwd=cwd, env=env, stdout=log,
                            stderr=subprocess.STDOUT, start_new_session=True)


def main():
    global CONTROL, HOST, PRODUCTION, CONFIG
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--phase-config", required=True, type=Path)
    parser.add_argument("--environment", required=True, type=Path)
    parser.add_argument("--budget-plan", required=True, type=Path)
    parser.add_argument("--budget-plan-sha256", required=True)
    args = parser.parse_args()
    CONFIG = budget.read_json(args.phase_config)
    CONTROL = Path(CONFIG["control"]).resolve(strict=True)
    HOST = Path(CONFIG["host"]).resolve(strict=True)
    PRODUCTION = Path(CONFIG["production"]).resolve(strict=True)
    plan = budget.load_plan(args.budget_plan, args.budget_plan_sha256)
    budget.require(plan["host_commit"] == CONFIG["host_commit"], "Budget belongs to another host")
    budget.require(not (CONTROL / "budget-phase.json").exists(), "A fresh control directory is required")
    if Path.cwd().resolve() != HOST or CONFIG["host"] != str(HOST):
        raise RuntimeError("Unexpected builder working directory")
    if subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip() != CONFIG["host_commit"]:
        raise RuntimeError("Host source differs from configured candidate")
    if subprocess.run(["git", "diff", "--quiet", "HEAD", "--"]).returncode:
        raise RuntimeError("Tracked source is dirty")
    source_gate = subprocess.run(
        [sys.executable, "scripts/verify_test_apk_candidate.py", "source",
         "--root", str(HOST), "--expected-commit", CONFIG["host_commit"]],
        capture_output=True, text=True,
    )
    (CONTROL / "original-source-gate.stdout.log").write_text(source_gate.stdout)
    (CONTROL / "original-source-gate.stderr.log").write_text(source_gate.stderr)
    if source_gate.returncode:
        raise RuntimeError("Original source request gate rejected this candidate before preparation")
    env = dict(os.environ)
    env.update(budget.read_json(args.environment))
    env["LUMO_PHASE_CONFIG"] = str(args.phase_config.resolve(strict=True))
    env["LUMO_OUTPUT_BUDGET_PLAN"] = str(args.budget_plan.resolve(strict=True))
    env["LUMO_OUTPUT_BUDGET_SHA256"] = args.budget_plan_sha256
    adapter = Path(__file__).with_name("flutter_phase_adapter.py").resolve(strict=True)
    adapter_bin = CONTROL / "budget-bin"
    adapter_bin.mkdir()
    launcher = adapter_bin / "flutter"
    launcher.write_text("#!/bin/sh\nexec " + shlex.quote(sys.executable) + " "
                        + shlex.quote(str(adapter)) + " \"$@\"\n")
    launcher.chmod(0o755)
    env["PATH"] = str(adapter_bin) + os.pathsep + env["PATH"]
    budget.atomic_record(CONTROL / "budget-phase.json", {
        "phase": "prepare", "plan_sha256": args.budget_plan_sha256,
        "host_commit": CONFIG["host_commit"], "nonce": CONFIG["nonce"],
        "gradle_exit_observed": False})
    command = [sys.executable, str(PRODUCTION / "toolchain/run_with_current_java_network.py"),
               "bash", "scripts/build_unified_apk.sh", "--repo", CONFIG["native"],
               "--native-candidate", CONFIG["candidate"]]
    initial = resource_snapshot()
    if initial["mem_available_bytes"] < 2 * 1024**3:
        raise RuntimeError("Insufficient memory for the original preparation stage")
    started = now()
    peak = 0
    minimum = initial["mem_available_bytes"]
    observed = {}
    blocked = None
    stopping_at = None
    last_heartbeat = 0.0
    phase_reported = False
    seen_gradle = set()
    child = None
    with (CONTROL / "build.log").open("xb", buffering=0) as log, \
         (CONTROL / "resources.jsonl").open("x") as resources:
        child = start_original_builder(plan, command, HOST, env, log)
        try:
            root_identity = processes().get(child.pid)
            budget.require(root_identity is not None and root_identity["ppid"] == os.getpid(),
                           "Cannot bind the original child PID/start identity")
            observed[child.pid] = root_identity["start"]
            print(json.dumps({"status": "original_builder_started", "pid": child.pid,
                              "host_commit": CONFIG["host_commit"], "native_commit": CONFIG["native_commit"]}), flush=True)
            while True:
                rows = processes()
                pids = owned(rows, child.pid, observed)
                sample = resource_snapshot()
                for pid in pids:
                    try:
                        command_line = Path("/proc", str(pid), "cmdline").read_bytes()
                    except (FileNotFoundError, PermissionError, ProcessLookupError):
                        continue
                    if (b"org.gradle.launcher.daemon" in command_line
                            or b"org.jetbrains.kotlin.daemon" in command_line):
                        seen_gradle.add((pid, rows[pid]["start"]))
                budget.atomic_record(CONTROL / "budget-jvm-state.json", {
                    "at_monotonic": time.monotonic(), "plan_sha256": args.budget_plan_sha256,
                    "host_commit": CONFIG["host_commit"], "nonce": CONFIG["nonce"],
                    "seen_gradle_identities": sorted(seen_gradle)})
                rss = sum(rows[pid]["rss"] for pid in pids)
                memory_credit = owned_memory_credit(rows, pids)
                peak = max(peak, rss)
                minimum = min(minimum, sample["mem_available_bytes"])
                try:
                    phase = budget.read_json(CONTROL / "budget-phase.json")
                    budget.require(phase["plan_sha256"] == args.budget_plan_sha256
                                   and phase["host_commit"] == CONFIG["host_commit"]
                                   and phase["nonce"] == CONFIG["nonce"], "Phase binding changed")
                    # Recheck the plan and original-source bindings, then account for
                    # remaining complete copies even while a destination is partial.
                    plan = budget.load_plan(args.budget_plan, args.budget_plan_sha256)
                    assessment = budget.evaluate(plan, budget.observe(plan), phase["phase"], rss,
                                                 phase["gradle_exit_observed"],
                                                 credited_process_bytes=memory_credit["credited_bytes"])
                except (budget.BudgetError, OSError, ValueError, KeyError, TypeError) as error:
                    assessment = {"allowed": False, "blockers": ["budget_observation_invalid"],
                                  "error": str(error), "release_accepted": False}
                sample.update({"at": now(), "own_observed_rss_bytes": rss,
                               "own_observed_pids": sorted(pids), "process_memory_credit": memory_credit,
                               "output_budget": assessment})
                resources.write(json.dumps(sample) + "\n")
                resources.flush()
                if not phase_reported and (CONTROL / "native-consumed.json").is_file():
                    phase_reported = True
                    print(json.dumps({"status": "paused_before_gradle",
                                      "phase": str(CONTROL / "native-consumed.json")}), flush=True)
                ended = child.poll() is not None
                limits = {"/workspace": 96 * 1024**2, "/run": 128 * 1024**2,
                          "/tmp": 128 * 1024**2, str(PRODUCTION): 64 * 1024**2}
                low = not assessment["allowed"] or sample["mem_available_bytes"] < 768 * 1024**2 or any(
                    sample["free_bytes"][path] < floor for path, floor in limits.items())
                if low and blocked is None:
                    blocked = "remaining_output_or_process_budget_unavailable" if not assessment["allowed"] else "resource_floor_reached"
                    stopping_at = time.monotonic()
                    if not ended:
                        stop_original_child(child, observed, signal.SIGTERM)
                    print(json.dumps({"status": "observed_budget_block", "reason": blocked,
                                      "builder_already_ended": ended, "resources": sample}), flush=True)
                if ended:
                    break
                if stopping_at is not None and time.monotonic() - stopping_at > 8:
                    stop_original_child(child, observed, signal.SIGKILL)
                if time.monotonic() - last_heartbeat >= 30:
                    last_heartbeat = time.monotonic()
                    print(json.dumps({"status": "observing", "own_rss_bytes": rss,
                                      "mem_available_bytes": sample["mem_available_bytes"],
                                      "workspace_free_bytes": sample["free_bytes"]["/workspace"]}), flush=True)
                time.sleep(2)
        except BaseException:
            stop_original_child(child, observed, signal.SIGTERM)
            raise
        finally:
            if child.poll() is None:
                try:
                    child.wait(timeout=8)
                except subprocess.TimeoutExpired:
                    stop_original_child(child, observed, signal.SIGKILL)
                    child.wait(timeout=8)
            # Normal tool exit may leave an owned idle Kotlin/Gradle child.
            stop_original_child(child, observed, signal.SIGTERM)
    result = {"schema": "lumo.observed-original-apk-build/v1", "started_at": started,
              "finished_at": now(), "exit_code": child.returncode, "infrastructure_block": blocked,
              "observer_exit_code": monitored_exit_code(child.returncode, blocked),
              "host_commit": CONFIG["host_commit"], "native_commit": CONFIG["native_commit"],
              "peak_observed_own_rss_bytes": peak, "minimum_mem_available_bytes": minimum,
              "phase_pause_observed": phase_reported, "release_accepted": False}
    for name in ["build.log", "resources.jsonl"]:
        with (CONTROL / name).open("rb") as file:
            result[name.replace(".", "_") + "_sha256"] = hashlib.file_digest(file, "sha256").hexdigest()
    (CONTROL / "build-result.json").write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result), flush=True)
    return monitored_exit_code(child.returncode, blocked)

if __name__ == "__main__":
    raise SystemExit(main())
