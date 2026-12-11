"""Makes Resources/church-bell.m4a: one toll of a church bell."""
import math, random, struct, subprocess, tempfile, wave
from pathlib import Path

RATE, SECONDS, STRIKE = 44100, 4.0, 262.0
# (pitch compared to the strike note, loudness, seconds to fade). The 1.19 is what makes it sound like a church bell.
PARTIALS = [(0.5, .55, 3.2), (1, .80, 2.2), (1.19, .70, 1.8), (1.5, .35, 1.2), (2, 1.0, 1.4), (2.51, .35, .8),
            (2.66, .30, .7), (3.01, .40, .6), (4.17, .28, .4), (5.43, .18, .25), (6.8, .10, .15)]

rng = random.Random(1)
voices = []
for ratio, loud, fade in PARTIALS:
    # Two nearly identical tones per partial give the bell its slow wobble.
    for detune in (-.0009, .0009):
        voices.append((2 * math.pi * STRIKE * ratio * (1 + detune) / RATE, loud / 2, fade * RATE, rng.uniform(0, 6.28)))

total = int(RATE * SECONDS)
out = []
for n in range(total):
    s = sum(a * math.exp(-n / f) * math.sin(w * n + p) for w, a, f, p in voices)
    s += .5 * rng.uniform(-1, 1) * math.exp(-n / (.006 * RATE))   # the clapper hitting
    s *= min(1, n / (.001 * RATE)) * min(1, (total - n) / (.8 * RATE))
    out.append(s)

peak = max(map(abs, out))
bell = Path(__file__).parent / "Resources" / "church-bell.m4a"
path = Path(tempfile.mkdtemp()) / "bell.wav"
with wave.open(str(path), "wb") as f:
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
    f.writeframes(b"".join(struct.pack("<h", int(s / peak * 29500)) for s in out))
subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "64000", path, bell], check=True)
path.unlink()
path.parent.rmdir()
