"""Prüft Arme, Flanke und das Mischen zweier Haltungen von Baby-Lumo.

  python -m unittest tools/baby_tutor/test_arm_rig.py

Das Mischen wird in Python nachgerechnet (joint_pivots.py); der Dart-Code
selbst wird von test/learning/baby_tutor_stage_test.dart geprüft.
"""

import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from free_arms import free_arms  # noqa: E402
from joint_pivots import HANDOVERS, Motion, blend_pose, joint_gap, joint_pivots, place  # noqa: E402
from steady_face import ASSETS, rig_names, steady_face  # noqa: E402
from test_steady_face import face_change  # noqa: E402


class ArmRigTest(unittest.TestCase):
    def test_trunk_and_sleeves_are_separated(self):
        names = ["Hips", "Spine02"] + [
            s + p for s in ("Left", "Right") for p in ("Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase")
        ]
        arm, forearm, hand, leg = (names.index("Left" + p) for p in ("Arm", "ForeArm", "Hand", "UpLeg"))
        mesh = dict(
            positions=[[0.3, 0.7, 0.2], [0.3, 0.7, 0.2], [0.3, 1.0, 0.2], [0.3, 0.7, 0.2], [0.3, 0.6, 0.2]],
            groups=["body", "body", "body", "armL", "head"],
        )
        joints = [0, forearm, hand, 0, arm, forearm, 0, 0, arm, 1, 0, 0, forearm, leg, 0, 0, forearm, 0, 0, 0]
        weights = [100, 100, 55, 0, 155, 100, 0, 0, 155, 100, 0, 0, 200, 55, 0, 0, 255, 0, 0, 0]
        table = bytearray(joints + weights)
        before = bytes(table)
        self.assertEqual(free_arms(table, mesh, names), (2, 1))
        self.assertEqual((table[0], list(table[20:24])), (0, [255, 0, 0, 0]), "Flanke hängt nur an der Hüfte")
        self.assertEqual((table[4], list(table[24:28])), (1, [255, 0, 0, 0]), "ohne Rumpfknochen: Wirbelsäule")
        self.assertEqual(table[8:12] + table[28:32], before[8:12] + before[28:32], "Achsel bleibt")
        self.assertEqual((table[12], list(table[32:36])), (forearm, [255, 0, 0, 0]), "Ärmel hängt nur am Arm")
        self.assertEqual(table[16:20] + table[36:40], before[16:20] + before[36:40], "Kopf bleibt")
        self.assertEqual(free_arms(table, mesh, names), (0, 0), "zweiter Lauf ändert nichts")

    def test_shipped_skin_is_separated_and_the_face_is_kept(self):
        data = bytearray((ASSETS / "meshy_motion.bin").read_bytes())
        mesh = json.loads((ASSETS / "mesh.json").read_text())
        self.assertEqual(free_arms(bytearray(data), mesh, rig_names()), (0, 0))
        self.assertEqual(steady_face(bytearray(data), mesh, rig_names()), 0)
        for clip, (eyes, cheeks) in face_change(data).items():
            self.assertLess(eyes, 0.005, f"{clip}: Augenabstand")
            self.assertLess(cheeks, 0.005, f"{clip}: Wangenbreite")

    def test_raised_arms_leave_the_flank_at_the_hips(self):
        data = (ASSETS / "meshy_motion.bin").read_bytes()
        mesh = json.loads((ASSETS / "mesh.json").read_text())
        points, count = mesh["positions"], len(mesh["positions"])
        flank = [i for i, g in enumerate(mesh["groups"]) if g == "body" and 0.55 < points[i][1] < 0.8]
        motion = Motion()
        for clip in ("tafel_hop", "tafel_wave", "tafel_think"):
            worst = 0.0
            for index in range(0, motion.info["clips"][clip]["frames"], 2):
                pose = motion.frame(clip, index)
                for i in flank:
                    y = sum(
                        data[4 * count + k] / 255 * place(pose, data[k], points[i])[1]
                        for k in range(4 * i, 4 * i + 4)
                    )
                    worst = max(worst, y - place(pose, 0, points[i])[1])
            self.assertLess(worst, 0.15, f"{clip}: Flanke steigt über die Hüfte")  # vorher 0,48 bis 0,56

    def test_joints_stay_on_their_parents_while_mixing(self):
        info = json.loads((ASSETS / "meshy_motion.json").read_text())
        rig = joint_pivots()
        self.assertEqual((info["pivots"], info["parents"]), (rig["pivots"], rig["parents"]))
        pivots, parents = rig["pivots"], rig["parents"]
        motion = Motion()
        cases = [(motion.frame("tafel_wave", f), motion.frame("tafel_wave", f + 1), 0.5) for f in range(33)]
        cases += [(motion.frame(b, 0), motion.middle(a), t) for a, b in HANDOVERS for t in (0.25, 0.5, 0.75)]
        loose = 0.0
        for a, b, t in cases:
            loose = max(loose, joint_gap(blend_pose(a, b, t), pivots, parents))
            self.assertLess(joint_gap(blend_pose(a, b, t, pivots, parents), pivots, parents), 0.012)
        self.assertGreater(loose, 0.3, "ohne Gelenkpunkte löst sich die Schulter")
        a, b = motion.frame("tafel_hop", 17), motion.frame("tafel_hop", 18)
        for t, kept in ((0, a), (1, b)):
            for value, wanted in zip(blend_pose(a, b, t, pivots, parents), kept):
                self.assertAlmostEqual(value, wanted, places=4)


if __name__ == "__main__":
    unittest.main()
