"""旁白去頭尾靜音並統一音量，排出每一句的起訖（對齊 0.25 秒的節拍），再用 Whisper 取得逐字時間。
輸出 build/timing.json 與 build/voice.wav（48 kHz）。用法：timing.py"""
import io, json, math, re, subprocess
from pathlib import Path
import numpy as np, soundfile as sf
from faster_whisper import WhisperModel
R = 48000; here = Path(__file__).parent; out = here / "build"; out.mkdir(exist_ok=True)
lines = json.loads((here / "lines.json").read_text()); model = WhisperModel("small.en", device="cpu", compute_type="int8", cpu_threads=4)
extra = {1: .5, 5: .25}; t = 0; items = []; track = np.zeros(R * 40)
for i, line in enumerate(lines):
    f = here / f"voice/{i+1}.wav"; x, _ = sf.read(io.BytesIO(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ar", str(R), "-f", "wav", "-"], capture_output=True, check=True).stdout)); x = x * .12 / np.sqrt((x[np.abs(x) > .01] ** 2).mean())
    start = t + (.3 if i == 0 else .12); n = len(x) / R
    end = math.ceil((start + n + .06) * 4) / 4 + extra.get(i, 0)
    if i == len(lines) - 1: end = math.ceil((start + n + 1.5) * 2) / 2
    a = int(start * R); track[a:a + len(x)] += x
    said = [w for s in model.transcribe(str(f), word_timestamps=True, initial_prompt="Trace Pixels, GitHub, Mac.")[0] for w in s.words]
    items.append(dict(text=line["text"], scene=t, start=round(start, 3), len=round(n, 3), end=end,
                      words=[[re.sub(r"[^a-z0-9']", "", w.word.lower()), round(start + w.start, 3)] for w in said])); t = end
    print(f"{items[-1]['scene']:6.2f} {n:5.2f}  聽寫：{''.join(w.word for w in said).strip()}")
# 字幕：一個句子一條，起點取自該句第一個字
caps = []
for line, it in zip(lines, items):
    said, shown, k = re.split(r"(?<=\.) ", line.get("say", line["text"])), re.split(r"(?<=\.) ", line["text"]), 0
    for a, b in zip(said, shown):
        caps.append(dict(text=b, start=it["words"][k][1] if k else it["start"])); k += len(a.split())
    assert abs(k - len(it["words"])) <= 1, (line, it["words"])  # 「Git Hub」可能聽成一個字
for a, b in zip(caps, caps[1:] + [dict(start=t)]): a["end"] = round(b["start"] - .04, 3)
stamp = lambda s: f"{int(s//3600):02}:{int(s//60%60):02}:{int(s%60):02},{round(s%1*1000)%1000:03}"
(out / "tracepixels-promo.en.srt").write_text("".join(f"{n}\n{stamp(c['start'])} --> {stamp(c['end'])}\n{c['text']}\n\n" for n, c in enumerate(caps, 1)))
json.dump(dict(items=items, caps=caps, total=t), open(out / "timing.json", "w"), ensure_ascii=False, indent=1)
sf.write(out / "voice.wav", track[:int(t * R)], R); print("總長", t)
