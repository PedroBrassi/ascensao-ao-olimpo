"""Sons da fase de Ares (síntese numpy + ffmpeg, determinístico).
- escudo_bloqueio: batida seca de metal (parciais inarmônicas que somem rápido + estalo + baque grave)
- estocada: zunido curto e firme da lança cortando o ar (ruído filtrado com varredura para cima)
Uso: python sfx_ares.py <pasta_saida>"""
import sys, subprocess, numpy as np
SR = 44100; rng = np.random.default_rng(20261124)
def t(d): return np.arange(int(SR * d)) / SR
def faixa(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4); return np.fft.irfft(X * g, len(x))
def salvar(nome, x, pasta):
    x = x / (np.abs(x).max() + 1e-9) * 0.89
    w = f"/tmp/{nome}.wav"; import wave
    with wave.open(w, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", f"{pasta}/{nome}.ogg"], check=True)
    print("ok", nome)
pasta = sys.argv[1]
d = 0.5; x = t(d); s = np.zeros_like(x)
for f0, dec, a in ((612, 0.16, 1.0), (1427, 0.11, 0.7), (2318, 0.08, 0.5), (3540, 0.05, 0.35), (4870, 0.035, 0.25)):
    s += a * np.sin(2 * np.pi * f0 * x + rng.random() * 6) * np.exp(-x / dec)
estalo = faixa(rng.standard_normal(len(x)), 1500, 9000) * np.exp(-x / 0.008)
baque = np.sin(2 * np.pi * 110 * x * (1 - 0.3 * x)) * np.exp(-x / 0.05)
salvar("escudo_bloqueio", 0.8 * s + 0.9 * estalo + 0.7 * baque, pasta)
d = 0.28; x = t(d)
r = rng.standard_normal(len(x)); env = np.sin(np.pi * np.clip(x / d, 0, 1)) ** 1.5 * np.exp(-x / 0.18)
zun = np.zeros_like(x); n = 8
for i in range(n):
    a0, a1 = int(i * len(x) / n), int((i + 1) * len(x) / n)
    zun[a0:a1] = faixa(r, 500 + 2600 * i / n, 1600 + 4200 * i / n)[a0:a1]
salvar("estocada", zun * env + 0.25 * np.sin(2 * np.pi * 180 * x) * np.exp(-x / 0.05), pasta)
