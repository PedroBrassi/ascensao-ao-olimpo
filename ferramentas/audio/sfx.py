"""Efeitos sonoros do jogo por síntese (numpy + ffmpeg). Determinístico (seed fixa).

Uso: python sfx.py <pasta_saida>   → <nome>.ogg (Ogg Vorbis, 44,1 kHz) e uma prévia sfx_previa.wav com todos em sequência.
Técnicas: osciladores, ruído filtrado (FFT), envelopes, varredura de frequência, distorção suave e reverb por convolução.
"""
import sys, os, subprocess
import numpy as np

SR = 44100
rng = np.random.default_rng(20261123)


def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=0.005, d=0.1, s=0.0, r=0.0, curva=4.0):
    """envelope ataque/decaimento exponencial (n amostras)."""
    x = np.arange(n) / SR
    e = np.where(x < a, x / max(a, 1e-6), np.exp(-(x - a) * curva / max(d, 1e-6)) * (1 - s) + s)
    if r > 0:
        k = int(SR * r); e[-k:] *= np.linspace(1, 0, k) if k < n else 1
    return e
def ruido(d): return rng.standard_normal(int(SR * d))
def filtro(x, lo=None, hi=None):
    """passa-faixa ideal suave via FFT (lo/hi em Hz)."""
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); g = np.ones_like(f)
    if lo: g *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4)
    if hi: g *= 1 / (1 + (f / hi) ** 4)
    return np.fft.irfft(X * g, len(x))
def varredura(d, f0, f1, forma="sin", curva=1.0):
    x = t(d); k = (x / d) ** curva; f = f0 + (f1 - f0) * k
    fase = 2 * np.pi * np.cumsum(f) / SR
    if forma == "sin": return np.sin(fase)
    if forma == "tri": return 2 / np.pi * np.arcsin(np.sin(fase))
    if forma == "saw": return 2 * ((fase / (2 * np.pi)) % 1) - 1
    return np.sign(np.sin(fase))
def tom(d, f, forma="sin"): return varredura(d, f, f, forma)
def reverb(x, tamanho=1.2, mistura=0.3, brilho=4000):
    x = np.array(x, dtype=np.float64); k = min(len(x), int(SR * 0.03)); x[-k:] *= np.linspace(1, 0, k) ** 2  # evita estalo
    ir = filtro(ruido(tamanho), hi=brilho) * np.exp(-t(tamanho) * 5.0 / tamanho)
    y = np.fft.irfft(np.fft.rfft(np.pad(x, (0, len(ir)))) * np.fft.rfft(np.pad(ir, (0, len(x)))), len(x) + len(ir))
    y = y / (np.max(np.abs(y)) + 1e-9) * np.max(np.abs(x))
    return np.pad(x, (0, len(ir))) * (1 - mistura) + y * mistura
def mix(*xs):
    n = max(len(x) for x in xs); return sum(np.pad(x, (0, n - len(x))) for x in xs)
def sat(x, k=2.0): return np.tanh(x * k) / np.tanh(k)
def norm(x, pico=0.89):
    x = x - np.mean(x); m = np.max(np.abs(x)) + 1e-9
    fade = min(len(x), int(SR * 0.01)); x[-fade:] *= np.linspace(1, 0, fade)
    return x / m * pico
def acorde(d, fs, forma="sin", det=0.003):
    return sum(tom(d, f * (1 + det * i), forma) for i, f in enumerate(fs)) / len(fs)

S = {}
# ---------- interface ----------
S["ui_navegar"] = tom(0.07, 1250) * env(int(SR * .07), .002, .03) * .6 + filtro(ruido(.07), 3000, 9000) * env(int(SR * .07), .001, .01) * .3
S["ui_confirmar"] = reverb(mix(tom(.35, 880) * env(int(SR * .35), .003, .2), np.pad(tom(.35, 1318.5) * env(int(SR * .35), .003, .25), (int(SR * .06), 0))) , .6, .25)
S["ui_pausa"] = reverb(varredura(.35, 300, 140, "tri") * env(int(SR * .35), .02, .25) * .7 + filtro(ruido(.35), 200, 1500) * env(int(SR * .35), .05, .2) * .3, .8, .3)
# ---------- jogador ----------
w = filtro(ruido(.22), 600, 5000) * np.sin(np.pi * np.clip(t(.22) / .22, 0, 1)) ** 2
S["espada_golpe"] = w * .8 + varredura(.22, 900, 300) * env(int(SR * .22), .04, .12) * .15
S["acerto"] = sat(mix(varredura(.25, 180, 55) * env(int(SR * .25), .001, .12), filtro(ruido(.12), 1500, 7000) * env(int(SR * .12), .001, .03) * .8,
                      tom(.4, 2350) * env(int(SR * .4), .001, .18) * .18 + tom(.4, 3190) * env(int(SR * .4), .001, .15) * .1), 1.8)
