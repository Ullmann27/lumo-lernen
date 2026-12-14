"""Prüft, dass Baby-Lumos Gesicht bei allen Tafelbewegungen in Form bleibt.

  python -m unittest tools/baby_tutor/test_steady_face.py
  python tools/baby_tutor/test_steady_face.py measure [ANDERE.bin]

`measure` gibt je Clip die größte Änderung von Augenabstand und Wangenbreite
gegenüber der Ruhehaltung aus, wahlweise für eine andere Hauttabelle (etwa
den Stand vor der Korrektur aus `git show`).
"""

import array
import json
import math
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from steady_face import ASSETS, FACE, rig_names, steady_face  # noqa: E402


def face_change(data):
    """Je Clip: (Augenabstand, Wangenbreite) als größte relative Abweichung."""
    mesh = json.loads((ASSETS / "mesh.json").read_text())
    info = json.loads((ASSETS / "meshy_motion.json").read_text())
    points, groups = mesh["positions"], mesh["groups"]
    count, joints = info["vertices"], info["joints"]
    eyes = [[i for i, g in enumerate(groups) if g == name] for name in ("eyeL", "eyeR")]
    head = [i for i, g in enumerate(groups) if g == "head"]
    cheeks = [min(head, key=lambda i: points[i][0]), max(head, key=lambda i: points[i][0])]
    used = sorted({*eyes[0], *eyes[1], *cheeks})
    floats = array.array("f")
    floats.frombytes(bytes(data[: len(data) // 4 * 4]))

    def measure(place):
        centre = [[sum(place[i][a] for i in eye) / len(eye) for a in range(3)] for eye in eyes]
        return math.dist(*centre), math.dist(place[cheeks[0]], place[cheeks[1]])

    rest = measure(points)
    result = {}
    for name, clip in info["clips"].items():
        worst = [0.0, 0.0]
        for frame in range(clip["frames"]):
            start = clip["offset"] // 4 + frame * joints * 12
            pose = floats[start : start + joints * 12]
            place = {}
            for i in used:
                x, y, z = points[i]
                moved = [0.0, 0.0, 0.0]
                for k in range(4 * i, 4 * i + 4):
                    weight, b = data[4 * count + k], data[k] * 12
                    for a in range(3):
                        row = pose[b + 4 * a : b + 4 * a + 4]
                        moved[a] += weight / 255 * (row[0] * x + row[1] * y + row[2] * z + row[3])
                place[i] = moved
            for a, value in enumerate(measure(place)):
                worst[a] = max(worst[a], abs(value / rest[a] - 1))
        result[name] = tuple(worst)
    return result


class SteadyFaceTest(unittest.TestCase):
    def test_face_points_leave_the_arm_chain_above_the_seam(self):
        names = ["Hips", "Head"] + [s + p for s in ("Left", "Right") for p in ("Shoulder", "Arm", "ForeArm", "Hand")]
        mesh = dict(
            positions=[[0.4, 1.35, 0.2], [0.3, 1.19, 0.2], [0.3, 1.35, 0.2], [0.2, 1.4, 0.2]],
            groups=["head", "head", "armL", "eyeL"],
        )
        row = [1, 2, 3, 0]  # Head, LeftShoulder, LeftArm, Hips
        table = bytearray(row * 3 + [2, 3, 4, 0] + [115, 80, 60, 0] * 3 + [100, 80, 50, 25])
        before = bytes(table)
        self.assertEqual(steady_face(table, mesh, names), 2)
        self.assertEqual((table[0], table[16]), (1, 255), "Wange hängt nur am Kopf")
        self.assertEqual(sum(table[17:20]), 0)
        self.assertEqual(table[4:12], before[4:12], "Naht und Arm bleiben")
        self.assertEqual(table[20:28], before[20:28])
        self.assertEqual(list(table[12:14]), [0, 1], "ohne Kopfanteil: Arm geht an den Kopf")
        self.assertEqual(list(table[28:32]), [25, 230, 0, 0])
        self.assertEqual(steady_face(table, mesh, names), 0, "zweiter Lauf ändert nichts")

    def test_shipped_face_keeps_its_proportions_in_every_clip(self):
        data = bytearray((ASSETS / "meshy_motion.bin").read_bytes())
        mesh = json.loads((ASSETS / "mesh.json").read_text())
        self.assertEqual(steady_face(bytearray(data), mesh, rig_names()), 0)
        self.assertEqual({g for g in mesh["groups"]} & FACE, FACE)
        for clip, (eyes, cheeks) in face_change(data).items():
            self.assertLess(eyes, 0.005, f"{clip}: Augenabstand")
            self.assertLess(cheeks, 0.005, f"{clip}: Wangenbreite")


if __name__ == "__main__":
    if sys.argv[1:2] == ["measure"]:
        source = Path(sys.argv[2]) if len(sys.argv) > 2 else ASSETS / "meshy_motion.bin"
        for clip, (eyes, cheeks) in face_change(source.read_bytes()).items():
            print(f"{clip:16} Augenabstand ±{eyes:6.1%}  Wangenbreite ±{cheeks:6.1%}")
    else:
        unittest.main()
