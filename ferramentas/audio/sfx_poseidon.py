"""Sons de Poseidon (síntese numpy + ffmpeg, determinístico).
- onda_acumular: água girando e subindo (ruído com banda que sobe + borbulhas), crescendo até o golpe (preparação)
- onda_impacto: pancada seca do tridente na pedra + explosão de água (nascimento da onda)
- onda_quebrar: crista quebrando e virando espuma (chiado que se espalha e some) — tocado pela onda ao se desfazer
- tridente_estocada: zunido curto e agudo + tinido metálico das pontas (golpe de perto)
Uso: python sfx_poseidon.py <pasta_saida>"""
import sys, subprocess, wave, numpy as np
SR = 44100; rng = np.random.default_rng(20261124 + 4)
def t(d): return np.arange(int(SR * d)) / SR
def faixa(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4); return np.fft.irfft(X * g, len(x))
def salvar(nome, x, pasta):
    x = x / (np.abs(x).max() + 1e-9) * 0.89; w = f"/tmp/{nome}.wav"
    with wave.open(w, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", f"{pasta}/{nome}.ogg"], check=True); print("ok", nome)
def borbulhas(d, n, f0=500, f1=1400):
    x = t(d); s = np.zeros_like(x)
    for k in range(n):
        i = int(len(x) * rng.random() ** 0.7); m = int(SR * 0.04); tt = np.arange(m) / SR
        fr = rng.uniform(f0, f1) * (1 + 1.5 * tt / 0.04)  # bolha: tom que sobe rápido
        seg = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-tt / 0.012)
        s[i:i + m] += seg[:len(s[i:i + m])] * rng.uniform(0.3, 1.0)
    return s
p = sys.argv[1]
# acumular (0,9 s): várias faixas de ruído, cada trecho mais agudo e mais forte
d = 0.9; x = t(d); r = rng.standard_normal(len(x)); s = np.zeros_like(x); n = 10
for i in range(n):
    a0, a1 = int(i * len(x) / n), int((i + 1) * len(x) / n)
    s[a0:a1] = faixa(r, 150 + 500 * i / n, 700 + 2600 * i / n)[a0:a1]
giro = 0.6 + 0.4 * np.sin(2 * np.pi * (3 + 6 * x / d) * x)  # água girando (pulsação que acelera)
salvar("onda_acumular", s * giro * (x / d) ** 1.4 + 0.5 * borbulhas(d, 22) * (x / d), p)
# impacto (0,8 s): pancada grave + jato de água
d = 0.8; x = t(d)
pancada = (np.sin(2 * np.pi * 70 * x) + 0.5 * np.sin(2 * np.pi * 140 * x)) * np.exp(-x / 0.07) * 1.4
tinido = np.sin(2 * np.pi * 2300 * x) * np.exp(-x / 0.05) * 0.25
jato = faixa(rng.standard_normal(len(x)), 300, 7000) * np.exp(-x / 0.22) * (1 - np.exp(-x / 0.01))
salvar("onda_impacto", pancada + tinido + jato * 1.2 + 0.4 * borbulhas(d, 18, 700, 2000) * np.exp(-x / 0.3), p)
# quebrar (0,9 s): chiado largo, espalha e some
d = 0.9; x = t(d)
chiado = faixa(rng.standard_normal(len(x)), 900, 9000) * np.exp(-x / 0.35) * (1 - np.exp(-x / 0.03))
salvar("onda_quebrar", chiado + 0.5 * faixa(rng.standard_normal(len(x)), 120, 600) * np.exp(-x / 0.15) + 0.3 * borbulhas(d, 14, 900, 2500), p)
# estocada do tridente (0,35 s)
d = 0.35; x = t(d); env = np.sin(np.pi * np.clip(x / 0.18, 0, 1)) ** 2 * (x < 0.18)
zun = faixa(rng.standard_normal(len(x)), 700, 4000) * env
tin = sum(np.sin(2 * np.pi * f * x) for f in (1850, 2470, 3110)) * np.exp(-np.maximum(x - 0.12, 0) / 0.06) * (x > 0.12) * 0.35
salvar("tridente_estocada", zun + tin, p)
