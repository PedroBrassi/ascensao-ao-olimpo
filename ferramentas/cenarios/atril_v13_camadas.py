"""Atril de Hades v13 (2D, mockup e alternativa ao Tripo): v13b_atril_verde em chave verde → PNG com alfa recortado.
Imprime o tamanho e a posição da folha de bronze (pixels mais quentes e claros sobre o livro) para o brilho no jogo.
Uso: python atril_v13_camadas.py <pasta_saida_comfy> <pasta_assets>
"""
import sys
import numpy as np
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
a = np.array(Image.open(f"{src}/v13b_atril_verde_00001_.png").convert("RGB")).astype(float)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
dom = g - np.maximum(r, b)
alfa = 1.0 - np.clip((dom - 14.0) / 36.0, 0.0, 1.0)
g2 = np.minimum(g, np.maximum(r, b) * 1.02)
im = Image.fromarray(np.dstack([r, g2, b, alfa * 255.0]).clip(0, 255).astype(np.uint8), "RGBA")
bb = im.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox()
im = im.crop(bb)
im.save(f"{dst}/atril_v13.png")
# folha: bronze = vermelho alto, azul baixo, na metade de cima
x = np.array(im).astype(float)
cima = x[: x.shape[0] // 3]
m = (cima[..., 0] > 140) & (cima[..., 0] - cima[..., 2] > 60) & (cima[..., 3] > 200)
ys, xs = np.nonzero(m)
print("atril", im.size, "folha~", (int(np.median(xs)), int(np.median(ys))) if len(xs) else None)
