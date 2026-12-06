"""Gelenkpunkte des Meshy-Skeletts für die App und Messung der Überblendung.

Die App mischt zwei Haltungen je Gelenk: Sie normiert die Drehung, mischte die
Verschiebung aber linear. Dadurch wanderte der Drehpunkt; beim Übergang
zwischen zwei Gesten löste sich die Schulter um bis zu 0,69 Einheiten vom
Rumpf (Figur: 2,0 hoch). Mit den Gelenkpunkten hängt die App jedes Gelenk nach
dem Mischen wieder an seinen Elternknochen (`blendTutorPose`).

  python joint_pivots.py           „pivots“ und „parents“ in meshy_motion.json schreiben
  python joint_pivots.py --check   nur prüfen (Rückgabewert 1, wenn sie fehlen oder abweichen)
  python joint_pivots.py measure   Gelenkabstand beim Mischen, bisher und jetzt

Die Messung rechnet das Mischen der App in Python nach (gleiche Formel wie
`blendTutorJoint` und `blendTutorPose`); sie führt keinen Dart-Code aus.
Benötigt nur die Standardbibliothek.
"""

import array
import json
import math
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from steady_face import ASSETS, RIG  # noqa: E402

SCALE = 2.0  # wie in bake_meshy_motion.py
TAIL_PIVOTS = ((0.0, 0.47, -0.02), (0.16, 0.37, -0.35))  # Schwanz, Schwanzspitze


def joint_pivots():
    """Ruhelage und Elternknochen je Gelenk, in App-Einheiten und App-Reihenfolge."""
    data = RIG.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    doc, blob = json.loads(data[20 : 20 + size]), data[20 + size + 8 :]
    skin = doc["skins"][0]
    joints = skin["joints"]
    accessor = doc["accessors"][skin["inverseBindMatrices"]]
    view = doc["bufferViews"][accessor["bufferView"]]
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    above = {c: i for i, node in enumerate(doc["nodes"]) for c in node.get("children", [])}
    pivots, parents = [], []
    for k, node in enumerate(joints):
        m = struct.unpack("<16f", blob[start + 64 * k : start + 64 * k + 64])  # spaltenweise
        size2 = m[0] * m[0] + m[1] * m[1] + m[2] * m[2]
        # Die inverse Bindematrix bildet den Gelenkpunkt auf den Ursprung ab.
        pivots.append([
            round(-(m[4 * c] * m[12] + m[4 * c + 1] * m[13] + m[4 * c + 2] * m[14]) / size2 * SCALE, 5)
            for c in range(3)
        ])
        parents.append(joints.index(above[node]) if above.get(node) in joints else -1)
    hips = [doc["nodes"][j]["name"] for j in joints].index("Hips")
    for k, pivot in enumerate(TAIL_PIVOTS):
        pivots.append(list(pivot))
        parents.append(hips if k == 0 else len(parents) - 1)
    if any(p >= k for k, p in enumerate(parents)):
        raise SystemExit("Elternknochen müssen vor ihren Kindern stehen")
    return dict(pivots=pivots, parents=parents)


# ------------------------------------------------------------ Mischen wie in der App
def blend_joint(a, b, t, out, k):
    """Wie blendTutorJoint: Drehung normiert, Verschiebung linear."""
    at = [a[k + q] + (b[k + q] - a[k + q]) * t for q in range(12)]
    x, y, z, u, v, w = at[0], at[1], at[2], at[4], at[5], at[6]
    length = math.sqrt(x * x + y * y + z * z)
    if length > 1e-5:
        x, y, z = x / length, y / length, z / length
        dot = u * x + v * y + w * z
        u, v, w = u - dot * x, v - dot * y, w - dot * z
        length = math.sqrt(u * u + v * v + w * w)
    if length <= 1e-5:
        out[k : k + 12] = (a if t < 0.5 else b)[k : k + 12]
    else:
        u, v, w = u / length, v / length, w / length
        out[k : k + 3] = [x, y, z]
        out[k + 4 : k + 7] = [u, v, w]
        out[k + 8 : k + 11] = [y * w - z * v, z * u - x * w, x * v - y * u]
    out[k + 3], out[k + 7], out[k + 11] = at[3], at[7], at[11]


def place(pose, joint, point):
    k = joint * 12
    return [
        pose[k + 4 * r] * point[0] + pose[k + 4 * r + 1] * point[1] + pose[k + 4 * r + 2] * point[2] + pose[k + 4 * r + 3]
        for r in range(3)
    ]


