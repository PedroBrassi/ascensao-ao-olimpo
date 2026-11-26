"""Sons da absorção de Afrodite (síntese numpy + ffmpeg, determinístico; mesmo padrão de sfx_zeus.py).
- zumbido_perda: zumbido agudo fraco (3,9 kHz com leve batimento) sobre um rumor grave abafado; entra devagar,
  segura e some (4,5 s). Toca quando a música corta, no momento em que ele percebe que perdeu a risada.
- vidro_partir: espelhos se partindo (estilhaço de ruído agudo + tilintares de cacos decaindo, 1,6 s).
Uso: python sfx_afrodite.py <pasta_saida>"""
import sys, subprocess, wave, numpy as np
SR = 44100; rng = np.random.default_rng(20261126)
def t(d): return np.arange(int(SR * d)) / SR
def faixa(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4); return np.fft.irfft(X * g, len(x))
def salvar(nome, x, pasta, pico=0.89):
    x = x / (np.abs(x).max() + 1e-9) * pico; w = f"/tmp/{nome}.wav"
    with wave.open(w, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", f"{pasta}/{nome}.ogg"], check=True); print("ok", nome)
p = sys.argv[1]
d = 4.5; x = t(d)
env = np.clip(x / 1.2, 0, 1) * np.clip((d - x) / 1.4, 0, 1)
tin = (np.sin(2 * np.pi * 3900 * x) + 0.6 * np.sin(2 * np.pi * 3907 * x)) * 0.18
rumor = faixa(rng.standard_normal(len(x)), 40, 260) * 0.9
salvar("zumbido_perda", (tin + rumor * 0.5) * env, p, 0.6)
d = 1.6; x = t(d)
crack = faixa(rng.standard_normal(len(x)), 2500, 15000) * np.exp(-x / 0.05) * 1.8
corpo = faixa(rng.standard_normal(len(x)), 400, 3000) * np.exp(-x / 0.12) * 0.6
tins = np.zeros_like(x)
for k in range(28):
    i = int(rng.uniform(0.02, 1.1) * SR); f0 = rng.uniform(2600, 7200); dd = rng.uniform(0.08, 0.3); n = int(SR * dd)
    s = np.sin(2 * np.pi * f0 * np.arange(n) / SR) * np.exp(-np.arange(n) / SR / (dd / 4)) * rng.uniform(0.2, 0.6)
    tins[i:i + n] += s[:len(tins[i:i + n])]
salvar("vidro_partir", crack + corpo + tins * 0.8, p)
