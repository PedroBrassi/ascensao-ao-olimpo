"""Sons de Hades (síntese numpy + ffmpeg, determinístico).
- correntes_rachar: ronco grave crescendo + estalos de pedra (preparação da faixa)
- correntes_irromper: estrondo de pedra + chocalhar metálico de correntes (impacto)
- correntes_afundar: chocalhar descendo e sumindo (recuperação)
- machado_corte: zunido pesado e grave da lâmina (golpe de perto)
Uso: python sfx_hades.py <pasta_saida>"""
import sys, subprocess, wave, numpy as np
SR = 44100; rng = np.random.default_rng(20261124)
def t(d): return np.arange(int(SR * d)) / SR
def faixa(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4); return np.fft.irfft(X * g, len(x))
def salvar(nome, x, pasta):
    x = x / (np.abs(x).max() + 1e-9) * 0.89; w = f"/tmp/{nome}.wav"
    with wave.open(w, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", f"{pasta}/{nome}.ogg"], check=True); print("ok", nome)
def elos(d, n, dec=0.03, f0=2400, desce=False):
    """chocalhar de correntes: n cliques metálicos curtos espalhados."""
    x = t(d); s = np.zeros_like(x)
    for k in range(n):
        i = int(rng.random() * (len(x) - SR * 0.05)); fr = f0 * rng.uniform(0.7, 1.4) * ((1 - 0.4 * i / len(x)) if desce else 1)
        tt = x[: int(SR * 0.05)]
        s[i:i + len(tt)] += np.sin(2 * np.pi * fr * tt) * np.exp(-tt / dec) * rng.uniform(0.4, 1.0)
    return s
p = sys.argv[1]
d = 1.0; x = t(d)
ronco = faixa(rng.standard_normal(len(x)), 30, 140) * (x / d) ** 1.5 * 3
estalos = np.zeros_like(x)
for k in range(14):
    i = int(len(x) * (0.15 + 0.85 * rng.random() ** 0.6)); n = int(SR * 0.012)
    estalos[i:i + n] += faixa(rng.standard_normal(n), 800, 6000)[:len(estalos[i:i + n])] * np.exp(-np.arange(n) / (SR * 0.003))[:len(estalos[i:i + n])]
salvar("correntes_rachar", ronco + 0.8 * estalos, p)
d = 0.7; x = t(d)
estrondo = faixa(rng.standard_normal(len(x)), 40, 900) * np.exp(-x / 0.12) * 2.2
salvar("correntes_irromper", estrondo + elos(d, 26, 0.035, 2600) * np.exp(-x / 0.35), p)
d = 0.8; x = t(d)
salvar("correntes_afundar", elos(d, 14, 0.04, 1900, True) * np.exp(-x / 0.4) + 0.3 * faixa(rng.standard_normal(len(x)), 40, 200) * np.exp(-x / 0.3), p)
d = 0.4; x = t(d); r = rng.standard_normal(len(x)); env = np.sin(np.pi * np.clip(x / d, 0, 1)) ** 2
zun = np.zeros_like(x); n = 8
for i in range(n):
    a0, a1 = int(i * len(x) / n), int((i + 1) * len(x) / n)
    zun[a0:a1] = faixa(r, 120 + 700 * i / n, 500 + 1800 * i / n)[a0:a1]
salvar("machado_corte", zun * env + 0.35 * np.sin(2 * np.pi * 90 * x) * np.exp(-x / 0.08), p)
# ponte levadiça baixando: catraca de correntes regular (0,72 s, o tempo da descida) + rangido grave
d = 0.75; x = t(d); s = np.zeros_like(x)
for k in range(18):
    i = int(k * len(x) / 18); n = int(SR * 0.03); tt = np.arange(n) / SR
    s[i:i + n] += (np.sin(2 * np.pi * 1700 * tt) + 0.6 * np.sin(2 * np.pi * 2900 * tt)) * np.exp(-tt / 0.012)
rangido = np.sin(2 * np.pi * (70 + 30 * x) * x) * 0.5
salvar("correntes_baixar", s + rangido * np.sin(np.pi * x / d), p)
