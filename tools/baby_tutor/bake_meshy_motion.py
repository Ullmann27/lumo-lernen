"""Meshy-Rig und Meshy-Bewegungen für Baby-Lumo in das App-Format bringen.

Baby-Lumo wurde in Meshy geriggt (24 Knochen, Zweibeiner) und dort animiert:
Bewegungen aus der Meshy-Bibliothek und zwei Text-zu-Bewegung-Clips. Dieses
Werkzeug hat zwei Schritte.

  pack  Rohdaten von Meshy (GLB mit Textur, je ~5 MB) auf das Nötige kürzen:
        Skelett, Hautgewichte und Bewegungsspuren. Das Ergebnis liegt unter
        tools/baby_tutor/media/meshy/ und lässt sich in Blender und Godot
        öffnen. Die Rohdateien selbst kommen nicht ins Projekt.

  bake  Aus diesen Quellen die Hauttabellen der App schreiben:
        assets/baby_tutor/meshy_motion.bin und meshy_motion.json, im selben
        Aufbau wie motion.bin (Gelenke und Gewichte je Punkt, dann je Bild
        eine 3x4-Matrix pro Gelenk, 15 Bilder pro Sekunde).

Der Schweif hat im Meshy-Skelett keinen Knochen. Er behält seine zwei eigenen
Gelenke aus dem bisherigen Skelett: Sie hängen an der Hüfte, folgen ihr mit
kurzer Verzögerung und wedeln leicht. Kopfpunkte werden von der Armkette
gelöst (steady_face.py), Rumpf und Ärmel voneinander (free_arms.py). Alle
anderen Punkte verwenden die Gewichte und
Bewegungen genau so, wie Meshy sie geliefert hat.

Aufruf:
  python bake_meshy_motion.py pack ROHORDNER
  python bake_meshy_motion.py bake
Benötigt nur numpy.
"""

import json
import struct
import sys
from pathlib import Path

import numpy as np

from free_arms import free_arms
from joint_pivots import TAIL_PIVOTS as TAIL_PIVOT_LIST, joint_pivots
from steady_face import steady_face
from steady_jaw import steady_jaw

ROOT = Path(__file__).resolve().parents[2]
MEDIA = ROOT / "tools/baby_tutor/media/meshy"
ASSETS = ROOT / "assets/baby_tutor"
FPS = 15
SCALE = 2.0  # Meshy liefert die Figur 1 m hoch, das App-Netz ist 2 Einheiten hoch.
TAIL = ("Schwanz", "Schwanzspitze")
TAIL_PIVOTS = np.array(TAIL_PIVOT_LIST)
TAIL_LAG = (0.10, 0.22)  # Sekunden hinter der Hüfte
TAIL_WAG = (5.0, 9.0)  # Grad

# Rohdatei, Clip darin -> Name in der App. `loop`: läuft im Kreis. `still`:
# Schritte bleiben am Ort (die App verschiebt die Figur selbst). `cut`:
# verwendeter Ausschnitt in Sekunden. `turn`: Drehung der ganzen Bewegung um
# die Hochachse in Grad, damit Lumo beim Erklären zum Kind schaut.
CLIPS = [
    dict(name="tafel_walk", file="walking", clip=0, loop=True, still=True),
    dict(name="tafel_point", file="t2m_point", clip=0),
    dict(name="tafel_write", file="t2m_write", clip=0),
    dict(name="tafel_idle", file="idle3", clip=0, loop=True),
    dict(name="tafel_sway", file="library", clip="Happy_Sway_Standing", loop=True),
    dict(name="tafel_wave", file="library", clip="Big_Wave_Hello", cut=(1.7, 3.9)),
    dict(name="tafel_talk", file="library", clip="Talk_with_Right_Hand_Open", turn=18),
    dict(name="tafel_talk_open", file="library", clip="Talk_with_Hands_Open", turn=13),
    dict(name="tafel_show", file="library", clip="Talk_with_Left_Hand_Raised", cut=(0.0, 3.0)),
    dict(name="tafel_yes", file="library", clip="Agree_Gesture", cut=(2.3, 5.6)),
    dict(name="tafel_think", file="library", clip="Confused_Scratch", cut=(0.6, 3.2)),
    dict(name="tafel_hop", file="library", clip="Hop_with_Arms_Raised"),
]
NEUTRAL = "tafel_idle"  # Jede einmalige Bewegung beginnt und endet in dieser Haltung.
EASE_IN, EASE_OUT = 0.25, 0.35


