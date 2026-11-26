"""Rosácea partida (v008): recorte da edição Flux do C_s7 (s11) na região da rosácea, na escala da tela 1280×720,
com máscara circular suave (só o vitral muda; a estátua da edição é a mesma do fundo, diferença média ~9/255).
Uso: python rosacea_v008.py <bruto_png> <saida_png>"""
import sys, numpy as np
from PIL import Image
R = (430, 22, 850, 442)   # = ROSACEA em narrativa_afrodite.gd (x, y, x+w, y+h)
im = Image.open(sys.argv[1]).convert("RGB").resize((1280, 720), Image.LANCZOS).crop(R)
w, h = im.size; yy, xx = np.mgrid[0:h, 0:w]
d = np.hypot((xx - w / 2) / (w / 2 * 0.97), (yy - h / 2) / (h / 2 * 0.97))
a = np.clip((1 - d) / 0.06, 0, 1)
out = np.dstack([np.asarray(im), (a * 255).astype(np.uint8)])
Image.fromarray(out, "RGBA").save(sys.argv[2]); print(sys.argv[2], im.size)
