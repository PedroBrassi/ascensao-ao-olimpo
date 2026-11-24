"""Jardim dos Espelhos (fase 1, v004): camadas de profundidade derivadas das originais.
- colunata sem as duas colunas baixas (ficavam atrás do espelho e do portal, disputando atenção)
- jardins e montanhas com névoa quente e leve desfoque (afastam o fundo; o que é interativo salta à frente)
Uso: python -I jardim_v004.py <Projeto>"""
import sys, numpy as np
from PIL import Image, ImageFilter
P = sys.argv[1]; F = P + "/assets/cenario/fundos/"; S = P + "/assets/cenario/afrodite/"

def nevoa(im, k, cor=(246, 228, 196), blur=0.0, desat=0.0):
    if blur: im = im.filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(im).astype(np.float32)
    rgb = a[..., :3]
    if desat:
        g = rgb.mean(-1, keepdims=True); rgb = rgb * (1 - desat) + g * desat
    rgb = rgb * (1 - k) + np.array(cor, np.float32) * k
    a[..., :3] = rgb
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")

col = np.asarray(Image.open(F + "04_colunata.png")).copy()
for x0, x1 in ((250, 505), (805, 1025)):
    for y in range(0, 566):
        col[y, x0:x1, 3] = 0
    # transição suave no topo da balaustrada
    for y in range(566, 574):
        col[y, x0:x1, 3] = (col[y, x0:x1, 3] * ((y - 566) / 8.0)).astype(np.uint8)
Image.fromarray(col, "RGBA").save(S + "jardim_colunata.png")
nevoa(Image.open(F + "03_jardins.png").convert("RGBA"), 0.16, blur=1.1, desat=0.12).save(S + "jardim_meio.png")
nevoa(Image.open(F + "02_montanhas.png").convert("RGBA"), 0.30, blur=1.6, desat=0.2).save(S + "jardim_montanhas.png")
print("ok")
