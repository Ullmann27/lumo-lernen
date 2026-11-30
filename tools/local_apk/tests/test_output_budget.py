import copy
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile
import time
import unittest
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import output_budget as budget
import flutter_phase_adapter as adapter
import run_monitored_apk as monitor


def fixture():
    plan = {
        "schema": "lumo.local-output-budget/v1", "task_id": "LUMO-20261130-LOCAL-OUTPUT-BUDGET",
        "host_commit": "a" * 40, "memory_reserve_bytes": 1_000_000_000,
        "observed_compile_peak_bytes": 2_735_095_808, "observed_apk_bytes": 700_000_000,
        "process_peak_bytes": {"prepare": 200_000_000, "compile": 2_800_000_000,
                               "verify": 800_000_000, "deliver": 100_000_000},
        "bindings": [],
        "filesystems": {
            "workspace": {"path": "/own/disk", "device": 1, "ram_backed": False, "reserve_bytes": 250_000_000},
            "production": {"path": "/own/cache", "device": 4, "ram_backed": False, "reserve_bytes": 100_000_000},
            "ram": {"path": "/own/ram", "device": 2, "ram_backed": True, "reserve_bytes": 100_000_000}},
        "outputs": []}
    for name, fs, first in [("raw_apk", "workspace", "compile"),
                            ("flutter_apk", "ram", "compile"), ("dist_apk", "ram", "deliver")]:
        plan["outputs"].append({"id": name, "path": "/own/" + name, "resolved_path": "/own/" + name,
            "kind": "file", "filesystem": fs,
            "peak_bytes": {p: 700_000_000 if budget.PHASES.index(p) >= budget.PHASES.index(first) else 0
                           for p in budget.PHASES}})
    observation = {"mem_available_bytes": 100_000_000_000,
        "filesystems": {n: {**f, "free_bytes": 100_000_000_000} for n, f in plan["filesystems"].items()},
        "allocated_bytes": {r["id"]: 0 for r in plan["outputs"]}}
    return plan, observation


