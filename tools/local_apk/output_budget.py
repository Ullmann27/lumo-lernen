#!/usr/bin/env python3
"""Account for retained APK copies and shared tmpfs RAM around the original builder.

This is an admission/observation guard, not a builder or a product acceptance gate.
Forecasts are explicit measured bounds; samples cannot prove or exclude an OOM.
"""
from pathlib import Path
import argparse
import hashlib
import json
import os
import re
import time

PHASES = ("prepare", "compile", "verify", "deliver")
MIN_RAM_RESERVE = 1_000_000_000


class BudgetError(RuntimeError):
    pass


def require(value, message):
    if not value:
        raise BudgetError(message)


def integer(value, name):
    require(type(value) is int and value >= 0, name + " must be a nonnegative integer")
    return value


def digest(path):
    with Path(path).open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def read_json(path):
    def pairs(items):
        result = {}
        for key, value in items:
            require(key not in result, "Duplicate JSON key: " + key)
            result[key] = value
        return result
    return json.loads(Path(path).read_text(), object_pairs_hook=pairs)


def load_plan(path, expected_sha256):
    path = Path(path)
    require(path.is_file() and not path.is_symlink(), "Budget plan must be a regular file")
    require(digest(path) == expected_sha256, "Budget plan changed")
    plan = read_json(path)
    validate(plan)
    for item in plan["bindings"]:
        require(digest(item["path"]) == item["sha256"], "Bound input changed: " + item["path"])
    return plan


def validate(plan):
    require(plan["schema"] == "lumo.local-output-budget/v1", "Unknown budget schema")
    require(plan["task_id"] == "LUMO-20261130-LOCAL-OUTPUT-BUDGET", "Wrong task scope")
    require(re.fullmatch(r"[a-f0-9]{40}", plan["host_commit"]), "Missing exact host commit")
    require(integer(plan["memory_reserve_bytes"], "memory reserve") >= MIN_RAM_RESERVE,
            "The one-billion-byte RAM reserve must remain intact")
    require(set(plan["process_peak_bytes"]) == set(PHASES), "Incomplete process phase budget")
    for phase in PHASES:
        integer(plan["process_peak_bytes"][phase], phase + " process peak")
    require(plan["process_peak_bytes"]["compile"] >=
            integer(plan["observed_compile_peak_bytes"], "observed compiler peak"),
            "Forecast is below the measured compiler peak")
    mounts = plan["filesystems"]
    require(mounts and all(type(v["ram_backed"]) is bool for v in mounts.values()),
            "Filesystem RAM classification is required")
    for name, fs in mounts.items():
        integer(fs["reserve_bytes"], name + " disk reserve")
        integer(fs["device"], name + " device")
    require(mounts["workspace"]["reserve_bytes"] >= 250_000_000,
            "The Workspace reserve must remain intact")
    require(mounts["production"]["reserve_bytes"] >= 100_000_000,
            "The production-volume reserve must remain intact")
    ids = set()
    copies = {}
    for row in plan["outputs"]:
        require(row["id"] not in ids, "Duplicate output identity")
        ids.add(row["id"])
        require(row["filesystem"] in mounts, "Unknown output filesystem")
        require(row["kind"] in ("directory", "file"), "Unsupported output kind")
        require(set(row["peak_bytes"]) == set(PHASES), "Incomplete output phase budget")
        values = [integer(row["peak_bytes"][p], row["id"] + " peak") for p in PHASES]
        require(values == sorted(values), "Retained outputs cannot disappear from later phases")
        if row["id"] in ("raw_apk", "flutter_apk", "dist_apk"):
            copies[row["id"]] = row
    require(set(copies) == {"raw_apk", "flutter_apk", "dist_apk"}, "All three real APK copies are required")
    minimum = integer(plan["observed_apk_bytes"], "observed APK size")
    require(minimum > 0, "Missing measured APK size")
    for name, row in copies.items():
        require(row["kind"] == "file", "APK copies must be individual files")
        first = "deliver" if name == "dist_apk" else "compile"
        require(row["peak_bytes"][first] >= minimum, "Missing full APK copy in " + first)
    require(copies["flutter_apk"]["peak_bytes"]["compile"] > 0,
            "Flutter's assemble.doLast copy overlaps the live Gradle process")


def mount_type(path):
    resolved = Path(path).resolve(strict=True)
    best = None
    for line in Path("/proc/self/mountinfo").read_text().splitlines():
        before, after = line.split(" - ", 1)
        mount = re.sub(r"\\([0-7]{3})", lambda m: chr(int(m.group(1), 8)), before.split()[4])
        root = Path(mount)
        if resolved == root or root in resolved.parents:
            if best is None or len(root.parts) > best[0]:
                best = (len(root.parts), after.split()[0])
    require(best is not None, "Cannot identify filesystem type")
    return best[1]


