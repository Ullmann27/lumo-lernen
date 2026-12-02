"""Retarget the supplied Godot-probe GLB onto Baby-LUMO and bake mobile skin matrices.

Usage: python retarget_learning_motion.py SOURCE.glb VIOLET.glb mesh.json OUTPUT_DIRECTORY
The mobile tables use the same poses and weights as the exported glTF animations.
"""

import json
import struct
import sys
from pathlib import Path

import numpy as np
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation


class Glb:
    def __init__(self, path):
        data = Path(path).read_bytes()
        n = struct.unpack_from("<I", data, 12)[0]
        self.doc = json.loads(data[20 : 20 + n])
        self.blob = bytearray(data[28 + n :])
        self.nodes = self.doc["nodes"]

    def array(self, index):
        a = self.doc["accessors"][index]
        view = self.doc["bufferViews"][a["bufferView"]]
        cols = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        dtype = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        return np.frombuffer(
            bytes(
                self.blob[view["byteOffset"] : view["byteOffset"] + view["byteLength"]]
            ),
            dtype=dtype,
            count=cols * a["count"],
            offset=a.get("byteOffset", 0),
        ).reshape(-1, cols)

    def add(self, values, kind, component=5126, bounds=False):
        dtype = {5121: "u1", 5123: "<u2", 5126: "<f4"}[component]
        data = np.asarray(values, dtype=dtype)
        self.blob.extend(bytes(-len(self.blob) % 4))
        index = len(self.doc["bufferViews"])
        self.doc["bufferViews"].append(
            dict(buffer=0, byteOffset=len(self.blob), byteLength=data.nbytes)
        )
        self.blob.extend(data.tobytes())
        a = dict(bufferView=index, componentType=component, count=len(data), type=kind)
        if bounds:
            a.update(
                min=data.min(axis=0).reshape(-1).tolist(),
                max=data.max(axis=0).reshape(-1).tolist(),
            )
        self.doc["accessors"].append(a)
        return len(self.doc["accessors"]) - 1

    def save(self, path):
        self.blob.extend(bytes(-len(self.blob) % 4))
        self.doc["buffers"][0]["byteLength"] = len(self.blob)
        metadata = json.dumps(
            self.doc, separators=(",", ":"), ensure_ascii=False
        ).encode()
        metadata += b" " * (-len(metadata) % 4)
        blob = (
            struct.pack("<II", len(metadata), 0x4E4F534A)
            + metadata
            + struct.pack("<II", len(self.blob), 0x004E4942)
            + self.blob
        )
        path.write_bytes(struct.pack("<III", 0x46546C67, 2, len(blob) + 12) + blob)

    def transforms(self):
        transforms = []
        for n in self.nodes:
            m = np.eye(4)
            m[:3, :3] = Rotation.from_quat(
                n.get("rotation", [0, 0, 0, 1])
            ).as_matrix() @ np.diag(n.get("scale", [1, 1, 1]))
            m[:3, 3] = n.get("translation", [0, 0, 0])
            transforms.append(m)
        return np.stack(transforms)

    def parents(self):
        return {c: i for i, n in enumerate(self.nodes) for c in n.get("children", [])}


def world(local, parents):
    result = np.empty_like(local)
    done = set()

    def visit(i):
        if i not in done:
            result[i] = visit(parents[i]) @ local[i] if i in parents else local[i]
            done.add(i)
        return result[i]

    for i in range(len(local)):
        visit(i)
    return result


def rotation(m):
    return Rotation.from_matrix(m[:3, :3]).as_matrix()


