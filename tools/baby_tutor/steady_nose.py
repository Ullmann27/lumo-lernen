"""Hält Baby-Lumos Nase bei allen Mundformen ruhig.

Die Mundformen A, E, O, M, F und smile verschoben bisher auch die Punkte der
Nase: bei „A“ wurde sie flach, bei „M“ und „F“ lang. Die Nase ist der dunkle,
zusammenhängende Fleck an der Schnauzenspitze. Ihre Punkte bewegen sich nach
diesem Lauf bei Mundformen nicht mehr, ebenso ihr unmittelbarer Rand (die
dunkle Textur reicht bis dorthin). Zwei weitere Ringe laufen weich aus, damit
keine Kante entsteht. Kopfbewegungen (nod, turn, breathe) bleiben
unverändert, weil sie die Nase als Ganzes mitnehmen.

Aufruf: python steady_nose.py assets/baby_tutor/mesh.json assets/baby_tutor/albedo.webp
Benötigt numpy und Pillow. Ist die Nase schon ruhig, ändert ein weiterer Lauf
nichts.
"""

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

MOUTH = ("A", "E", "O", "M", "F", "smile")
RINGS = (0.0, 0.0, 0.4, 0.75)  # Nase, ihr Rand, dann zwei Ringe Auslauf
DARK = 90.0


def nose_falloff(mesh, texture):
    """Faktor je Punkt: 0 an der Nase, 1 außerhalb des Auslaufs."""
    pos = np.array(mesh["positions"])
    uv = np.array(mesh["uvs"])
    tri = np.array(mesh["triangles"])[:, :3]
    image = np.asarray(Image.open(texture).convert("RGB")).astype(float)
    height, width = image.shape[:2]
    px = np.clip((uv[:, 0] * width).astype(int), 0, width - 1)
    py = np.clip((uv[:, 1] * height).astype(int), 0, height - 1)
    luma = image[py, px] @ np.array([0.299, 0.587, 0.114])
    # Punkte an Texturnähten liegen doppelt vor; sie gehören zusammen.
    _, weld = np.unique(np.round(pos, 4), axis=0, return_inverse=True)
    count = weld.max() + 1
    dark = np.full(count, 999.0)
    np.minimum.at(dark, weld, luma)
    place = np.zeros((count, 3))
    place[weld] = pos
    near = [set() for _ in range(count)]
    for a, b, c in weld[tri]:
        near[a] |= {b, c}
        near[b] |= {a, c}
        near[c] |= {a, b}
    head = (pos[:, 1] > 1.2) & (pos[:, 1] < 1.5)
    tip = weld[np.argmax(np.where(head, pos[:, 2], -9.0))]
    nose, todo = {tip}, [tip]
    while todo:
        for other in near[todo.pop()]:
            if other not in nose and dark[other] < DARK and place[other][2] > 0.45:
                nose.add(other)
                todo.append(other)
    if not 12 <= len(nose) <= 60:
        raise SystemExit(f"Nase nicht eindeutig gefunden ({len(nose)} Punkte)")
    factor = np.ones(count)
    ring, seen = nose, set(nose)
    for value in RINGS:
        for point in ring:
            factor[point] = value
        ring = {o for p in ring for o in near[p]} - seen
        seen |= ring
    return factor[weld], len(nose)


def main(mesh_path, texture_path):
    path = Path(mesh_path)
    mesh = json.loads(path.read_text())
    factor, size = nose_falloff(mesh, texture_path)
    if not any(factor[e[0]] == 0.0 for name in MOUTH for e in mesh["morphs"][name]):
        print(f"Nase: {size} Punkte, bereits ruhig, nichts geändert")
        return
    changed = 0
    for name in MOUTH:
        kept = []
        for index, dx, dy, dz in mesh["morphs"][name]:
            f = factor[index]
            if f < 1.0:
                changed += 1
            if f == 0.0:
                continue
            kept.append([index, round(dx * f, 5), round(dy * f, 5), round(dz * f, 5)])
        mesh["morphs"][name] = kept
    path.write_text(json.dumps(mesh, separators=(",", ":"), ensure_ascii=False))
    print(f"Nase: {size} Punkte, {changed} Verschiebungen beruhigt")


if __name__ == "__main__":
    main(*sys.argv[1:3])