def blend_pose(a, b, t, pivots=None, parents=None):
    """Wie blendTutorPose. Ohne Gelenkpunkte: das bisherige Verhalten."""
    count = len(a) // 12
    out = [0.0] * len(a)
    for k in range(count):
        blend_joint(a, b, t, out, 12 * k)
    if pivots is None:
        return out
    for k in range(count):
        c, p = pivots[k], parents[k]
        anchor = []
        for pose in (a, b):
            at = place(pose, k, c)
            anchor.append(at if p < 0 else [at[r] - place(pose, p, c)[r] for r in range(3)])
        base = [0.0, 0.0, 0.0] if p < 0 else place(out, p, c)
        for r in range(3):
            target = base[r] + anchor[0][r] + (anchor[1][r] - anchor[0][r]) * t
            o = 12 * k + 4 * r
            out[o + 3] = target - (out[o] * c[0] + out[o + 1] * c[1] + out[o + 2] * c[2])
    return out


def joint_gap(pose, pivots, parents, joints=None):
    """Größter Abstand eines Gelenks von seinem Elternknochen."""
    return max(
        math.dist(place(pose, k, pivots[k]), place(pose, parents[k], pivots[k]))
        for k in (joints or range(len(parents)))
        if parents[k] >= 0
    )


class Motion:
    def __init__(self):
        self.info = json.loads((ASSETS / "meshy_motion.json").read_text())
        self.floats = array.array("f")
        self.floats.frombytes((ASSETS / "meshy_motion.bin").read_bytes())
        self.size = self.info["joints"] * 12

    def frame(self, clip, index):
        start = self.info["clips"][clip]["offset"] // 4 + index * self.size
        return list(self.floats[start : start + self.size])

    def middle(self, clip):
        return self.frame(clip, self.info["clips"][clip]["frames"] // 2)


HANDOVERS = [  # (aus der Mitte von, in den Anfang von)
    ("tafel_wave", "tafel_idle"),
    ("tafel_hop", "tafel_yes"),
    ("tafel_think", "tafel_hop"),
    ("tafel_talk_open", "tafel_yes"),
]


def measure():
    rig = joint_pivots()
    pivots, parents = rig["pivots"], rig["parents"]
    motion = Motion()
    shoulders = [8, 9, 12, 13]  # LeftShoulder, LeftArm, RightShoulder, RightArm
    print("Größter Gelenkabstand, bisher -> jetzt (alle Gelenke | Schultern und Oberarme)")
    stored = max(
        joint_gap(motion.frame(c, f), pivots, parents)
        for c, clip in motion.info["clips"].items()
        for f in range(clip["frames"])
    )
    print(f"gespeicherte Bilder                 {stored:.3f}")
    for clip, entry in motion.info["clips"].items():
        worst = [0.0] * 4
        for f in range(entry["frames"] - 1):
            a, b = motion.frame(clip, f), motion.frame(clip, f + 1)
            for n, args in enumerate(((), (pivots, parents))):
                pose = blend_pose(a, b, 0.5, *args)
                worst[n] = max(worst[n], joint_gap(pose, pivots, parents))
                worst[2 + n] = max(worst[2 + n], joint_gap(pose, pivots, parents, shoulders))
        print(f"zwischen zwei Bildern {clip:16} {worst[0]:.3f} -> {worst[1]:.3f} | {worst[2]:.3f} -> {worst[3]:.3f}")
    for source, target in HANDOVERS:
        a, b = motion.middle(source), motion.frame(target, 0)
        for mix in (0.25, 0.5, 0.75):
            old, new = blend_pose(b, a, 1 - mix), blend_pose(b, a, 1 - mix, pivots, parents)
            print(
                f"{source} -> {target}, {mix:.0%}".ljust(38)
                + f"{joint_gap(old, pivots, parents):.3f} -> {joint_gap(new, pivots, parents):.3f} | "
                + f"{joint_gap(old, pivots, parents, shoulders):.3f} -> {joint_gap(new, pivots, parents, shoulders):.3f}"
            )


def main(argv):
    if argv[:1] == ["measure"]:
        measure()
        return 0
    path = ASSETS / "meshy_motion.json"
    info = json.loads(path.read_text())
    wanted = joint_pivots()
    if len(wanted["parents"]) != info["joints"]:
        raise SystemExit("Skelett und Bewegungssatz haben verschieden viele Gelenke")
    if all(info.get(key) == value for key, value in wanted.items()):
        print("Gelenkpunkte: bereits eingetragen, nichts geändert")
        return 0
    if "--check" in argv:
        print("Gelenkpunkte: fehlen in meshy_motion.json oder weichen ab")
        return 1
    info.update(wanted)
    path.write_text(json.dumps(info, indent=2) + "\n")
    print(f"Gelenkpunkte: {len(wanted['parents'])} Gelenke eingetragen")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