def convert(source, violet, mobile, folder):
    folder.mkdir(parents=True, exist_ok=True)
    src, dst = Glb(source), Glb(violet)
    sl = src.transforms()
    sp = src.parents()
    sw = world(sl, sp)
    sn = {n["name"]: i for i, n in enumerate(src.nodes)}
    skin = dst.doc["skins"][0]
    joints = skin["joints"]
    dn = {n["name"]: i for i, n in enumerate(dst.nodes)}
    dl = dst.transforms()
    dp = dst.parents()
    dw = world(dl, dp)
    attrs = dst.doc["meshes"][0]["primitives"][0]["attributes"]
    pos = dst.array(attrs["POSITION"])
    indices = dst.array(attrs["JOINTS_0"]).astype(int)
    weights = dst.array(attrs["WEIGHTS_0"]).astype(float)
    if weights.max() > 1:
        weights /= weights.max()
    influences = np.zeros((len(pos), len(joints)))
    for i in range(4):
        np.add.at(influences, (np.arange(len(pos)), indices[:, i]), weights[:, i])
    binding = {
        "Becken": "Pelvis",
        "Rumpf": "Chest",
        "Kopf": "Head",
        "Schwanz": "TailBase",
        "Schwanzspitze": "TailTip",
    }
    for label, sign in [("L", 1), ("R", -1)]:
        suffix = "." + label
        for de, en in [
            ("Oberarm", "UpperArm"),
            ("Unterarm", "Forearm"),
            ("Pfote", "Hand"),
            ("Oberschenkel", "Thigh"),
            ("Unterschenkel", "Shin"),
            ("Fuss", "Foot"),
        ]:
            binding[de + suffix] = en + suffix

        def attach(name, parent, pivot, share, source_name):
            nonlocal influences
            parent_id = dn[parent]
            idx = len(dst.nodes)
            dn[name] = idx
            loc = np.linalg.solve(dw[parent_id], np.r_[pivot, 1])[:3]
            dst.nodes.append({"name": name, "translation": loc.tolist()})
            dst.nodes[parent_id].setdefault("children", []).append(idx)
            j = joints.index(parent_id)
            added = influences[:, j] * share
            influences[:, j] -= added
            influences = np.column_stack((influences, added))
            joints.append(idx)
            binding[name] = source_name

        # The target has a rounded paw with three visible digit lobes. Use
        # its own distal surface and keep wrist and palm weighted together.
        palm = influences[:, joints.index(dn["Pfote" + suffix])] > 0.45
        distal = pos[palm & (pos[:, 1] < 0.55)]
        center = distal.mean(axis=0)
        axis = np.linalg.svd((distal - center)[:, [0, 2]], full_matrices=False)[2][0]
        if axis[0] * sign < 0:
            axis = -axis
        projected = (pos - center)[:, [0, 2]] @ axis
        cuts = np.quantile(projected[palm & (pos[:, 1] < 0.55)], [1 / 3, 2 / 3])
        digits = np.searchsorted(cuts, projected)
        for digit, source_idx in enumerate(
            ([56, 60, 64] if sign > 0 else [40, 44, 48])
        ):
            select = palm & (digits == digit) & (pos[:, 1] < 0.57)
            pivot = pos[select].mean(axis=0)
            pivot[1] = 0.555
            attach(
                "Finger" + str(digit + 1) + suffix,
                "Pfote" + suffix,
                pivot,
                (digits == digit) * np.clip((0.57 - pos[:, 1]) / 0.095, 0, 0.8),
                "Finger_" + f"{source_idx:03}",
            )
        attach(
            "Ohr" + suffix,
            "Kopf",
            [sign * 0.29, 1.76, -0.07],
            np.clip((pos[:, 1] - 1.74) / 0.17, 0, 1) * (pos[:, 0] * sign > 0),
            "Ear" + suffix,
        )
        foot = influences[:, joints.index(dn["Fuss" + suffix])] > 0.55
        q = np.quantile(pos[foot, 2], 0.55)
        attach(
            "Zehen" + suffix,
            "Fuss" + suffix,
            [sign * 0.185, 0.08, q],
            np.clip((pos[:, 2] - q) / 0.09, 0, 1),
            "Toe" + suffix,
        )
    dl = dst.transforms()
    dp = dst.parents()
    dw = world(dl, dp)
    dn = {n["name"]: i for i, n in enumerate(dst.nodes)}
    mapping = {dn[de]: sn[en] for de, en in binding.items()}
    ibm = np.linalg.inv(dw[joints])
    skin["inverseBindMatrices"] = dst.add(
        ibm.transpose(0, 2, 1).reshape(-1, 16), "MAT4"
    )
    order = np.argsort(-influences, axis=1)[:, :4]
    w = np.take_along_axis(influences, order, axis=1)
    w /= w.sum(axis=1, keepdims=True)
    attrs["JOINTS_0"] = dst.add(order, "VEC4", 5123)
    attrs["WEIGHTS_0"] = dst.add(w, "VEC4")
    v = np.array(json.loads(Path(mobile).read_text())["positions"])
    distance, lookup = cKDTree(pos).query(v)
    assert distance.max() < 0.00002
    wb = np.rint(w[lookup] * 255).astype(int)
    wb[:, 0] += 255 - wb.sum(axis=1)
    assert np.all((wb >= 0) & (wb <= 255))
    data = bytearray(order[lookup].astype("u1").tobytes() + wb.astype("u1").tobytes())
    info = {
        "vertices": len(v),
        "joints": len(joints),
        "clips": {},
        "weightsOffset": len(v) * 4,
    }
    ih = sn["Pelvis"]
    hip = dn["Becken"]
    scale = np.linalg.norm(dw[hip, :3, 3] - dw[dn["Kopf"], :3, 3]) / np.linalg.norm(
        sw[ih, :3, 3] - sw[sn["Head"], :3, 3]
    )
    for anim in src.doc["animations"]:
        name = anim["name"]
        if not name.startswith("tutor_"):
            continue
        channels = []
        end = 0.0
        for ch in anim["channels"]:
            prop = ch["target"]["path"]
            if prop not in ("rotation", "translation"):
                continue
            sampler = anim["samplers"][ch["sampler"]]
            ts = src.array(sampler["input"]).ravel()
            values = src.array(sampler["output"])
            end = max(end, float(ts[-1]))
            channels.append((ch["target"]["node"], prop, ts, values))
        times = np.linspace(0, end, round(end * 15) + 1)
        rots = {idx: [] for idx in joints}
        translations = []
        offset = len(data)
        foot_anchors = {}
        for t in times:
            local = sl.copy()
            for node, prop, ts, vals in channels:
                k = max(0, min(len(ts) - 2, np.searchsorted(ts, t, side="right") - 1))
                nk = min(k + 1, len(ts) - 1)
                f = np.clip((t - ts[k]) / (ts[nk] - ts[k]), 0, 1) if nk != k else 0
                a, b = vals[k], vals[nk]
                if prop == "translation":
                    local[node, :3, 3] = a * (1 - f) + b * f
                else:
                    if np.dot(a, b) < 0:
                        b = -b
                    local[node, :3, :3] = Rotation.from_quat(
                        a * (1 - f) + b * f
                    ).as_matrix()
            pose = world(local, sp)
            target = dl.copy()
            mats = {}

            def solve(i):
                if i in mats:
                    return mats[i]
                parent = solve(dp[i]) if i in dp else np.eye(4)
                if i in mapping:
                    j = mapping[i]
                    delta = rotation(pose[j]) @ rotation(sw[j]).T
                    target[i, :3, :3] = rotation(parent).T @ delta @ rotation(dw[i])
                    if i == hip:
                        target[i, :3, 3] += (
                            rotation(parent).T @ (pose[j, :3, 3] - sw[j, :3, 3]) * scale
                        )
                mats[i] = parent @ target[i]
                return mats[i]

            for i in joints:
                solve(i)
            if name == "tutor_bend_pickup":
                # The two characters have different leg lengths. Preserve
                # each planted ankle while using the sampled knee as pole.
                for side in [".L", ".R"]:
                    thigh, shin, foot = (
                        dn[part + side]
                        for part in ("Oberschenkel", "Unterschenkel", "Fuss")
                    )
                    a, b, c = (mats[i][:3, 3] for i in (thigh, shin, foot))
                    anchor = foot_anchors.setdefault(foot, c.copy())
                    upper, lower = np.linalg.norm(b - a), np.linalg.norm(c - b)
                    ray = anchor - a
                    axis = ray / max(np.linalg.norm(ray), 1e-8)
                    d = np.clip(
                        np.linalg.norm(ray),
                        abs(upper - lower) + 1e-8,
                        upper + lower - 1e-8,
                    )
                    depth = (upper * upper + d * d - lower * lower) / (2 * d)
                    pole = b - a - axis * np.dot(b - a, axis)
                    if np.linalg.norm(pole) < 1e-6:
                        pole = np.array([0.0, 0.0, 1.0]) - axis * axis[2]
                    knee = (
                        a
                        + axis * depth
                        + pole
                        / max(np.linalg.norm(pole), 1e-8)
                        * np.sqrt(max(0, upper * upper - depth * depth))
                    )
                    foot_rotation = rotation(mats[foot])

                    def aim(bone, child, goal):
                        parent = mats[dp[bone]]
                        origin = mats[bone][:3, 3]
                        orig = mats[child][:3, 3] - origin
                        dest = goal - origin
                        adjustment, _ = Rotation.align_vectors(
                            [dest / np.linalg.norm(dest)], [orig / np.linalg.norm(orig)]
                        )
                        target[bone, :3, :3] = (
                            rotation(parent).T
                            @ adjustment.as_matrix()
                            @ rotation(mats[bone])
                        )
                        mats[bone] = parent @ target[bone]
                        mats[child] = mats[bone] @ target[child]

                    aim(thigh, shin, knee)
                    mats[foot] = mats[shin] @ target[foot]
                    aim(shin, foot, anchor)
                    target[foot, :3, :3] = rotation(mats[shin]).T @ foot_rotation
                    mats[foot] = mats[shin] @ target[foot]
                    toe = dn["Zehen" + side]
                    mats[toe] = mats[foot] @ target[toe]
            for i in joints:
                q = Rotation.from_matrix(target[i, :3, :3]).as_quat()
                if rots[i] and np.dot(rots[i][-1], q) < 0:
                    q = -q
                rots[i].append(q)
            translations.append(target[hip, :3, 3].copy())
            matrices = np.stack([mats[i] for i in joints]) @ ibm
            data.extend(matrices[:, :3, :].astype("<f4").tobytes())
        info["clips"][name] = {
            "offset": offset,
            "frames": len(times),
            "seconds": round(end, 5),
            "loop": name in {"tutor_rest", "tutor_walk_in_place", "tutor_jog_in_place"},
        }
        time_acc = dst.add(times, "SCALAR", bounds=True)
        a = {"name": name, "samplers": [], "channels": []}

        def channel(i, prop, values, kind):
            a["channels"].append(
                {"sampler": len(a["samplers"]), "target": {"node": i, "path": prop}}
            )
            a["samplers"].append(
                {
                    "input": time_acc,
                    "output": dst.add(values, kind),
                    "interpolation": "LINEAR",
                }
            )

        for i in joints:
            channel(i, "rotation", rots[i], "VEC4")
        channel(hip, "translation", translations, "VEC3")
        dst.doc["animations"].append(a)
    assert len(info["clips"]) == 13
    dst.save(folder / "Baby-LUMO-Lerncoach.glb")
    (folder / "motion.bin").write_bytes(data)
    (folder / "motion.json").write_text(json.dumps(info, indent=2) + "\n")
    print(len(v), len(joints), len(info["clips"]), len(data), flush=True)


if __name__ == "__main__":
    convert(*map(Path, sys.argv[1:]))