# ---------------------------------------------------------------- glTF lesen
class Glb:
    def __init__(self, path):
        data = Path(path).read_bytes()
        size = struct.unpack_from("<I", data, 12)[0]
        self.doc = json.loads(data[20 : 20 + size])
        self.blob = data[28 + size :]
        self.nodes = self.doc["nodes"]

    def array(self, index):
        acc = self.doc["accessors"][index]
        view = self.doc["bufferViews"][acc["bufferView"]]
        cols = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[acc["type"]]
        kind = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[acc["componentType"]]
        start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        width = np.dtype(kind).itemsize * cols
        stride = view.get("byteStride") or width
        if stride != width:
            raw = np.frombuffer(self.blob, "u1", stride * acc["count"], start)
            raw = raw.reshape(acc["count"], stride)[:, :width]
            return np.frombuffer(raw.tobytes(), kind).reshape(-1, cols)
        return np.frombuffer(self.blob, kind, cols * acc["count"], start).reshape(-1, cols)

    def parents(self):
        return {c: i for i, n in enumerate(self.nodes) for c in n.get("children", [])}

    def rest(self):
        """Ruhelage je Knoten als (Verschiebung, Drehung xyzw, Maßstab)."""
        return (
            np.array([n.get("translation", [0, 0, 0]) for n in self.nodes], float),
            np.array([n.get("rotation", [0, 0, 0, 1]) for n in self.nodes], float),
            np.array([n.get("scale", [1, 1, 1]) for n in self.nodes], float),
        )


def quat_matrix(q):
    x, y, z, w = np.moveaxis(q, -1, 0)
    m = np.empty(q.shape[:-1] + (3, 3))
    m[..., 0, 0] = 1 - 2 * (y * y + z * z)
    m[..., 0, 1] = 2 * (x * y - z * w)
    m[..., 0, 2] = 2 * (x * z + y * w)
    m[..., 1, 0] = 2 * (x * y + z * w)
    m[..., 1, 1] = 1 - 2 * (x * x + z * z)
    m[..., 1, 2] = 2 * (y * z - x * w)
    m[..., 2, 0] = 2 * (x * z - y * w)
    m[..., 2, 1] = 2 * (y * z + x * w)
    m[..., 2, 2] = 1 - 2 * (x * x + y * y)
    return m


def nlerp(a, b, f):
    """Kürzester Weg zwischen zwei Drehungen; f darf je Zeile verschieden sein."""
    b = np.where((a * b).sum(-1, keepdims=True) < 0, -b, b)
    q = a * (1 - f) + b * f
    return q / np.linalg.norm(q, axis=-1, keepdims=True)


def axis_rotation(axis, degrees):
    a = np.radians(degrees)
    c, s = np.cos(a), np.sin(a)
    x, y, z = axis
    return np.array(
        [
            [c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
            [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
            [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)],
        ]
    )


def nearest_rotation(m):
    u, _, vt = np.linalg.svd(m)
    return u @ vt


# ---------------------------------------------------------------- pack
def repack(glb, keep_mesh, path):
    """Schreibt Skelett, Haut und Spuren ohne Textur, Material und Formen."""
    doc, used, order = glb.doc, {}, []

    def take(index):
        if index not in used:
            used[index] = len(order)
            order.append(index)
        return used[index]

    out = dict(
        asset=dict(version="2.0", generator="Lumo bake_meshy_motion.py"),
        scene=0,
        scenes=doc["scenes"],
        nodes=[{k: v for k, v in n.items() if k != "mesh" or keep_mesh} for n in doc["nodes"]],
        skins=[
            dict(joints=s["joints"], inverseBindMatrices=take(s["inverseBindMatrices"]))
            for s in doc["skins"]
        ],
    )
    if keep_mesh:
        prim = doc["meshes"][0]["primitives"][0]
        attrs = {k: take(prim["attributes"][k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0")}
        out["meshes"] = [dict(primitives=[dict(attributes=attrs, indices=take(prim["indices"]))])]
    else:
        for node in out["nodes"]:
            node.pop("skin", None)
    out["animations"] = [
        dict(
            name=a.get("name", ""),
            channels=a["channels"],
            samplers=[
                dict(
                    input=take(s["input"]),
                    output=take(s["output"]),
                    interpolation=s.get("interpolation", "LINEAR"),
                )
                for s in a["samplers"]
            ],
        )
        for a in doc.get("animations", [])
        if keep_mesh is False
    ]
    if not out["animations"]:
        del out["animations"]
    blob, views, accessors = bytearray(), [], []
    for index in order:
        acc = dict(doc["accessors"][index])
        data = np.ascontiguousarray(glb.array(index)).tobytes()
        blob.extend(bytes(-len(blob) % 4))
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(data)))
        blob.extend(data)
        acc.pop("byteOffset", None)
        acc.pop("sparse", None)
        acc["bufferView"] = len(views) - 1
        accessors.append(acc)
    blob.extend(bytes(-len(blob) % 4))
    out.update(accessors=accessors, bufferViews=views, buffers=[dict(byteLength=len(blob))])
    text = json.dumps(out, separators=(",", ":"), ensure_ascii=False).encode()
    text += b" " * (-len(text) % 4)
    body = (
        struct.pack("<II", len(text), 0x4E4F534A)
        + text
        + struct.pack("<II", len(blob), 0x004E4942)
        + bytes(blob)
    )
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, len(body) + 12) + body)
    return len(body) + 12