def allocated(path, exclude, seen, allowed_roots):
    """Count physical blocks once; never follow an unaccounted directory link."""
    if not path.exists():
        return 0
    if path in exclude:
        return 0
    stat = path.lstat()
    identity = (stat.st_dev, stat.st_ino)
    if identity in seen:
        return 0
    seen.add(identity)
    if path.is_symlink():
        target = path.resolve(strict=True)
        require(any(target == root or root in target.parents for root in allowed_roots),
                "Generated output link escapes budgeted roots: " + str(path))
        return stat.st_blocks * 512
    total = stat.st_blocks * 512
    if path.is_dir():
        total += sum(allocated(child, exclude, seen, allowed_roots) for child in path.iterdir())
    return total


def observe(plan):
    """Read only explicitly listed generated outputs; do not inspect other projects."""
    fs = {}
    for name, item in plan["filesystems"].items():
        anchor = Path(item["path"]).resolve(strict=True)
        require(anchor.stat().st_dev == item["device"], "Filesystem identity changed: " + name)
        actual_ram = mount_type(anchor) in ("tmpfs", "ramfs")
        require(actual_ram == item["ram_backed"], "Filesystem RAM classification changed: " + name)
        stat = os.statvfs(anchor)
        fs[name] = {"device": anchor.stat().st_dev, "free_bytes": stat.f_bavail * stat.f_frsize,
                    "ram_backed": actual_ram, "reserve_bytes": item["reserve_bytes"]}
    paths = {}
    for row in plan["outputs"]:
        path = Path(row["path"]).resolve(strict=False)
        require(str(path) == row["resolved_path"], "Generated output destination changed: " + row["id"])
        require(path not in paths.values(), "Two output slots alias the same destination")
        paths[row["id"]] = path
        parent = path
        while not parent.exists():
            parent = parent.parent
        require(parent.stat().st_dev == fs[row["filesystem"]]["device"], "Output moved to another filesystem")
    # Nested output roots must be explicit exclusions, otherwise the inventory
    # could hide a full later copy inside an unrelated aggregate.
    for row in plan["outputs"]:
        path = paths[row["id"]]
        exclusions = {Path(p) for p in row.get("exclude", [])}
        for other in paths.values():
            if path != other and path in other.parents:
                require(any(other == e or e in other.parents for e in exclusions),
                        "Nested output lacks an explicit inventory exclusion")
    seen = set()
    sizes = {}
    copy_inodes = set()
    for row in plan["outputs"]:
        path = paths[row["id"]]
        if path.exists():
            require(path.is_file() if row["kind"] == "file" else path.is_dir(), "Wrong generated output kind")
        if row["id"] in ("raw_apk", "flutter_apk", "dist_apk") and path.exists():
            s = path.stat()
            identity = (s.st_dev, s.st_ino)
            require(identity not in copy_inodes, "Original builder copies unexpectedly share an inode")
            copy_inodes.add(identity)
            require(s.st_size <= row["peak_bytes"]["deliver"], "Actual APK exceeds the bounded copy forecast")
        sizes[row["id"]] = allocated(path, {Path(p) for p in row.get("exclude", [])}, seen, tuple(paths.values()))
    memory = next(int(line.split()[1]) * 1024 for line in Path("/proc/meminfo").read_text().splitlines()
                  if line.startswith("MemAvailable:"))
    return {"at_monotonic": time.monotonic(), "mem_available_bytes": memory,
            "filesystems": fs, "allocated_bytes": sizes}


