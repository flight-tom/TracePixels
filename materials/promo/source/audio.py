"""原創配樂與音效（全部由這個程式合成，沒有取樣、沒有 AI 音樂模型），並在旁白出現時壓低音樂。
120 BPM、D 大調。輸出 build/audio.wav。用法：audio.py"""
import json
from pathlib import Path
import numpy as np, soundfile as sf
R = 48000; here = Path(__file__).parent; T = json.loads((here / "build/timing.json").read_text()); items, total = T["items"], T["total"]; N = int(total * R)
rng = np.random.default_rng(1042); music, fx = np.zeros((N, 2)), np.zeros((N, 2))
W = lambda i, w, n=0: [t for q, t in items[i]["words"] if q == w][n]
S = [i["scene"] for i in items]; t_ = lambda d: np.arange(int(d * R)) / R; hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def add(bus, at, x, gain=1, pan=0):
    a = int(at * R); x = x[max(0, -a):]; a = max(a, 0); x = x[:max(0, N - a)]; th = (pan + 1) * np.pi / 4
    bus[a:a + len(x)] += (x * gain)[:, None] * [np.cos(th) * 1.414, np.sin(th) * 1.414]
def band(x, lo, hi):
    f = np.fft.rfft(x); k = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(f / np.sqrt(1 + (lo / np.maximum(k, 1)) ** 6) / np.sqrt(1 + (k / hi) ** 6), len(x))
def env(d, a=.005, tail=.05): t = t_(d); return np.minimum(1, t / a) * np.minimum(1, (d - t) / tail)
def mallet(m, d=.9): t = t_(d); f = hz(m); return (np.sin(2 * np.pi * f * t + 1.6 * np.exp(-t * 18) * np.sin(2 * np.pi * f * 4 * t)) * np.exp(-t * 6) + .25 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 11)) * env(d, .002)
def pad(ms, d): t = t_(d); return sum(np.sin(2 * np.pi * hz(m) * k * t * (1 + c) + p) / k ** 1.7 for m in ms for k in (1, 2, 3, 4) for c, p in ((-.0016, 0), (.0016, 1.3))) / len(ms) / 2 * env(d, .25, .4)
def bass(m, d): t = t_(d); return np.tanh(1.6 * np.sin(2 * np.pi * hz(m) * t) + .4 * np.sin(4 * np.pi * hz(m) * t)) * np.exp(-t * 2.2) * env(d, .006, .06)
def kick(): t = t_(.32); return np.sin(2 * np.pi * (48 * t + 4.2 * (1 - np.exp(-t * 32)))) * np.exp(-t * 11)
def snap(): t = t_(.2); return band(rng.standard_normal(len(t)), 1200, 6500) * (np.exp(-t * 34) + .5 * np.exp(-np.maximum(t - .012, 0) * 50) * (t > .012))
def hat(k=70): t = t_(.09); return band(rng.standard_normal(len(t)), 7000, 15000) * np.exp(-t * k)
def swell(d, up=True): t = t_(d); e = (t / d) ** 2.4 if up else np.exp(-t / d * 5); return band(rng.standard_normal(len(t)), 500, 5200) * e * env(d, .004, .02)
# 和弦：Bm9  Gmaj9  Dadd9  A6sus；每個和弦一小節（2 秒），從產品登場那一刻開始
CH = [([59, 62, 66, 69, 73], 35), ([55, 59, 62, 66, 69], 31), ([57, 62, 64, 66, 69], 38), ([57, 61, 64, 66, 71], 33)]
ARP = [0, 2, 4, 1, 3, 4, 2, 3]
start = S[2]; stop, back = S[7], S[8]     # 「Everything stays on your Mac」只留鋪底，結尾再全部進來
add(music, 0, pad([59, 66, 69], start + .3), .16)
for k in range(int(start / .5)): add(music, k * .5, mallet([71, 74, 78, 76][k % 4]), .1, .3 * (-1) ** k)
b = 0
while start + b * 2 < total:
    at, last = start + b * 2, start + b * 2 >= total - 2.2; ms, root = CH[b % 4]
    if at + 2 > back and not last and at < back: pass
    add(music, at, pad(ms, 2.3), .2)
    for k in range(8):
        q = at + k * .25; quiet = stop <= q < back
        if q > total - 1.6: break
        add(music, q, mallet(ms[ARP[k]] + 12), .085 if quiet else .15, .45 * (-1) ** k)
        if quiet: continue
        if k in (0, 3, 6): add(music, q, bass(root, .5 if k else .7), .3)
        if k in (0, 4): add(music, q, kick(), .52)
        if k in (2, 6): add(music, q, snap(), .13)
        add(music, q + (.012 if k % 2 else 0), hat(45 if k % 4 == 2 else 85), .05 if k % 2 else .035, .2)
    b += 1