def pack(raw):
    raw = Path(raw)
    MEDIA.mkdir(parents=True, exist_ok=True)
    size = repack(Glb(raw / "rigged.glb"), True, MEDIA / "Baby-LUMO-MeshyRig.glb")
    print(f"Baby-LUMO-MeshyRig.glb {size} Bytes")
    for name in sorted({c["file"] for c in CLIPS}):
        source = raw / f"{name}.glb"
        if not source.exists():
            print(f"{name}.glb fehlt im Rohordner, übersprungen")
            continue
        glb = Glb(source)
        size = repack(glb, False, MEDIA / f"{name}.glb")
        names = [a.get("name", "") for a in glb.doc["animations"]]
        print(f"{name}.glb {size} Bytes, Clips: {names}")


# ---------------------------------------------------------------- bake
def sample(glb, animation, times):
    """Lokale Lage je Bild: (Verschiebung, Drehung, Maßstab) mit Form [Bild, Knoten, ...]."""
    t0, r0, s0 = glb.rest()
    frames = len(times)
    tr, ro, sc = (np.repeat(a[None], frames, 0) for a in (t0, r0, s0))
    for channel in animation["channels"]:
        node, prop = channel["target"]["node"], channel["target"]["path"]
        sampler = animation["samplers"][channel["sampler"]]
        keys = glb.array(sampler["input"]).ravel().astype(float)
        values = glb.array(sampler["output"]).astype(float)
        k = np.clip(np.searchsorted(keys, times, side="right") - 1, 0, len(keys) - 1)
        n = np.minimum(k + 1, len(keys) - 1)
        span = np.where(n > k, keys[n] - keys[k], 1.0)
        f = np.clip((times - keys[k]) / span, 0, 1)[:, None]
        if prop == "rotation":
            ro[:, node] = nlerp(values[k], values[n], f)
        elif prop == "translation":
            tr[:, node] = values[k] * (1 - f) + values[n] * f
        elif prop == "scale":
            sc[:, node] = values[k] * (1 - f) + values[n] * f
    return tr, ro, sc


def skin_matrices(glb, pose, joints, inverse_bind):
    """Hautmatrix je Bild und Gelenk im Raum des Meshy-Netzes."""
    tr, ro, sc = pose
    frames, count = tr.shape[:2]
    local = np.zeros((frames, count, 4, 4))
    local[..., :3, :3] = quat_matrix(ro) * sc[..., None, :]
    local[..., :3, 3] = tr
    local[..., 3, 3] = 1
    parents, world = glb.parents(), {}

    def solve(i):
        if i not in world:
            world[i] = solve(parents[i]) @ local[:, i] if i in parents else local[:, i]
        return world[i]

    return np.stack([solve(j) for j in joints], 1) @ inverse_bind


def load_rig():
    rig = Glb(MEDIA / "Baby-LUMO-MeshyRig.glb")
    skin = rig.doc["skins"][0]
    names = [rig.nodes[j]["name"] for j in skin["joints"]]
    attrs = rig.doc["meshes"][0]["primitives"][0]["attributes"]
    weights = rig.array(attrs["WEIGHTS_0"]).astype(float)
    if weights.max() > 1:
        weights /= weights.max()
    return dict(
        names=names,
        positions=rig.array(attrs["POSITION"]).astype(float) * SCALE,
        joints=rig.array(attrs["JOINTS_0"]).astype(int),
        weights=weights,
    )


