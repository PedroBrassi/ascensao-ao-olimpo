"""Arquivos v12: a mesa ficava do tamanho do herói. Fundo sem a mesa (ComfyUI v12_arq_sem_mesa_s61) e a mesa como
peça separada em chave verde (v12_arq_mesa_s61), posta na cena na escala do herói (tampo na altura da cintura).
Uso: python arquivos_v12_camadas.py <pasta_saida_comfy> <pasta_assets>
"""
import sys
import numpy as np
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
fundo = Image.open(f"{src}/v12_arq_sem_mesa_s61_00001_.png").convert("RGB").resize((1280, 720), Image.LANCZOS)
fundo.save(f"{dst}/arquivos_fundo_v12.png")

a = np.array(Image.open(f"{src}/v12_arq_mesa_s61_00001_.png").convert("RGB")).astype(float)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
dom = g - np.maximum(r, b)
alfa = 1.0 - np.clip((dom - 14.0) / 36.0, 0.0, 1.0)
g2 = np.minimum(g, np.maximum(r, b) * 1.02)
im = Image.fromarray(np.dstack([r, g2, b, alfa * 255.0]).clip(0, 255).astype(np.uint8), "RGBA")
bb = im.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox()
im = im.crop(bb)
# linha do tampo: a primeira linha (de cima) em que a peça ocupa mais de 85% da largura
al = np.array(im.getchannel("A")) > 128
larg = al.sum(axis=1) / al.shape[1]
tampo = int(np.argmax(larg > 0.85))
im.save(f"{dst}/arquivos_mesa_v12.png")
print("fundo", fundo.size, "mesa", im.size, "tampo_y", tampo)
