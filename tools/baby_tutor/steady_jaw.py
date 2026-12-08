"""Löst Baby-Lumos Unterkiefer, Unterlippe und untere Wangen von den Armen.

`steady_face.py` hat die Armkette aus dem Gesicht genommen, aber nur oberhalb
einer waagrechten Naht bei y = 1,19. Kinn, Unterlippe und die unteren Wangen
reichen vorne bis y = 1,148 hinunter. Dort blieb Meshys Mischung erhalten:
alle 132 Unterlippenpunkte und 114 untere Kopfpunkte hingen weiter mit bis
zu 70 % an LeftShoulder/LeftArm bzw. RightShoulder/RightArm. Beim Nicken
(`tafel_yes`, im Anruf beim Zuhören und Loben) bleiben die Schultern zurück,
während der Kopf nickt: die Wangen werden bis 0,142 Einheiten unter die
Kopfbewegung gezogen. Breiten- und Augenmessung von `test_steady_face.py`
erfassen dieses senkrechte Ziehen nicht.

Dieser Lauf
  Gesicht   (head, Lippen, Augen) verliert jeden Anteil der Armkette.
  Kragen    Rumpfpunkte, die schon an Kopf oder Hals hängen, dürfen zwischen
            y = 1,08 und 1,18 weich auslaufend immer weniger Armanteil tragen, damit an der
            Kinnunterseite keine neue Kante entsteht.
Was wegfällt, geht im bisherigen Verhältnis an Kopf und Hals des Punkts
(ohne beide an den Kopf). Hals- und Kopfanteile, Arme, Beine, Schweif und
alle Bewegungsbilder bleiben unverändert. Kein neues Modell.

Aufruf:
  python steady_jaw.py           assets/baby_tutor/meshy_motion.bin korrigieren
  python steady_jaw.py --check   nur prüfen (Rückgabewert 1, wenn Korrektur fehlt)
Benötigt nur die Standardbibliothek. Ein weiterer Lauf ändert nichts.
"""

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from steady_face import ARM_CHAIN, ASSETS, FACE, HEAD, rig_names  # noqa: E402

NECK = "neck"
COLLAR_LOW, COLLAR_HIGH = 1.08, 1.18


def collar_limit(y):
    """Erlaubter Armanteil (0..255) eines Kragenpunkts auf Höhe y."""
    t = min(max((y - COLLAR_LOW) / (COLLAR_HIGH - COLLAR_LOW), 0.0), 1.0)
    return int(255 * (1 - t * t * (3 - 2 * t)))


def steady_jaw(table, mesh, names):
    """`table`: Gelenke, dann Gewichte je Punkt. Gibt die Zahl geänderter Punkte zurück."""
    count = len(mesh["positions"])
    head, neck = names.index(HEAD), names.index(NECK)
    arms = {
        i for i, name in enumerate(names)
        if any(name == side + part for side in ("Left", "Right") for part in ARM_CHAIN)
    }
    if len(arms) != 8:
        raise SystemExit("Armkette im Skelett nicht eindeutig gefunden")
    changed = 0
    for i, (point, group) in enumerate(zip(mesh["positions"], mesh["groups"])):
        slots = range(4 * i, 4 * i + 4)
        share = {}
        for k in slots:
            if table[4 * count + k]:
                share[table[k]] = share.get(table[k], 0) + table[4 * count + k]
        arm_total = sum(w for j, w in share.items() if j in arms)
        if not arm_total:
            continue
        h, n = share.get(head, 0), share.get(neck, 0)
        if group in FACE:
            allowed = 0
        elif h or n:
            allowed = collar_limit(point[1])
        else:
            continue
        if arm_total <= allowed:
            continue
        take = {j: w - w * allowed // arm_total for j, w in share.items() if j in arms}
        moved = sum(take.values())
        if not moved:
            continue
        for j, w in take.items():
            share[j] -= w
        to_head = moved if not (h or n) else int(moved * h / (h + n) + 0.5)
        share[head] = h + to_head
        if moved - to_head:
            share[neck] = n + moved - to_head
        share = {j: w for j, w in share.items() if w}
        while len(share) > 4:  # vier Plätze je Punkt; kleinster Armrest geht an den Kopf
            j = min((j for j in share if j in arms), key=share.get)
            share[head] += share.pop(j)
        assert sum(share.values()) == 255
        for k, (j, w) in zip(slots, sorted(share.items(), key=lambda e: -e[1]) + [(0, 0)] * 4):
            table[k], table[4 * count + k] = j, w
        changed += 1
    return changed


def main(check=False):
    mesh = json.loads((ASSETS / "mesh.json").read_text())
    info = json.loads((ASSETS / "meshy_motion.json").read_text())
    path = ASSETS / "meshy_motion.bin"
    data = bytearray(path.read_bytes())
    if info["vertices"] != len(mesh["positions"]) or info["weightsOffset"] != 4 * info["vertices"]:
        raise SystemExit("Hauttabelle und Netz passen nicht zusammen")
    changed = steady_jaw(data, mesh, rig_names())
    if not changed:
        print("Kinn und Wangen: bereits von der Armkette gelöst, nichts geändert")
        return 0
    if check:
        print(f"Kinn und Wangen: {changed} Punkte hängen noch an der Armkette")
        return 1
    path.write_bytes(data)
    print(f"Kinn und Wangen: {changed} Punkte von der Armkette gelöst")
    return 0


if __name__ == "__main__":
    sys.exit(main(check="--check" in sys.argv[1:]))