class OutputBudgetTests(unittest.TestCase):
    def test_complete_original_route_has_three_retained_copies(self):
        plan, observed = fixture()
        result = budget.evaluate(plan, observed, "compile")
        self.assertTrue(result["allowed"])
        stages = {r["phase"]: r for r in result["future_phases"]}
        self.assertEqual(stages["compile"]["remaining_outputs_bytes"]["flutter_apk"], 700_000_000)
        self.assertEqual(sum(stages["deliver"]["remaining_outputs_bytes"].values()), 2_100_000_000)

    def test_flutter_do_last_copy_cannot_be_moved_after_compilation_in_plan(self):
        plan, observed = fixture()
        plan["outputs"][1]["peak_bytes"]["compile"] = 0
        with self.assertRaises(budget.BudgetError):
            budget.evaluate(plan, observed, "compile")

    def test_complete_pipeline_can_block_even_when_compilation_alone_fits(self):
        plan, observed = fixture()
        observed["mem_available_bytes"] = 4_600_000_000
        result = budget.evaluate(plan, observed, "compile")
        self.assertNotIn("insufficient_shared_ram:compile", result["blockers"])
        self.assertIn("insufficient_shared_ram:verify", result["blockers"])
        self.assertIn("insufficient_shared_ram:deliver", result["blockers"])

    def test_incomplete_destination_still_reserves_every_missing_byte(self):
        plan, observed = fixture()
        observed["allocated_bytes"]["raw_apk"] = 700_000_000
        observed["allocated_bytes"]["flutter_apk"] = 499_965_952
        result = budget.evaluate(plan, observed, "compile", own_rss_bytes=2_700_000_000)
        self.assertEqual(result["future_phases"][0]["remaining_outputs_bytes"]["flutter_apk"], 200_034_048)
        self.assertEqual(result["future_phases"][-1]["remaining_outputs_bytes"]["dist_apk"], 700_000_000)

    def test_two_tmpfs_mounts_share_one_memory_reservation(self):
        plan, observed = fixture()
        plan["filesystems"]["ram2"] = {**plan["filesystems"]["ram"], "device": 3}
        observed["filesystems"]["ram2"] = {**plan["filesystems"]["ram2"], "free_bytes": 50_000_000_000}
        plan["outputs"][2]["filesystem"] = "ram2"
        observed["mem_available_bytes"] = 4_900_000_000
        result = budget.evaluate(plan, observed, "compile")
        self.assertIn("insufficient_shared_ram:deliver", result["blockers"])
        self.assertEqual(result["future_phases"][-1]["required_mem_available_bytes"], 5_300_000_000)

    def test_filesystem_aliases_do_not_duplicate_available_disk(self):
        plan, observed = fixture()
        plan["filesystems"]["disk_alias"] = {**plan["filesystems"]["workspace"]}
        observed["filesystems"]["disk_alias"] = {**plan["filesystems"]["disk_alias"], "free_bytes": 1_000_000_000}
        observed["filesystems"]["workspace"]["free_bytes"] = 1_000_000_000
        plan["outputs"][1]["filesystem"] = "disk_alias"
        result = budget.evaluate(plan, observed, "compile")
        self.assertIn("insufficient_filesystem_space:compile:1", result["blockers"])
        self.assertEqual(result["future_phases"][0]["devices"]["1"]["required_free_bytes"], 1_650_000_000)

    def test_jvm_is_retained_until_actual_observed_exit(self):
        plan, observed = fixture()
        for row in plan["outputs"]:
            observed["allocated_bytes"][row["id"]] = row["peak_bytes"]["compile"]
        before = budget.evaluate(plan, observed, "verify")
        after = budget.evaluate(plan, observed, "verify", gradle_exit_observed=True)
        self.assertEqual(before["future_phases"][0]["process_peak_bytes"] -
                         after["future_phases"][0]["process_peak_bytes"], 2_800_000_000)

    def test_future_jvm_exit_cannot_be_asserted_before_build(self):
        plan, observed = fixture()
        with self.assertRaises(budget.BudgetError):
            budget.evaluate(plan, observed, "compile", gradle_exit_observed=True)

    def test_observed_peak_cannot_be_lowered_and_reserves_cannot_be_removed(self):
        for key, value in [("observed_compile_peak_bytes", 3_000_000_000),
                           ("memory_reserve_bytes", 999_999_999)]:
            plan, observed = fixture()
            plan[key] = value
            with self.subTest(key=key), self.assertRaises(budget.BudgetError):
                budget.evaluate(plan, observed, "compile")

    def test_live_process_or_output_growth_over_forecast_blocks(self):
        plan, observed = fixture()
        self.assertIn("observed_process_rss_exceeds_forecast",
            budget.evaluate(plan, observed, "compile", own_rss_bytes=2_900_000_000)["blockers"])
        observed["allocated_bytes"]["raw_apk"] = 800_000_000
        self.assertIn("observed_output_exceeds_forecast:raw_apk",
            budget.evaluate(plan, observed, "compile")["blockers"])

    def test_original_builder_is_not_started_when_initial_admission_fails(self):
        plan, observed = fixture()
        observed["mem_available_bytes"] = 1
        with mock.patch.object(budget, "observe", return_value=observed), \
             mock.patch.object(monitor.subprocess, "Popen") as start:
            with self.assertRaises(budget.BudgetError):
                monitor.start_original_builder(plan, ["original-builder"], Path("."), {}, None)
            start.assert_not_called()

    def test_original_flutter_build_is_not_started_when_copy_forecast_fails(self):
        with mock.patch.object(adapter, "output_phase", side_effect=budget.BudgetError("no copy space")), \
             mock.patch.object(adapter.subprocess, "run") as start:
            with self.assertRaises(budget.BudgetError):
                adapter.original_apk_build(Path("real-flutter"), ["build", "apk"], {})
            start.assert_not_called()

    def test_original_flutter_arguments_and_failed_exit_are_preserved(self):
        arguments = ["build", "apk", "--target-platform", "android-arm64", "--build-number", "2110"]
        with mock.patch.object(adapter, "output_phase") as gate, \
             mock.patch.object(adapter.subprocess, "run", return_value=mock.Mock(returncode=17)) as run:
            self.assertEqual(adapter.original_apk_build(Path("real flutter"), arguments, {}), 17)
            run.assert_called_once_with(["real flutter", *arguments])
            gate.assert_called_once_with({}, "compile")

    def test_post_flutter_gate_waits_for_real_recorded_jvm_exit(self):
        config = {"control": "control", "host_commit": "a" * 40, "nonce": "n"}
        with mock.patch.dict(os.environ, {"LUMO_OUTPUT_BUDGET_SHA256": "b" * 64}), \
             mock.patch.object(adapter, "output_phase") as gate, \
             mock.patch.object(adapter.subprocess, "run", return_value=mock.Mock(returncode=0)), \
             mock.patch.object(budget, "recorded_jvm_exit", return_value=True):
            self.assertEqual(adapter.original_apk_build(Path("real"), ["build", "apk"], config), 0)
            self.assertEqual(gate.call_args_list[-1], mock.call(config, "verify", gradle_exit_observed=True))

    def test_changed_bound_input_and_changed_plan_hash_are_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory); original = root / "original-builder"; original.write_text("untouched")
            plan, _ = fixture(); plan["bindings"] = [{"path": str(original), "sha256": budget.digest(original)}]
            path = root / "plan.json"; path.write_text(json.dumps(plan)); expected = budget.digest(path)
            budget.load_plan(path, expected)
            original.write_text("changed")
            with self.assertRaises(budget.BudgetError):budget.load_plan(path, expected)
            with self.assertRaises(budget.BudgetError):budget.load_plan(path, "0" * 64)

    def test_empty_stale_or_other_build_jvm_observations_do_not_free_memory(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory); path = root / "budget-jvm-state.json"
            value = {"plan_sha256": "b" * 64, "host_commit": "a" * 40, "nonce": "n",
                     "at_monotonic": time.monotonic(), "seen_gradle_identities": []}
            path.write_text(json.dumps(value))
            self.assertFalse(budget.recorded_jvm_exit(root, "b" * 64, "a" * 40, "n"))
            value["at_monotonic"] -= 20; path.write_text(json.dumps(value))
            with self.assertRaises(budget.BudgetError):budget.recorded_jvm_exit(root, "b" * 64, "a" * 40, "n")
            with self.assertRaises(budget.BudgetError):budget.recorded_jvm_exit(root, "c" * 64, "a" * 40, "n")

    def test_a_still_existing_owned_pid_prevents_jvm_release(self):
        with tempfile.TemporaryDirectory() as directory:
            text = Path("/proc/self/stat").read_text(); start = int(text[text.rfind(")") + 2:].split()[19])
            record = {"plan_sha256": "b" * 64, "host_commit": "a" * 40, "nonce": "n",
                      "at_monotonic": time.monotonic(), "seen_gradle_identities": [[os.getpid(), start]]}
            path = Path(directory) / "budget-jvm-state.json"; path.write_text(json.dumps(record))
            self.assertFalse(budget.recorded_jvm_exit(directory, "b" * 64, "a" * 40, "n"))
            record["seen_gradle_identities"][0][1] += 1; path.write_text(json.dumps(record))
            self.assertTrue(budget.recorded_jvm_exit(directory, "b" * 64, "a" * 40, "n"))

    def test_duplicate_json_keys_and_preexisting_temporary_files_are_preserved(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory); source = root / "plan.json"; source.write_text('{"x":1,"x":2}')
            with self.assertRaises(budget.BudgetError):budget.read_json(source)
            temp = root / ("state.json.tmp-" + str(os.getpid())); temp.write_text("preexisting")
            with self.assertRaises(FileExistsError):budget.atomic_record(root / "state.json", {})
            self.assertEqual(temp.read_text(), "preexisting")

    def observed_fixture(self, root):
        plan, _ = fixture()
        for item in plan["filesystems"].values():
            item.update(path=str(root), device=root.stat().st_dev, ram_backed=False)
        for row in plan["outputs"]:
            row.update(path=str(root / row["id"]), resolved_path=str(root / row["id"]))
        return plan

    def test_actual_copy_hardlink_alias_is_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory); plan = self.observed_fixture(root)
            (root / "raw_apk").write_bytes(b"real-file")
            os.link(root / "raw_apk", root / "flutter_apk")
            with mock.patch.object(budget, "mount_type", return_value="ext4"):
                with self.assertRaisesRegex(budget.BudgetError, "share an inode"):
                    budget.observe(plan)

    def test_output_redirection_and_ram_misclassification_fail_before_inventory(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory); plan = self.observed_fixture(root)
            with mock.patch.object(budget, "mount_type", return_value="tmpfs"):
                with self.assertRaisesRegex(budget.BudgetError, "RAM classification"):
                    budget.observe(plan)
            (root / "different").write_bytes(b"existing")
            (root / "raw_apk").symlink_to(root / "different")
            with mock.patch.object(budget, "mount_type", return_value="ext4"):
                with self.assertRaisesRegex(budget.BudgetError, "destination changed"):
                    budget.observe(plan)

    def test_generated_directory_does_not_follow_unbudgeted_external_links(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory); output = root / "generated"; output.mkdir()
            external = root / "unbudgeted"; external.mkdir()
            (output / "escape").symlink_to(external, target_is_directory=True)
            with self.assertRaisesRegex(budget.BudgetError, "escapes budgeted roots"):
                budget.allocated(output, set(), set(), (output,))

    def test_nested_output_roots_require_explicit_exclusion(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory); plan = self.observed_fixture(root)
            plan["outputs"].append({"id": "all_outputs", "path": str(root),
                "resolved_path": str(root), "kind": "directory", "filesystem": "workspace",
                "peak_bytes": {p: 3_000_000_000 for p in budget.PHASES}})
            with mock.patch.object(budget, "mount_type", return_value="ext4"):
                with self.assertRaisesRegex(budget.BudgetError, "explicit inventory exclusion"):
                    budget.observe(plan)

    def test_reused_root_pid_and_session_never_gain_ownership(self):
        observed = {42: 100, 43: 101}
        rows = {42: {"start": 999, "session": 42, "ppid": 1},
                44: {"start": 1000, "session": 42, "ppid": 42}}
        self.assertEqual(monitor.owned(rows, 42, observed), set())
        self.assertEqual(observed, {42: 100, 43: 101})

    def test_reused_child_pid_does_not_overwrite_its_original_start_time(self):
        observed = {42: 100, 43: 101}
        rows = {42: {"start": 100, "session": 42, "ppid": 1},
                43: {"start": 999, "session": 42, "ppid": 42},
                44: {"start": 102, "session": 42, "ppid": 42}}
        self.assertEqual(monitor.owned(rows, 42, observed), {42, 44})
        self.assertEqual(observed[43], 101)
        self.assertEqual(observed[44], 102)

    def test_previously_owned_children_remain_known_after_root_exit(self):
        observed = {42: 100, 43: 101}
        rows = {43: {"start": 101, "session": 42, "ppid": 1},
                44: {"start": 102, "session": 42, "ppid": 43}}
        self.assertEqual(monitor.owned(rows, 42, observed), {43, 44})

    def test_successful_child_cannot_hide_final_observed_budget_violation(self):
        self.assertEqual(monitor.monitored_exit_code(0, "remaining_output_or_process_budget_unavailable"), 2)
        self.assertEqual(monitor.monitored_exit_code(0, None), 0)
        self.assertEqual(monitor.monitored_exit_code(17, "resource_floor_reached"), 17)

    def test_stop_never_signals_a_recycled_root_process(self):
        observed = {42: 100}
        rows = {42: {"start": 999, "session": 42, "ppid": 1}}
        with mock.patch.object(monitor, "processes", return_value=rows), \
             mock.patch.object(monitor.os, "kill") as kill:
            monitor.stop_owned(observed, 42, 15)
            kill.assert_not_called()

    def test_rss_without_private_memory_measurement_never_reduces_reserve(self):
        plan, observed = fixture()
        zero = budget.evaluate(plan, observed, "compile")
        rss = budget.evaluate(plan, observed, "compile", own_rss_bytes=2_000_000_000)
        self.assertEqual(zero["future_phases"][0]["required_mem_available_bytes"],
                         rss["future_phases"][0]["required_mem_available_bytes"])
        self.assertEqual(rss["credited_private_process_bytes"], 0)

    def test_two_processes_cannot_credit_shared_pages_twice(self):
        rows = {10: {"start": 1, "rss": 1024 * 1024}, 11: {"start": 1, "rss": 1024 * 1024}}
        text = "Pss: 768 kB\nPrivate_Clean: 256 kB\nPrivate_Dirty: 256 kB\n"
        with mock.patch.object(monitor, "process_start", return_value=1), \
             mock.patch.object(monitor.Path, "read_text", return_value=text):
            credit = monitor.owned_memory_credit(rows, {10, 11})
        self.assertEqual(credit["pss_bytes"], 1536 * 1024)
        self.assertEqual(credit["credited_bytes"], 1024 * 1024)
        plan, observed = fixture()
        baseline = budget.evaluate(plan, observed, "compile")
        actual = budget.evaluate(plan, observed, "compile", own_rss_bytes=2 * 1024 * 1024,
                                 credited_process_bytes=credit["credited_bytes"])
        self.assertEqual(baseline["future_phases"][0]["required_mem_available_bytes"] -
                         actual["future_phases"][0]["required_mem_available_bytes"], 1024 * 1024)

    def test_inaccessible_smaps_gives_zero_credit(self):
        with mock.patch.object(monitor, "process_start", return_value=1), \
             mock.patch.object(monitor.Path, "read_text", side_effect=PermissionError):
            credit = monitor.owned_memory_credit({10: {"start": 1, "rss": 1024}}, {10})
        self.assertEqual(credit["credited_bytes"], 0)
        self.assertEqual(credit["missing_pid_observations"], [10])

    def test_process_identity_changed_during_smaps_gives_zero_credit(self):
        text = "Pss: 1 kB\nPrivate_Clean: 1 kB\nPrivate_Dirty: 0 kB\n"
        with mock.patch.object(monitor, "process_start", side_effect=[1, 2]), \
             mock.patch.object(monitor.Path, "read_text", return_value=text):
            credit = monitor.owned_memory_credit({10: {"start": 1, "rss": 1024}}, {10})
        self.assertEqual(credit["credited_bytes"], 0)

    def test_memory_credit_cannot_exceed_same_sample_rss(self):
        plan, observed = fixture()
        with self.assertRaises(budget.BudgetError):
            budget.evaluate(plan, observed, "compile", own_rss_bytes=100,
                            credited_process_bytes=101)

    def test_unreadable_proc_cleanup_still_terminates_the_actual_popen_child(self):
        child = mock.Mock(pid=42); child.poll.return_value = None
        with mock.patch.object(monitor, "stop_owned", side_effect=PermissionError):
            with self.assertRaises(PermissionError):
                monitor.stop_original_child(child, {}, 15)
        child.send_signal.assert_called_once_with(15)


if __name__ == "__main__":
    unittest.main()