def evaluate(plan, observation, phase, own_rss_bytes=0, gradle_exit_observed=False,
             credited_process_bytes=0):
    """Reserve every remaining phase; keep Gradle alongside post-build work until observed exit."""
    validate(plan)
    require(phase in PHASES, "Unknown current build phase")
    integer(own_rss_bytes, "observed process RSS")
    integer(credited_process_bytes, "measured private process memory credit")
    require(credited_process_bytes <= own_rss_bytes,
            "Physical process memory credit cannot exceed observed RSS")
    require(type(gradle_exit_observed) is bool, "JVM termination evidence must be explicit")
    require(not gradle_exit_observed or phase in ("verify", "deliver"),
            "A future compiler exit cannot be asserted before Flutter returns")
    stages = ("prepare",) if phase == "prepare" else PHASES[PHASES.index(phase):]
    results = []
    errors = []
    for stage in stages:
        devices = {}
        for name, actual in observation["filesystems"].items():
            expected = plan["filesystems"][name]
            require(actual["device"] == expected["device"] and actual["ram_backed"] == expected["ram_backed"],
                    "Observation has the wrong filesystem identity")
            device = str(actual["device"])
            if device in devices:
                require(devices[device]["ram_backed"] == actual["ram_backed"], "Conflicting aliases")
                devices[device]["free_bytes"] = min(devices[device]["free_bytes"], actual["free_bytes"])
                devices[device]["reserve_bytes"] = max(devices[device]["reserve_bytes"], expected["reserve_bytes"])
            else:
                devices[device] = {"free_bytes": actual["free_bytes"], "reserve_bytes": expected["reserve_bytes"],
                                   "ram_backed": actual["ram_backed"], "remaining_growth_bytes": 0}
        remaining = {}
        for row in plan["outputs"]:
            present = integer(observation["allocated_bytes"][row["id"]], "allocated output")
            if present > row["peak_bytes"]["deliver"]:
                errors.append("observed_output_exceeds_forecast:" + row["id"])
            growth = max(0, row["peak_bytes"][stage] - present)
            remaining[row["id"]] = growth
            devices[str(plan["filesystems"][row["filesystem"]]["device"])]["remaining_growth_bytes"] += growth
        process_peak = plan["process_peak_bytes"][stage]
        if stage in ("verify", "deliver") and not gradle_exit_observed:
            process_peak += plan["process_peak_bytes"]["compile"]
        ram_growth = sum(v["remaining_growth_bytes"] for v in devices.values() if v["ram_backed"])
        # RSS includes shared pages once per process. Only independently
        # measured private (USS) bytes can reduce the remaining physical need.
        memory_required = ram_growth + max(0, process_peak - credited_process_bytes) + plan["memory_reserve_bytes"]
        if observation["mem_available_bytes"] < memory_required:
            errors.append("insufficient_shared_ram:" + stage)
        for device, item in devices.items():
            item["required_free_bytes"] = item["remaining_growth_bytes"] + item["reserve_bytes"]
            if item["free_bytes"] < item["required_free_bytes"]:
                errors.append("insufficient_filesystem_space:" + stage + ":" + device)
        results.append({"phase": stage, "remaining_outputs_bytes": remaining, "devices": devices,
                        "process_peak_bytes": process_peak, "required_mem_available_bytes": memory_required})
    if own_rss_bytes > results[0]["process_peak_bytes"]:
        errors.append("observed_process_rss_exceeds_forecast")
    return {"schema": "lumo.local-output-budget-observation/v1", "phase": phase,
            "host_commit": plan["host_commit"], "allowed": not errors,
            "blockers": sorted(set(errors)), "future_phases": results,
            "observed_mem_available_bytes": observation["mem_available_bytes"],
            "observed_own_rss_bytes": own_rss_bytes, "gradle_exit_observed": gradle_exit_observed,
            "credited_private_process_bytes": credited_process_bytes,
            "release_accepted": False, "oom_diagnosis": "not_established"}


def guard(plan, phase, own_rss_bytes=0, gradle_exit_observed=False):
    result = evaluate(plan, observe(plan), phase, own_rss_bytes, gradle_exit_observed)
    require(result["allowed"], "Output/RAM budget blocks next phase: " + ", ".join(result["blockers"]))
    return result


def atomic_record(path, value):
    path = Path(path)
    require(path.parent.is_dir() and not path.parent.is_symlink() and not path.is_symlink(),
            "Unsafe observation destination")
    temporary = path.with_name(path.name + ".tmp-" + str(os.getpid()))
    created = False
    try:
        with temporary.open("x") as stream:
            created = True
            json.dump(value, stream, indent=2)
            stream.write("\n")
        temporary.replace(path)
    finally:
        if created:
            temporary.unlink(missing_ok=True)


def recorded_jvm_exit(control, plan_sha256, host_commit, nonce):
    """Recheck only JVM identities previously observed by this owned build monitor."""
    path = Path(control) / "budget-jvm-state.json"
    if not path.is_file() or path.is_symlink():
        return False
    record = read_json(path)
    require(record.get("plan_sha256") == plan_sha256 and record.get("host_commit") == host_commit
            and record.get("nonce") == nonce, "JVM observation belongs to another build")
    age = time.monotonic() - record["at_monotonic"]
    require(0 <= age <= 10, "JVM observation is stale")
    identities = record["seen_gradle_identities"]
    if not identities:
        return False
    require(isinstance(identities, list), "Invalid observed JVM identities")
    for item in identities:
        require(isinstance(item, list) and len(item) == 2, "Invalid JVM identity")
        pid, start = item
        require(type(pid) is int and pid > 0 and type(start) is int and start >= 0,
                "Invalid JVM PID/start identity")
        try:
            text = Path("/proc", str(pid), "stat").read_text()
        except FileNotFoundError:
            continue
        fields = text[text.rfind(")") + 2:].split()
        if int(fields[19]) == start:
            return False
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--plan", required=True, type=Path)
    parser.add_argument("--sha256", required=True)
    parser.add_argument("--phase", choices=PHASES, required=True)
    args = parser.parse_args()
    plan = load_plan(args.plan, args.sha256)
    result = evaluate(plan, observe(plan), args.phase)
    print(json.dumps(result, indent=2))
    return 0 if result["allowed"] else 2


if __name__ == "__main__":
    raise SystemExit(main())
