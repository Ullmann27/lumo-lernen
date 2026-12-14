"""Hält Baby-Lumos Gesicht in Form, wenn er die Arme hebt.

Meshys Auto-Rigging hat Schulter- und Armknochen bis in das Gesicht gewichtet:
2.193 der 2.735 Kopfpunkte (Wangen, Lippen, sogar die Augen) hingen mit bis zu
70 % an LeftShoulder/LeftArm bzw. RightShoulder/RightArm. Hob Lumo die Arme
(`tafel_hop`, `tafel_think`, `tafel_wave`, `tafel_yes`), zog das die Wangen
hoch und die Augen zusammen: Wangenbreite bis −24,8 %, Augenabstand bis −13 %.

Dieser Lauf begrenzt den Anteil der Armkette an Kopfpunkten. Direkt an der
Naht zum Rumpf (y = 1,19) bleibt Meshys Mischung, damit Kopf und Schultern
verbunden bleiben. Darüber sinkt der erlaubte Armanteil weich auf null; was
wegfällt, bekommt der Kopfknochen. Rumpf, Arme, Beine, Schweif und alle
Bewegungsbilder bleiben Byte für Byte unverändert.

Aufruf:
  python steady_face.py           assets/baby_tutor/meshy_motion.bin korrigieren
  python steady_face.py --check   nur prüfen (Rückgabewert 1, wenn Korrektur fehlt)
Benötigt nur die Standardbibliothek. Ist das Gesicht schon gelöst, ändert ein
weiterer Lauf nichts.
"""

import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets/baby_tutor"
RIG = ROOT / "tools/baby_tutor/media/meshy/Baby-LUMO-MeshyRig.glb"
FACE = {"head", "eyeL", "eyeR", "pupilL", "pupilR", "lipUpper", "lipLower"}
HEAD = "Head"
ARM_CHAIN = ("Shoulder", "Arm", "ForeArm", "Hand")
SEAM_Y = 1.19  # Oberkante des Rumpfs, Unterkante des Kopfs
BAND = 0.06  # darüber läuft der Armanteil weich aus


def arm_limit(y):
    """Erlaubter Anteil der Armkette (0..255) für einen Kopfpunkt auf Höhe y."""
    t = min(max((y - SEAM_Y) / BAND, 0.0), 1.0)
    return int(255 * (1 - t * t * (3 - 2 * t)))


def steady_face(table, mesh, names):
    """Löst Kopfpunkte von der Armkette. `table`: Gelenke, dann Gewichte je Punkt.

    Gibt die Zahl der geänderten Punkte zurück.
    """
    count = len(mesh["positions"])
    head = names.index(HEAD)
    arms = {
        i for i, name in enumerate(names)
        if any(name == side + part for side in ("Left", "Right") for part in ARM_CHAIN)
    }
    if len(arms) != 8:
        raise SystemExit("Armkette im Skelett nicht eindeutig gefunden")
    changed = 0
    for i, (point, group) in enumerate(zip(mesh["positions"], mesh["groups"])):
        if group not in FACE:
            continue
        slots = range(4 * i, 4 * i + 4)
        share = {}
        for k in slots:
            if table[4 * count + k]:
                share[table[k]] = share.get(table[k], 0) + table[4 * count + k]
        total = sum(w for j, w in share.items() if j in arms)
        allowed = arm_limit(point[1])
        if total <= allowed:
            continue
        for j in [j for j in share if j in arms]:
            share[j] = share[j] * allowed // total
        share = {j: w for j, w in share.items() if w and j != head}
        while len(share) > 3:  # vier Plätze je Punkt, einer gehört dem Kopf
            del share[min((j for j in share if j in arms), key=share.get)]
        share[head] = 255 - sum(share.values())
        for k, (j, w) in zip(slots, list(share.items()) + [(0, 0)] * 4):
            table[k], table[4 * count + k] = j, w
        changed += 1
    return changed


def rig_names():
    data = RIG.read_bytes()
    doc = json.loads(data[20 : 20 + struct.unpack("<I", data[12:16])[0]])
    return [doc["nodes"][j]["name"] for j in doc["skins"][0]["joints"]]


def main(check=False):
    mesh = json.loads((ASSETS / "mesh.json").read_text())
    info = json.loads((ASSETS / "meshy_motion.json").read_text())
    path = ASSETS / "meshy_motion.bin"
    data = bytearray(path.read_bytes())
    if info["vertices"] != len(mesh["positions"]) or info["weightsOffset"] != 4 * info["vertices"]:
        raise SystemExit("Hauttabelle und Netz passen nicht zusammen")
    changed = steady_face(data, mesh, rig_names())
    if not changed:
        print("Gesicht: bereits von der Armkette gelöst, nichts geändert")
        return 0
    if check:
        print(f"Gesicht: {changed} Kopfpunkte hängen noch an der Armkette")
        return 1
    path.write_bytes(data)
    print(f"Gesicht: {changed} Kopfpunkte von der Armkette gelöst")
    return 0


if __name__ == "__main__":
    sys.exit(main(check="--check" in sys.argv[1:]))