S["jogador_dano"] = sat(mix(varredura(.3, 220, 70, "saw") * env(int(SR * .3), .002, .15) * .7, filtro(ruido(.2), 300, 2500) * env(int(SR * .2), .001, .06)), 2.5)
S["pulo"] = filtro(ruido(.18), 800, 4000) * env(int(SR * .18), .02, .08) * .6 + varredura(.18, 220, 520) * env(int(SR * .18), .01, .1) * .25
S["aterrissar"] = mix(varredura(.15, 120, 50) * env(int(SR * .15), .001, .06), filtro(ruido(.1), 100, 1200) * env(int(SR * .1), .001, .03) * .6)
S["passo"] = filtro(ruido(.08), 150, 1800) * env(int(SR * .08), .001, .025) + varredura(.08, 110, 70) * env(int(SR * .08), .001, .03) * .4
# ---------- inimigos e chefes ----------
S["aviso_carga"] = reverb(varredura(.8, 300, 1200, "tri", 2) * env(int(SR * .8), .6, .2) * .5 + filtro(ruido(.8), 2000, 8000) * np.linspace(0, 1, int(SR * .8)) ** 2 * .3, .5, .3)
S["golpe_inimigo"] = sat(filtro(ruido(.35), 200, 2500) * np.sin(np.pi * np.clip(t(.35) / .35, 0, 1)) ** 2 + varredura(.35, 160, 60) * env(int(SR * .35), .15, .15) * .5, 1.5)
S["inimigo_derrota"] = reverb(sat(mix(varredura(.9, 120, 35, "saw") * env(int(SR * .9), .005, .5) * .6, filtro(ruido(.6), 80, 1500) * env(int(SR * .6), .002, .25))), 1.2, .35)
S["projetil_disparo"] = reverb(varredura(.35, 1400, 300, "sin", .5) * env(int(SR * .35), .003, .2) * .6 + acorde(.35, [660, 990, 1320]) * env(int(SR * .35), .002, .15) * .3, .6, .3)
S["projetil_impacto"] = reverb(mix(filtro(ruido(.2), 800, 6000) * env(int(SR * .2), .001, .06), acorde(.5, [523, 784, 1046]) * env(int(SR * .5), .001, .25) * .4), .8, .35)
crep = filtro(ruido(1.0), 2500, 10000) * (rng.random(int(SR * 1.0)) > 0.985) * 4
S["raio_aviso"] = reverb(crep * np.linspace(.2, 1, len(crep)) + varredura(1.0, 80, 160) * .25 * np.linspace(0, 1, int(SR)), .5, .25)
estalo = filtro(ruido(.08), 1500, 12000) * env(int(SR * .08), .0005, .02) * 1.5
trovao = filtro(ruido(2.2), 30, 600) * env(int(SR * 2.2), .02, 1.2) * (1 + .6 * np.sin(2 * np.pi * 5 * t(2.2)))
S["raio_queda"] = sat(reverb(mix(estalo, trovao * .9), 1.5, .3), 1.6)
# ---------- progressão ----------
S["portal_abre"] = reverb(mix(*[np.pad(tom(1.6, f) * env(int(SR * 1.6), .3, 1.0) * .3, (int(SR * .12 * i), 0)) for i, f in enumerate([392, 494, 587, 784, 988])]), 2.0, .45)
coro = sum(tom(3.0, f) * (1 + .3 * np.sin(2 * np.pi * (4.5 + i) * t(3.0))) for i, f in enumerate([220, 277.2, 329.6, 440, 554.4]))
S["selo_absorver"] = reverb(coro / 5 * np.minimum(t(3.0) / 1.2, 1) * np.exp(-np.maximum(t(3.0) - 2.0, 0) * 3), 2.5, .5)
fan = [(523.3, 0), (659.3, .14), (784, .28), (1046.5, .42)]
S["vitoria"] = reverb(mix(*[np.pad(acorde(1.2 if i == 3 else .3, [f, f * 2], "tri") * env(int(SR * (1.2 if i == 3 else .3)), .005, .9 if i == 3 else .25) * .5, (int(SR * o), 0)) for i, (f, o) in enumerate(fan)]), 1.8, .35)
S["derrota"] = reverb(mix(*[np.pad(tom(.7, f, "tri") * env(int(SR * .7), .01, .5) * .5, (int(SR * o), 0)) for f, o in [(392, 0), (349.2, .3), (311.1, .6), (261.6, .9)]]), 2.0, .4)
S["checkpoint"] = reverb(acorde(2.0, [1046.5, 1568, 2093]) * env(int(SR * 2.0), .002, 1.2) * .6, 1.5, .4)

if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    previa = []
    for nome, x in S.items():
        y = norm(np.asarray(x, dtype=np.float64))
        wav = os.path.join(out, nome + ".wav")
        import wave
        with wave.open(wav, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype(np.int16).tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", os.path.join(out, nome + ".ogg")], check=True)
        os.remove(wav); previa += [y, np.zeros(int(SR * .5))]
        print(nome, round(len(y) / SR, 2), "s")
    y = np.concatenate(previa)
    import wave
    with wave.open(os.path.join(out, "sfx_previa.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype(np.int16).tobytes())
