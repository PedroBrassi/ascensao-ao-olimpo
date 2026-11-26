"""Fase 1 v008 (26/11): recorte das peças novas do Salão dos Espelhos e da narrativa de Afrodite.
Chave verde própria (mesma da coluna caída v007): alfa pela distância ao verde, despill leve (g ≤ max(r, b)),
recorte ao conteúdo. Cacos: cada componente conexo vira um PNG (caco_0..7).
Uso: python sala_v008.py <pasta_brutos> <pasta_assets_afrodite>"""
import sys, os, numpy as np
from PIL import Image
from collections import deque
def rotular(A):  # componentes conexos (4-vizinhança), sem scipy
    lab = np.zeros(A.shape, np.int32); n = 0; H, W = A.shape
    for y0, x0 in zip(*np.nonzero(A)):
        if lab[y0, x0]: continue
        n += 1; q = deque([(y0, x0)]); lab[y0, x0] = n
        while q:
            y, x = q.popleft()
            for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= yy < H and 0 <= xx < W and A[yy, xx] and not lab[yy, xx]: lab[yy, xx] = n; q.append((yy, xx))
    return lab, n
def chave(im):
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    alfa = np.clip(1 - (g - np.maximum(r, b) - 14) / 30, 0, 1)
    g2 = np.minimum(g, np.maximum(r, b) + 4)
    out = np.dstack([r, np.where(alfa < 1, g2, g), b, alfa * 255]).clip(0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")
def aparar(im, m=4):
    bb = im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    return im.crop((max(bb[0] - m, 0), max(bb[1] - m, 0), min(bb[2] + m, im.width), min(bb[3] + m, im.height)))
src, dst = sys.argv[1], sys.argv[2]
def b(n): return Image.open(os.path.join(src, f"fase1_v008_{n}_00001_.png"))
for nome, arq in [("mapa_s29", "mapa_rota.png"), ("porta_s29", "porta_fechada.png"), ("coluna_s29", "espelho_coluna.png")]:
    im = aparar(chave(b(nome))); im.save(os.path.join(dst, arq)); print(arq, im.size)
c = chave(b("cacos_s11")); A = np.asarray(c.getchannel("A")) > 60
lab, n = rotular(A); tam = np.bincount(lab.ravel())[1:]; ordem = np.argsort(-tam)[:8]
for k, i in enumerate(ordem):
    ys, xs = np.where(lab == i + 1); bb = (xs.min() - 3, ys.min() - 3, xs.max() + 4, ys.max() + 4)
    peca = c.crop(bb); m = Image.fromarray(((lab[bb[1]:bb[3], bb[0]:bb[2]] == i + 1) * 255).astype(np.uint8))
    m = Image.fromarray(np.minimum(np.asarray(m), np.asarray(peca.getchannel("A"))))
    peca.putalpha(m); peca.save(os.path.join(dst, "cacos", f"caco_{k}.png")); print("caco", k, peca.size)