def skin_tables(rig, mesh):
    """Gewichte je App-Punkt: Meshy für den Körper, eigene Gelenke für den Schweif."""
    points = np.array(mesh["positions"])
    count = len(rig["names"])
    lookup = np.empty(len(points), int)
    for start in range(0, len(points), 512):
        part = points[start : start + 512]
        distance = ((part[:, None] - rig["positions"][None]) ** 2).sum(-1)
        lookup[start : start + 512] = distance.argmin(1)
        if distance.min(1).max() > 1e-6:
            raise SystemExit("Meshy-Netz und App-Netz passen nicht aufeinander")
    influence = np.zeros((len(points), count + 2))
    for k in range(4):
        np.add.at(
            influence,
            (np.arange(len(points)), rig["joints"][lookup, k]),
            rig["weights"][lookup, k],
        )
    # Der Schweif: Anteile aus dem bisherigen Skelett der App.
    legacy = (ASSETS / "motion.bin").read_bytes()
    info = json.loads((ASSETS / "motion.json").read_text())
    n = info["vertices"]
    old_joint = np.frombuffer(legacy, "u1", n * 4).reshape(n, 4)
    old_weight = np.frombuffer(legacy, "u1", n * 4, n * 4).reshape(n, 4) / 255.0
    # Reihenfolge der Gelenke im bisherigen Skelett: 9 Schwanz, 10 Schwanzspitze.
    tail = np.stack([(old_weight * (old_joint == j)).sum(1) for j in (9, 10)], 1)
    share = tail.sum(1)
    hips = rig["names"].index("Hips")
    body = influence[:, :count]
    body /= body.sum(1, keepdims=True)
    # Am Schweifansatz bleibt Meshys Mischung; je mehr Schweif, desto mehr Hüfte.
    only_hips = np.zeros_like(body)
    only_hips[:, hips] = 1
    toward = ease(share / 0.5)[:, None]
    body = body * (1 - toward) + only_hips * toward
    influence[:, :count] = body * (1 - share)[:, None]
    influence[:, count:] = tail
    order = np.argsort(-influence, 1)[:, :4]
    top = np.take_along_axis(influence, order, 1)
    top /= top.sum(1, keepdims=True)
    packed = np.rint(top * 255).astype(int)
    packed[:, 0] += 255 - packed.sum(1)
    assert np.all((packed >= 0) & (packed <= 255))
    return order.astype("u1"), packed.astype("u1")


def tail_matrices(hips, seconds, loop):
    """Zwei Schweifgelenke: an der Hüfte befestigt, verzögert, leicht wedelnd."""
    frames = len(hips)
    times = np.arange(frames) / FPS
    rotation = np.stack([nearest_rotation(m[:3, :3]) for m in hips])

    def delayed(lag):
        index = times - lag
        index = index % seconds if loop else np.clip(index, 0, None)
        return rotation[np.clip(np.rint(index * FPS).astype(int), 0, frames - 1)]

    cycles = max(1, round(0.8 * seconds))
    swing = np.sin(2 * np.pi * cycles * times / seconds)
    if not loop:
        swing = swing * np.sin(np.pi * np.clip(times / seconds, 0, 1))
    out = np.zeros((frames, 2, 4, 4))
    out[..., 3, 3] = 1
    parent = hips
    for k in range(2):
        turn = delayed(TAIL_LAG[k])
        for f in range(frames):
            wag = axis_rotation((0.0, 1.0, 0.0), TAIL_WAG[k] * swing[f - k if f >= k else 0])
            r = wag @ turn[f]
            anchor = parent[f][:3, :3] @ TAIL_PIVOTS[k] + parent[f][:3, 3]
            out[f, k, :3, :3] = r
            out[f, k, :3, 3] = anchor - r @ TAIL_PIVOTS[k]
        parent = out[:, k]
    return out