fin = total - 1.5; [add(music, fin + i * .05, mallet(m, 1.45), .2, (i - 2) * .2) for i, m in enumerate([62, 69, 74, 78, 81])]; add(music, fin, kick(), .5); add(music, fin, bass(38, 1.4), .34); add(music, fin, pad([57, 62, 66, 69], 1.5), .2)
# 音效
def pop(f=520): t = t_(.12); return np.sin(2 * np.pi * (f * t + 26 * t * t * 40)) * np.exp(-t * 38)
def tick(f=1800): t = t_(.05); return (np.sin(2 * np.pi * f * t) + .4 * band(rng.standard_normal(len(t)), 2000, 9000)) * np.exp(-t * 120)
def shutter(): x = np.zeros(int(.22 * R)); [x.__setitem__(slice(a, a + 2400), x[a:a + 2400] + g * band(rng.standard_normal(2400), 1500, 9000) * np.exp(-t_(.05) * k)) for a, g, k in ((0, .9, 130), (3300, 1, 80))]; return x
def crush(n=9): return np.concatenate([np.sign(np.sin(2 * np.pi * f * t_(.034))) * np.exp(-t_(.034) * 30) for f in 1320 * 2 ** (-np.arange(n) / 5)])
for a, f in ((.12, 470), (.7, 560), (1.3, 470), (1.62, 620)): add(fx, a, pop(f), .3, -.35 if f == 470 else .35)
add(fx, S[1] - .24, swell(.34), .2); add(fx, W(1, "show") + .05, shutter(), .5)
for c in (S[2], S[3], S[4], S[7], S[8]): add(fx, c - .32, swell(.34), .16, -.3); add(fx, c, swell(.45, False), .12, .3)
for i in range(3): add(fx, W(3, "shortcut") + .16 + i * .012, tick(900 + 200 * i), .3)
for w in ("window", "display"): add(fx, W(3, w) - .06, tick(2300), .22)
add(fx, W(4, "arrows") + .06, swell(.28), .12, .3); [add(fx, W(4, "notes") - .04 + i * .05, tick(1500 + 120 * (i % 3)), .1, .2) for i in range(8)]; [add(fx, W(4, "numbered") + .02 + i * .2, mallet([74, 78, 81][i], .5), .26, -.4) for i in range(3)]
add(fx, W(5, "pixelate") + .12, crush(12), .055, .1); add(fx, W(5, "private") + .12, crush(12), .055, .1); add(fx, W(5, "can't") - .28, shutter(), .4)
add(fx, W(6, "copy"), tick(1000), .32); add(fx, W(6, "save"), tick(1200), .32); add(fx, W(6, "drag"), swell(.4), .12, 0); add(fx, W(6, "into") + .06, pop(420), .36, .4); add(fx, W(6, "into") + .26, pop(640), .32, .5)
add(fx, W(7, "everything"), tick(700), .35, .4); add(fx, W(8, "get"), pop(700), .26)
voice, _ = sf.read(here / "build/voice.wav"); voice = np.pad(voice, (0, max(0, N - len(voice))))[:N]
lvl = np.sqrt(np.convolve(voice ** 2, np.hanning(9600) / np.hanning(9600).sum(), "same")); duck = 1 - .5 * np.clip(lvl / .05, 0, 1)
hall = np.zeros((N, 2)); src = music * .5 + fx * .25
for d, g in ((.031, .3), (.047, .26), (.071, .2), (.109, .15), (.163, .1), (.233, .06)): n = int(d * R); hall[n:] += src[:-n, ::-1] * g
mix = voice[:, None] * 1.0 + (music + hall) * .62 * duck[:, None] + fx * .7 * (.6 + .4 * duck[:, None])
mix *= np.minimum(1, np.minimum((np.arange(N) + 1) / (.01 * R), (N - np.arange(N)) / (.35 * R)))[:, None]
bed = (mix - voice[:, None])[np.abs(voice) > .03]; print("旁白期間 旁白／背景 (dB):", round(20 * np.log10(np.sqrt((voice[np.abs(voice) > .03] ** 2).mean()) / np.sqrt((bed ** 2).mean())), 1), "峰值", round(np.abs(mix).max(), 2))
sf.write(here / "build/audio.wav", mix / max(1, np.abs(mix).max() / .97), R, subtype="PCM_24")
