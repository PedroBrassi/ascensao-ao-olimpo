"""Sons de ambiente por fase (síntese numpy + ffmpeg), discretos e diferentes dos avisos de perigo.
Uso: python ambiente.py <pasta_saida>
- amb_ares_brasas  (loop 8 s): crepitação suave = ruído grave + estalinhos aleatórios curtos e abafados.
- amb_hades_estige (loop 10 s): água escura (ruído grave lento) + gotas + tilintar raro de correntes ao longe.
- amb_poseidon_mar (loop 10 s): arrebentação = ruído em ondas lentas, sem ataques secos.
- amb_zeus_trovao (one-shot 5 s): trovão DISTANTE = estrondo grave abafado e longo, sem o estalo agudo do raio
  (o aviso do raio é agudo/elétrico e a queda tem estalo seco: não se confundem).
"""
import sys, os, subprocess
import numpy as np
SR = 44100
rng = np.random.default_rng(42)
def t(d): return np.arange(int(SR * d)) / SR
def ruido(d): return rng.standard_normal(int(round(SR * d)))
def filtro(x, lo=None, hi=None):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); g = np.ones_like(f)
    if lo: g *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4)
    if hi: g *= 1 / (1 + (f / hi) ** 4)
    return np.fft.irfft(X * g, len(x))
def laco(x, cruz=1.0):  # loop sem emenda: cruza o fim com o começo
    k = int(SR * cruz); a = x[:-k].copy(); fim = x[-k:]
    r = np.linspace(0, 1, k); a[:k] = a[:k] * np.sqrt(r) + fim * np.sqrt(1 - r); return a
def norm(x, pico=0.7): return x / (np.max(np.abs(x)) + 1e-9) * pico
def salvar(x, nome, pasta):
    w = os.path.join(pasta, nome + ".wav"); o = os.path.join(pasta, nome + ".ogg")
    import wave
    with wave.open(w, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", w, "-c:a", "libvorbis", "-q:a", "4", o], check=True); os.remove(w)
    print(nome, round(len(x) / SR, 1), "s")

pasta = sys.argv[1]; os.makedirs(pasta, exist_ok=True)
# Ares: brasas
d = 9.0; base = filtro(ruido(d), 60, 500) * 0.25 * (0.8 + 0.2 * np.sin(2 * np.pi * 0.3 * t(d)))
estalos = np.zeros(int(SR * d))
for _ in range(140):
    p = rng.integers(0, len(estalos) - 2000); n = rng.integers(80, 600)
    estalos[p:p + n] += filtro(rng.standard_normal(n), 1200, 6000)[:n] * np.exp(-np.arange(n) / (n / 5)) * rng.uniform(0.2, 1.0)
salvar(norm(laco(base + estalos * 0.5), 0.6), "amb_ares_brasas", pasta)
# Hades: água + gotas + correntes distantes
d = 11.0; agua = filtro(ruido(d), 40, 350) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.12 * t(d)))
gotas = np.zeros(int(SR * d))
for _ in range(14):
    p = rng.integers(0, len(gotas) - 8000); f0 = rng.uniform(700, 1400); x = t(0.15)
    gotas[p:p + len(x)] += np.sin(2 * np.pi * (f0 + 900 * x) * x) * np.exp(-x * 30) * 0.5
for _ in range(3):
    p = rng.integers(0, len(gotas) - 30000)
    for k in range(4):
        q = p + k * rng.integers(2500, 5000); x = t(0.25)
        gotas[q:q + len(x)] += (np.sin(2 * np.pi * 2300 * x) + 0.6 * np.sin(2 * np.pi * 3170 * x)) * np.exp(-x * 18) * 0.12
salvar(norm(laco(agua * 0.6 + filtro(gotas, 300, 5000)), 0.55), "amb_hades_estige", pasta)
# Poseidon: mar
d = 11.0; env = 0.35 + 0.65 * (0.5 + 0.5 * np.sin(2 * np.pi * t(d) / 5.5 - 1.2)) ** 2
mar = filtro(ruido(d), 120, 2500) * env + filtro(ruido(d), 30, 200) * 0.6
salvar(norm(laco(mar), 0.55), "amb_poseidon_mar", pasta)
# Zeus: trovão distante (one-shot)
d = 5.0; x = t(d)
ronco = filtro(ruido(d), 25, 180) * (np.minimum(x / 0.6, 1) * np.exp(-x * 0.9)) * (1 + 0.5 * np.sin(2 * np.pi * 1.3 * x))
salvar(norm(ronco, 0.6), "amb_zeus_trovao", pasta)
