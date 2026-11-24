"""Sons de Zeus (síntese numpy + ffmpeg, determinístico).
- raio_carga: zumbido elétrico subindo com estalos cada vez mais densos (preparação do 1º raio, 0,9 s)
- raio_aviso2: duas notas agudas subindo + chiado (aviso próprio do 2º raio, 0,8 s) — diferente do 1º
- raio_estalo: estalo seco e brilhante + trovão grave curto (impacto, sincronizado com o dano)
- raio_dissipar: crepitar que some (faíscas apagando, recuperação)
- zeus_furia: rugido grave de trovão rolando + zumbido (meia vida)
Uso: python sfx_zeus.py <pasta_saida>"""
import sys, subprocess, wave, numpy as np
SR = 44100; rng = np.random.default_rng(20261124 + 5)
def t(d): return np.arange(int(SR * d)) / SR
def faixa(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4); return np.fft.irfft(X * g, len(x))
def salvar(nome, x, pasta):
    x = x / (np.abs(x).max() + 1e-9) * 0.89; w = f"/tmp/{nome}.wav"
    with wave.open(w, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", f"{pasta}/{nome}.ogg"], check=True); print("ok", nome)
def estalos(d, n, dens=None, lo=1500, hi=9000):
    x = t(d); s = np.zeros_like(x)
    for k in range(n):
        u = rng.random() ** (dens or 1.0); i = int(u * (len(x) - SR * 0.01)); m = int(SR * rng.uniform(0.002, 0.008))
        s[i:i + m] += faixa(rng.standard_normal(m), lo, hi)[:len(s[i:i + m])] * rng.uniform(0.4, 1.0)
    return s
p = sys.argv[1]
d = 0.9; x = t(d)
f = 90 + 260 * (x / d) ** 2; zum = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.25 + np.sin(2 * np.pi * np.cumsum(2 * f) / SR) * 0.3
salvar("raio_carga", faixa(zum, 80, 5000) * (0.2 + 0.8 * x / d) + estalos(d, 60, 0.45) * (x / d) ** 1.2 * 1.3, p)
d = 0.8; x = t(d)
nota = np.where(x < 0.3, np.sin(2 * np.pi * 1320 * x), np.sin(2 * np.pi * 1760 * x)) * np.exp(-((x % 0.3) / 0.25)) * (x < 0.6)
salvar("raio_aviso2", nota * 0.8 + faixa(rng.standard_normal(len(x)), 3000, 10000) * 0.25 * (x / d) + estalos(d, 25, 0.6) * 0.6, p)
d = 1.1; x = t(d)
estalo = faixa(rng.standard_normal(len(x)), 1200, 14000) * np.exp(-x / 0.03) * 2.0
trovao = faixa(rng.standard_normal(len(x)), 30, 400) * np.exp(-x / 0.35) * (1 - np.exp(-x / 0.02)) * 1.6
salvar("raio_estalo", estalo + trovao + estalos(d, 30, 1.6) * np.exp(-x / 0.2), p)
d = 0.8; x = t(d)
salvar("raio_dissipar", estalos(d, 40, 1.8, 2000, 11000) * np.exp(-x / 0.25) + 0.15 * faixa(rng.standard_normal(len(x)), 2000, 6000) * np.exp(-x / 0.15), p)
d = 1.6; x = t(d)
rug = faixa(rng.standard_normal(len(x)), 25, 220) * (1 - np.exp(-x / 0.1)) * np.exp(-x / 0.7) * (1 + 0.4 * np.sin(2 * np.pi * 3 * x))
salvar("zeus_furia", rug * 1.6 + faixa(np.sin(2 * np.pi * 55 * x) * np.sin(2 * np.pi * 0.8 * x), 30, 300) * 0.4 * np.exp(-x / 0.9) + estalos(d, 35, 1.2) * 0.4, p)
