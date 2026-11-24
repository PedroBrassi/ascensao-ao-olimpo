"""Gera as plataformas da travessia de Poseidon a partir da arte do piso (Projeto/assets/cenario/poseidon/piso.png):
recorta a fatia, quebra as laterais e a base em pedra irregular (alfa com ruído), escurece/umedece a parte de baixo.
O topo (linha que alinha com a colisão) fica intacto. v2: tom de pedra das ruínas, musgo e escorridos de umidade. Uso: python plataformas_travessia.py"""
import numpy as np
from PIL import Image
ESC = 0.727; TOPO = 32
PLATS = [(150, 330), (430, 560), (650, 960), (1050, 1240)]
src = Image.open("Projeto/assets/cenario/poseidon/piso.png").convert("RGBA")
rng = np.random.default_rng(7)
def ruido1d(n, escala, amp):
    pts = rng.uniform(-1, 1, n // escala + 3)
    x = np.arange(n) / escala
    i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
    return (pts[i] * (1 - f) + pts[i + 1] * f) * amp
for k, (x0, x1) in enumerate(PLATS):
    larg = (x1 - x0) / ESC
    sx = (x0 * 1.7) % (src.width - larg)
    a = np.array(src.crop((int(sx), TOPO, int(sx + larg), src.height))).astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    # laterais: recuo que cresce para baixo (pedra quebrada afinando) + ruído; base irregular
    prof = np.clip((yy - 14) / (h - 14), 0, 1)  # 0 no topo, 1 embaixo (topo intacto nos 14 px)
    rec_l = prof * (18 + 22 * prof) + np.abs(ruido1d(h, 7, 9))[:, None] * prof * 1.4
    rec_r = prof * (18 + 22 * prof) + np.abs(ruido1d(h, 6, 9))[:, None] * prof * 1.4
    base = h - 6 - np.abs(ruido1d(w, 9, 16))[None, :] - 10 * np.abs(np.sin(xx / 23.0))
    dentro = (xx >= rec_l) & (xx <= w - 1 - rec_r) & (yy <= base)
    # quinas do topo levemente lascadas (sem mudar a altura do topo no meio)
    canto = ((xx < 4) | (xx > w - 5)) & (yy < 4)
    alfa = np.where(dentro & ~canto, a[..., 3], 0)
    # borda suave de 1 px
    a[..., 3] = alfa
    # escurece e azula a parte de baixo (molhada)
    molhado = np.clip((yy - h * 0.45) / (h * 0.55), 0, 1)[..., None]
    a[..., :3] = a[..., :3] * (1 - 0.45 * molhado) + np.array([20, 60, 90]) * 0.25 * molhado
    # v2 (fase 4, etapa 2): integra às ruínas da área 07 — pedra envelhecida no tom das rochas pintadas
    # (cinza-esverdeado), musgo nas quinas e na borda de baixo do topo, escorridos verticais de umidade nas laterais.
    lum = a[..., :3].mean(axis=2, keepdims=True)
    pedra = np.array([118, 134, 122], np.float32)
    a[..., :3] = a[..., :3] * 0.45 + (lum / 255.0) * pedra * 1.25 * 0.55
    musgo_r = np.abs(ruido1d(w, 14, 1.0))[None, :]
    musgo = np.clip(1 - np.abs(yy - 88) / 10.0, 0, 1) * np.clip((musgo_r - 0.3) * 2.5, 0, 1)  # manchas na base da face (linha d'água)
    musgo = np.maximum(musgo, np.clip(1 - (np.minimum(xx, w - 1 - xx) - rec_l * 0) / 10.0, 0, 1) * (yy > 6) * 0.8)
    a[..., :3] = a[..., :3] * (1 - 0.55 * musgo[..., None]) + np.array([52, 96, 58]) * 0.55 * musgo[..., None]
    for c in rng.choice(w, size=max(3, w // 30), replace=False):  # escorridos de umidade na face da pedra (suaves)
        y0 = 48 + rng.uniform(0, 10); comp = rng.uniform(0.25, 0.55) * h; lar = rng.uniform(2.0, 4.5)
        larg_y = lar * np.clip(1 - (yy - y0) / comp, 0.2, 1)        # afina para baixo
        f = np.exp(-((xx - c) / larg_y) ** 2) * np.clip(1 - (yy - y0) / comp, 0, 1) * (yy > y0) * 0.4
        a[..., :3] = a[..., :3] * (1 - f[..., None]) + np.array([24, 52, 66]) * f[..., None]
    # brilho molhado fino na quina do topo (lê como superfície pisável)
    a[:3, :, :3] = np.clip(a[:3, :, :3] * 1.18 + 12, 0, 255)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save("Projeto/assets/cenario/poseidon/travessia_plat_%d.png" % k)
    print("plataforma", k, w, h)
