"""Plataformas com laterais e base de pedra quebrada a partir da arte de um piso (generalização de plataformas_travessia.py).
Uso: python plataformas_quebradas.py <piso.png> <prefixo_saida> <topo_px> <larguras_em_tela_separadas_por_virgula> [tom_base r,g,b]
Cada plataforma sai como <prefixo>_<n>.png; o topo (linha que alinha com a colisão) fica intacto."""
import sys
import numpy as np
from PIL import Image
piso, pref, topo = sys.argv[1], sys.argv[2], int(sys.argv[3])
larguras = [float(v) for v in sys.argv[4].split(",")]
tom = np.array([float(v) for v in sys.argv[5].split(",")]) if len(sys.argv) > 5 else np.array([20, 60, 90])
ESC = 930.0 / 1280.0
src = Image.open(piso).convert("RGBA")
rng = np.random.default_rng(11)
def ruido1d(n, escala, amp):
    pts = rng.uniform(-1, 1, n // escala + 3); x = np.arange(n) / escala
    i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
    return (pts[i] * (1 - f) + pts[i + 1] * f) * amp
for k, lt in enumerate(larguras):
    larg = lt / ESC
    sx = (k * 311.0) % (src.width - larg)
    a = np.array(src.crop((int(sx), topo, int(sx + larg), src.height))).astype(np.float32)
    h, w = a.shape[:2]; yy, xx = np.mgrid[0:h, 0:w]
    prof = np.clip((yy - 12) / (h - 12), 0, 1)
    rl = prof * (16 + 26 * prof) + np.abs(ruido1d(h, 7, 9))[:, None] * prof * 1.4
    rr = prof * (16 + 26 * prof) + np.abs(ruido1d(h, 6, 9))[:, None] * prof * 1.4
    base = h * 0.92 - np.abs(ruido1d(w, 9, 18))[None, :] - 12 * np.abs(np.sin(xx / 21.0))
    dentro = (xx >= rl) & (xx <= w - 1 - rr) & (yy <= base)
    canto = ((xx < 4) | (xx > w - 5)) & (yy < 4)
    a[..., 3] = np.where(dentro & ~canto, a[..., 3], 0)
    sombra = np.clip((yy - h * 0.4) / (h * 0.6), 0, 1)[..., None]
    a[..., :3] = a[..., :3] * (1 - 0.45 * sombra) + tom * 0.25 * sombra
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save("%s_%d.png" % (pref, k))
    print(pref, k, w, h)
