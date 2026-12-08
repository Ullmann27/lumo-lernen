"""Prüft, dass Baby-Lumos Wangen beim Nicken mit dem Kopf gehen.

  python -m unittest tools/baby_tutor/test_steady_jaw.py
  python tools/baby_tutor/test_steady_jaw.py measure [ANDERE.bin]

`measure` gibt je Clip an, wie weit seitliche Gesichtspunkte (Wangen, |x| > 0,1)
höchstens unter die starre Kopfbewegung absinken, in Modelleinheiten
(Figur 2,0 hoch, Kopf etwa 0,87). Nur Standardbibliothek.
"""

import array
import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from steady_face import ASSETS, FACE, rig_names  # noqa: E402
from steady_jaw import steady_jaw  # noqa: E402


def cheek_drop(data):
    """Je Clip: größtes Absinken einer Wange unter die Bewegung des Kopfknochens."""
    mesh = json.loads((ASSETS / "mesh.json").read_text())
    info = json.loads((ASSETS / "meshy_motion.json").read_text())
    points, groups = mesh["positions"], mesh["groups"]
    count, joints = info["vertices"], info["joints"]
    head = rig_names().index("Head")
    cheeks = [i for i, g in enumerate(groups) if g in FACE and abs(points[i][0]) > 0.1]
    floats = array.array("f")
    floats.frombytes(bytes(data[: len(data) // 4 * 4]))
    result = {}
    for name, clip in info["clips"].items():
        worst = 0.0
        for frame in range(clip["frames"]):
            start = clip["offset"] // 4 + frame * joints * 12
            pose = floats[start : start + joints * 12]
            hy = pose[head * 12 + 4 : head * 12 + 8]
            for i in cheeks:
                x, y, z = points[i]
                moved = 0.0
                for k in range(4 * i, 4 * i + 4):
                    w = data[4 * count + k]
                    if w:
                        row = pose[data[k] * 12 + 4 : data[k] * 12 + 8]
                        moved += w / 255 * (row[0] * x + row[1] * y + row[2] * z + row[3])
                rigid = hy[0] * x + hy[1] * y + hy[2] * z + hy[3]
                worst = max(worst, rigid - moved)
        result[name] = worst
    return result


class SteadyJawTest(unittest.TestCase):
    def test_face_loses_arm_and_collar_fades(self):
        names = ["Hips", "neck", "Head"] + [s + p for s in ("Left", "Right") for p in ("Shoulder", "Arm", "ForeArm", "Hand")]
        mesh = dict(
            positions=[[0.2, 1.16, 0.4], [0.2, 1.20, 0.0], [0.2, 1.05, 0.0], [0.3, 1.16, 0.2]],
            groups=["lipLower", "body", "body", "armL"],
        )
        # Gelenke je Punkt, dann Gewichte je Punkt.
        joints = [2, 1, 3, 4] + [2, 1, 3, 0] + [2, 3, 0, 0] + [3, 4, 0, 0]
        weights = [100, 50, 70, 35] + [100, 55, 100, 0] + [100, 155, 0, 0] + [200, 55, 0, 0]
        table = bytearray(joints + weights)
        before = bytes(table)
        self.assertEqual(steady_jaw(table, mesh, names), 2)
        lip = dict(zip(table[0:4], table[16:20]))
        self.assertEqual(sum(w for j, w in lip.items() if j in (3, 4)), 0, "Unterlippe ohne Arm")
        self.assertEqual(sum(lip.values()), 255)
        self.assertEqual(lip[2] + lip.get(1, 0), 255)
        self.assertGreater(lip[1], 50, "Hals behält und bekommt seinen Teil")
        collar = dict(zip(table[4:8], table[20:24]))
        self.assertEqual(collar.get(3, 0), 0, "über y 1,18 kein Armanteil am Kragen")
        self.assertEqual(sum(collar.values()), 255)
        self.assertEqual((table[8:12], table[24:28]), (before[8:12], before[24:28]), "unter y 1,08 unverändert")
        self.assertEqual((table[12:16], table[28:32]), (before[12:16], before[28:32]), "Arm unverändert")
        self.assertEqual(steady_jaw(table, mesh, names), 0, "zweiter Lauf ändert nichts")

    def test_shipped_cheeks_follow_the_nod(self):
        data = bytearray((ASSETS / "meshy_motion.bin").read_bytes())
        mesh = json.loads((ASSETS / "mesh.json").read_text())
        self.assertEqual(steady_jaw(bytearray(data), mesh, rig_names()), 0)
        drop = cheek_drop(data)
        self.assertLess(drop["tafel_yes"], 0.035, "Nicken zieht die Wangen nach unten")
        for clip, value in drop.items():
            self.assertLess(value, 0.04, clip)


if __name__ == "__main__":
    if sys.argv[1:2] == ["measure"]:
        source = Path(sys.argv[2]) if len(sys.argv) > 2 else ASSETS / "meshy_motion.bin"
        for clip, value in cheek_drop(source.read_bytes()).items():
            print(f"{clip:16} Wangen unter Kopfbewegung bis {value:.4f}")
    else:
        unittest.main()