def ease(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def bake():
    rig = load_rig()
    mesh = json.loads((ASSETS / "mesh.json").read_text())
    joints, weights = skin_tables(rig, mesh)
    count = len(rig["names"]) + 2
    data = bytearray(joints.tobytes() + weights.tobytes())
    # Meshys Armknochen reichen bis ins Gesicht; siehe steady_face.py.
    steady_face(data, mesh, rig["names"])
    # Arme und Flanke/Hüfte hängen bei Meshy aneinander; siehe free_arms.py.
    free_arms(data, mesh, rig["names"])
    # Kinn, Unterlippe und untere Wangen liegen unter der Naht von
    # steady_face und hingen noch an den Schultern; siehe steady_jaw.py.
    steady_jaw(data, mesh, rig["names"])
    info = dict(
        vertices=len(joints),
        joints=count,
        clips={},
        weightsOffset=len(joints) * 4,
        source="Meshy: Rigging, Animationsbibliothek und Text zu Bewegung",
    )
    sources, neutral, node_order = {}, None, None
    plan = sorted(CLIPS, key=lambda c: c["name"] != NEUTRAL)
    for clip in plan:
        path = MEDIA / f"{clip['file']}.glb"
        if not path.exists():
            print(f"{clip['name']}: Quelle {path.name} fehlt, übersprungen")
            continue
        glb = sources.setdefault(clip["file"], Glb(path))
        animations = glb.doc["animations"]
        wanted = clip["clip"]
        if isinstance(wanted, int):
            animation = animations[wanted]
        else:
            found = [a for a in animations if wanted.lower() in a.get("name", "").lower()]
            if not found:
                print(f"{clip['name']}: Clip {wanted} fehlt in {path.name}, übersprungen")
                continue
            animation = found[0]
        keys = np.concatenate([glb.array(s["input"]).ravel() for s in animation["samplers"]])
        start, end = clip.get("cut", (float(keys.min()), float(keys.max())))
        seconds = end - start
        frames = round(seconds * FPS) + 1
        times = start + np.arange(frames) / FPS
        times[-1] = end
        pose = list(sample(glb, animation, times))
        skin = glb.doc["skins"][0]
        names = [glb.nodes[j]["name"] for j in skin["joints"]]
        assert names == rig["names"], "Clip und Rig haben verschiedene Skelette"
        order = [n.get("name") for n in glb.nodes]
        assert node_order in (None, order), "Clips mit verschiedener Knotenfolge"
        node_order = order
        hip = skin["joints"][names.index("Hips")]
        loop = clip.get("loop", False)
        if clip.get("still"):
            # Schritte am Ort: Die App verschiebt die Figur selbst über die Bühne.
            drift = pose[0][-1, hip] - pose[0][0, hip]
            drift[1] = 0
            pose[0][:, hip] -= drift * ((times - start) / seconds)[:, None]
        if loop:
            # Ein Kreislauf: das letzte Bild gleitet in das erste zurück.
            blend = ease(1 - (end - times) / min(0.3, seconds / 3))[:, None, None]
            first = [p[:1] for p in pose]
            pose[0] = pose[0] * (1 - blend) + first[0] * blend
            pose[1] = nlerp(pose[1], np.broadcast_to(first[1], pose[1].shape), blend)
        if clip["name"] == NEUTRAL:
            neutral = [p[0].copy() for p in pose]
        elif not loop and neutral is not None:
            # Einmalige Bewegungen kommen aus der ruhigen Haltung und enden dort.
            # Lumo bleibt dabei auf seinem Platz stehen.
            pose[0][:, hip, 0] -= pose[0][0, hip, 0] - neutral[0][hip, 0]
            pose[0][:, hip, 2] -= pose[0][0, hip, 2] - neutral[0][hip, 2]
            mix = ease((times - start) / EASE_IN) * ease((end - times) / EASE_OUT)
            mix = mix[:, None, None]
            pose[0] = neutral[0][None] * (1 - mix) + pose[0] * mix
            pose[1] = nlerp(np.broadcast_to(neutral[1], pose[1].shape), pose[1], mix)
        inverse_bind = glb.array(skin["inverseBindMatrices"]).reshape(-1, 4, 4)
        inverse_bind = inverse_bind.transpose(0, 2, 1).astype(float)
        mats = skin_matrices(glb, pose, skin["joints"], inverse_bind)
        mats[..., :3, 3] *= SCALE
        if clip.get("turn"):
            spin = np.eye(4)
            spin[:3, :3] = axis_rotation((0.0, 1.0, 0.0), clip["turn"])
            centre = np.array([0.0, 0.0, 0.27])  # über den Füßen
            spin[:3, 3] = centre - spin[:3, :3] @ centre
            mats = spin @ mats
        tail = tail_matrices(mats[:, names.index("Hips")], seconds, loop)
        full = np.concatenate([mats, tail], 1)
        offset = len(data)
        data.extend(full[:, :, :3, :].astype("<f4").tobytes())
        info["clips"][clip["name"]] = dict(
            offset=offset, frames=frames, seconds=round(seconds, 5), loop=loop
        )
        print(f"{clip['name']}: {frames} Bilder, {seconds:.2f} s")
    (ASSETS / "meshy_motion.bin").write_bytes(data)
    # Gelenkpunkte für das Mischen zweier Haltungen; siehe joint_pivots.py.
    info.update(joint_pivots())
    (ASSETS / "meshy_motion.json").write_text(json.dumps(info, indent=2) + "\n")
    print(f"{len(joints)} Punkte, {count} Gelenke, {len(info['clips'])} Clips, {len(data)} Bytes")


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "pack":
        pack(sys.argv[2])
    elif len(sys.argv) == 2 and sys.argv[1] == "bake":
        bake()
    else:
        raise SystemExit(__doc__)
