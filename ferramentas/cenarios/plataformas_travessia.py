"""Gera as plataformas da travessia de Poseidon a partir da arte do piso (Projeto/assets/cenario/poseidon/piso.png):
recorta a fatia, quebra as laterais e a base em pedra irregular (alfa com ruído), escurece/umedece a parte de baixo.
O topo (linha que alinha com a colisão) fica intacto. Uso: python plataformas_travessia.py"""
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
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save("Projeto/assets/cenario/poseidon/travessia_plat_%d.png" % k)
    print("plataforma", k, w, h)
