"""Generate LUMO's soft menu loop. No third-party samples or instruments."""
from pathlib import Path
import math
import subprocess
import tempfile
import wave

import numpy as np

RATE = 44100
BEAT = 60.0 / 72
BARS = 12
COUNT = round(RATE * BARS * 4 * BEAT)
CHORDS = [(48, 55, 62, 64), (45, 52, 59, 60), (41, 48, 55, 57),
          (43, 50, 57, 59), (48, 55, 62, 64), (45, 52, 59, 60),
          (41, 48, 55, 57), (43, 50, 57, 59), (52, 55, 60, 67),
          (45, 52, 59, 60), (41, 48, 55, 57), (43, 50, 55, 62)]
MELODY = [(0.5, 72), (2.5, 76), (5, 74), (6.5, 72), (9, 69),
          (11, 72), (13, 74), (15, 71), (17, 72), (18.5, 76),
          (21, 74), (23, 72), (25, 77), (26.5, 76), (29, 74),
          (31, 71), (33, 72), (35, 67), (37, 69), (39, 72),
          (41, 69), (43, 72), (45, 74), (47, 71)]


def tone(midi: int, duration: float, pad: bool) -> np.ndarray:
    t = np.arange(round(duration * RATE)) / RATE
    pitch = 440 * 2 ** ((midi - 69) / 12)
    phase = 2 * math.pi * pitch * t
    if pad:
        envelope = np.minimum(t / 0.75, 1) * np.minimum((duration - t) / 0.9, 1)
        return envelope * (np.sin(phase) + 0.13 * np.sin(2.004 * phase)) * 0.8
    envelope = (1 - np.exp(-t / 0.045)) * np.exp(-t / 0.58)
    envelope *= np.minimum((duration - t) / 0.15, 1)
    return envelope * (np.sin(phase) + 0.21 * np.sin(2 * phase)
                       + 0.06 * np.sin(3.007 * phase))


def make() -> np.ndarray:
    samples = np.zeros((COUNT, 2))
    def place(beat: float, midi: int, duration: float, gain: float, pan: float, pad=False) -> None:
        note = tone(midi, duration, pad)
        slots = (round(beat * BEAT * RATE) + np.arange(len(note))) % COUNT
        gains = np.array([math.cos(pan * math.pi / 2), math.sin(pan * math.pi / 2)])
        samples[slots] += gain * note[:, None] * gains

    for idx, chord in enumerate(CHORDS):
        for number, midi in enumerate(chord):
            place(idx * 4 - 0.35, midi, BEAT * 4.7,
                  0.069 if number == 0 else 0.027, [0.5, 0.34, 0.66, 0.52][number], True)
        place(idx * 4 + 0.1, chord[1] + 12, 1.5, 0.033, 0.60)
        place(idx * 4 + 2.85, chord[2], 1.5, 0.026, 0.38)
    for idx, (beat, midi) in enumerate(MELODY):
        place(beat, midi, 1.9, 0.14 if idx % 3 == 0 else 0.10,
              0.44 if idx % 2 else 0.56)
    dry = samples.copy()
    samples[:, 0] += 0.14 * np.roll(dry[:, 1], round(0.103 * RATE))
    samples[:, 1] += 0.14 * np.roll(dry[:, 0], round(0.156 * RATE))
    samples *= 0.39 / np.max(np.abs(samples))
    return np.round(samples * 32767).astype('<i2')


def main() -> None:
    output = Path(__file__).resolve().parents[2] / "assets/audio/music/lumo_menu_sanfte_reise.m4a"
    with tempfile.TemporaryDirectory() as temp:
        path = Path(temp) / "loop.wav"
        with wave.open(str(path), "wb") as stream:
            stream.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
            stream.writeframes(make().tobytes())
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
                        "-i", str(path), "-c:a", "aac", "-b:a", "96k",
                        "-movflags", "+faststart", str(output)], check=True)


if __name__ == "__main__":
    main()
