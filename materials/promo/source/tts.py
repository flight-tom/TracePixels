"""用 Kokoro-82M（Apache-2.0）產生旁白。用法：tts.py <kokoro-v1.0.onnx> <voices-v1.0.bin> [語速]"""
import json, sys
from pathlib import Path
import numpy as np, soundfile as sf
from kokoro_onnx import Kokoro
here = Path(__file__).parent
k = Kokoro(sys.argv[1], sys.argv[2]); speed = float(sys.argv[3]) if len(sys.argv) > 3 else 1.06
(here / "voice").mkdir(exist_ok=True)
for n, line in enumerate(json.loads((here / "lines.json").read_text()), 1):
    a, sr = k.create(line.get("say", line["text"]), voice="af_heart", speed=speed, lang="en-us")
    loud = np.flatnonzero(np.abs(a) > .004); a = a[max(0, loud[0] - int(.02 * sr)):loud[-1] + int(.08 * sr)]
    sf.write(here / f"voice/{n}.wav", a, sr); print(n, round(len(a) / sr, 2), line["text"])
