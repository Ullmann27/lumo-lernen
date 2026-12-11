"""Trennt Baby-Lumos Arme von Flanke und Hüfte.

In der Ruhehaltung hängen die Pfoten neben der Hüfte. Meshys Auto-Rigging hat
deshalb Unterarm und Hand in die Hoodie-Flanke gewichtet (612 Rumpfpunkte, bis
84 %) und umgekehrt Hüfte und Oberschenkel in Ärmel und Pfoten (791 Punkte,
bis 55 %). Hob Lumo die Arme, wanderte die Flanke mit nach oben und ein Teil
des Ärmels blieb an der Hüfte hängen.

Rumpf und Ärmel sind im Netz getrennte Flächen. Dieser Lauf ordnet sie auch
in der Haut getrennt zu:

  Rumpf   verliert jeden Anteil von Unterarm und Hand. Der Oberarm darf nur
          an der Achsel mitziehen; sein Anteil läuft von y = 0,95 bis 0,85
          weich aus.
  Ärmel   und Pfoten verlieren jeden Anteil von Hüfte, Beinen und Füßen.

Was wegfällt, verteilt sich im bisherigen Verhältnis auf die übrigen Knochen
des Punkts. Kopf, Bewegungsbilder und alle anderen Gewichte bleiben Byte für
Byte unverändert.

Aufruf:
  python free_arms.py           assets/baby_tutor/meshy_motion.bin korrigieren
  python free_arms.py --check   nur prüfen (Rückgabewert 1, wenn Korrektur fehlt)
Benötigt nur die Standardbibliothek. Ein weiterer Lauf ändert nichts.
"""

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from steady_face import ASSETS, rig_names  # noqa: E402

TRUNK = "body"
SLEEVES = {"armL", "armR", "pawL", "pawR"}
LOWER_ARM = ("ForeArm", "Hand")
UPPER_ARM = "Arm"
LEGS = ("UpLeg", "Leg", "Foot", "ToeBase")
ARMPIT_Y, FLANK_Y = 0.95, 0.85  # dazwischen läuft der Oberarm am Rumpf aus
FALLBACK = "Spine02"


def upper_arm_limit(y):
    """Erlaubter Anteil des Oberarms (0..255) für einen Rumpfpunkt auf Höhe y."""
    t = min(max((y - FLANK_Y) / (ARMPIT_Y - FLANK_Y), 0.0), 1.0)
    return int(255 * t * t * (3 - 2 * t))


def free_arms(table, mesh, names):
    """Trennt Rumpf und Ärmel. `table`: Gelenke, dann Gewichte je Punkt.

    Gibt (geänderte Rumpfpunkte, geänderte Ärmelpunkte) zurück.
    """
    count = len(mesh["positions"])
    sides = ("Left", "Right")
    lower_arm = {names.index(s + p) for s in sides for p in LOWER_ARM}
    upper_arm = {names.index(s + UPPER_ARM) for s in sides}
    legs = {names.index(s + p) for s in sides for p in LEGS} | {names.index("Hips")}
    fallback = names.index(FALLBACK)
    changed = [0, 0]
    for i, (point, group) in enumerate(zip(mesh["positions"], mesh["groups"])):
        if group != TRUNK and group not in SLEEVES:
            continue
        slots = range(4 * i, 4 * i + 4)
        share = {}
        for k in slots:
            if table[4 * count + k]:
                share[table[k]] = share.get(table[k], 0) + table[4 * count + k]
        banned = lower_arm if group == TRUNK else legs
        kept = {j: w for j, w in share.items() if j not in banned}
        arm = {j: w for j, w in kept.items() if j in upper_arm} if group == TRUNK else {}
        rest = {j: w for j, w in kept.items() if j not in arm}
        allowed = upper_arm_limit(point[1])
        capped = sum(arm.values()) * 255 > allowed * sum(kept.values())
        if kept == share and not capped:
            continue
        if capped:
            total = sum(arm.values())
            arm = {j: w * allowed // total for j, w in arm.items()}
        if not rest and (capped or not arm):
            rest = {fallback: 1}
        # Im bisherigen Verhältnis auf 255 auffüllen; der Rest geht an den stärksten Knochen.
        room = 255 - sum(arm.values()) if capped else 255
        scaled = rest if capped else {**arm, **rest}
        total = sum(scaled.values())
        scaled = {j: w * room // total for j, w in scaled.items()}
        scaled[max(scaled, key=scaled.get)] += room - sum(scaled.values())
        kept = {j: w for j, w in {**(arm if capped else {}), **scaled}.items() if w}
        for k, (j, w) in zip(slots, list(kept.items()) + [(0, 0)] * 4):
            table[k], table[4 * count + k] = j, w
        changed[group != TRUNK] += 1
    return tuple(changed)


def main(check=False):
    mesh = json.loads((ASSETS / "mesh.json").read_text())
    info = json.loads((ASSETS / "meshy_motion.json").read_text())
    path = ASSETS / "meshy_motion.bin"
    data = bytearray(path.read_bytes())
    if info["vertices"] != len(mesh["positions"]) or info["weightsOffset"] != 4 * info["vertices"]:
        raise SystemExit("Hauttabelle und Netz passen nicht zusammen")
    trunk, sleeves = free_arms(data, mesh, rig_names())
    if not trunk + sleeves:
        print("Arme: bereits von Flanke und Hüfte getrennt, nichts geändert")
        return 0
    if check:
        print(f"Arme: {trunk} Rumpfpunkte und {sleeves} Ärmelpunkte hängen noch zusammen")
        return 1
    path.write_bytes(data)
    print(f"Arme: {trunk} Rumpfpunkte und {sleeves} Ärmelpunkte getrennt")
    return 0


if __name__ == "__main__":
    sys.exit(main(check="--check" in sys.argv[1:]))
