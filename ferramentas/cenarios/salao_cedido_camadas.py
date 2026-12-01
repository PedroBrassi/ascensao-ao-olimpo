"""Salão Cedido (v14b): camadas por cima do fundo do trono de Zeus (area10_L2_meio), alinhadas à pintura.
 - salao_poco.png: o poço da ilustração v14_salao_cedido_s17 (ComfyUI, referência e6_poco), recortado em volta do círculo
   dourado e levado ao círculo pintado do jogo (centro 640,515; raios 297×52) por escala; alfa em elipse com borda suave,
   que inclui as placas quebradas e as rachaduras do mármore em volta.
 - salao_pilares_apagados.png: os quatro pilares de luz da pintura apagados PELA FORMA (alfa do próprio L2 dentro de cada
   faixa de PILARES): o ouro brilhante vira pedra cinza-escura; o céu atrás (L1) não é tocado.
Uso: python salao_cedido_camadas.py <saida_comfy> <assets_zeus>
"""
import sys
import numpy as np
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
W, H = 1280, 720
CENTRO = np.array([640.0, 515.0]); RX, RY = 297.0, 52.0
# círculo dourado medido na ilustração (pixels de ouro do piso, percentis 1–99, em 1280×720)
S_C = np.array([640.5, 526.5]); S_RX, S_RY = 428.5, 103.5

ilu = np.array(Image.open(f"{src}/v14_salao_cedido_s17_00001_.png").convert("RGB").resize((W, H), Image.LANCZOS)).astype(np.float32)
# mapeamento inverso: para cada pixel do jogo, de onde vem na ilustração
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
u = (xx - CENTRO[0]) / RX; v = (yy - CENTRO[1]) / RY
sx = S_C[0] + u * S_RX; sy = S_C[1] + v * S_RY
sxi = np.clip(sx, 0, W - 1.001); syi = np.clip(sy, 0, H - 1.001)
x0 = np.floor(sxi).astype(int); y0 = np.floor(syi).astype(int); fx = (sxi - x0)[..., None]; fy = (syi - y0)[..., None]
amostra = (ilu[y0, x0] * (1 - fx) * (1 - fy) + ilu[y0, x0 + 1] * fx * (1 - fy) + ilu[y0 + 1, x0] * (1 - fx) * fy + ilu[y0 + 1, x0 + 1] * fx * fy)
d = np.sqrt(u * u + v * v)
alfa = np.clip((1.32 - d) / 0.2, 0.0, 1.0)          # cheio até 1,12× o anel, some até 1,32×
alfa[(yy > 600)] *= np.clip((640 - yy[(yy > 600)]) / 40.0, 0, 1)   # não invade a borda da plataforma
Image.fromarray(np.dstack([amostra, alfa * 255]).clip(0, 255).astype(np.uint8), "RGBA").save(f"{dst}/salao_poco.png")

l2 = np.array(Image.open(f"{dst}/area10_L2_meio.png").convert("RGBA")).astype(np.float32)
rgb = l2[..., :3]; a2 = l2[..., 3] / 255.0
lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2])[..., None]
cinza = np.concatenate([lum * 0.46 + 10, lum * 0.46 + 10, lum * 0.5 + 18], axis=2)   # pedra fria, sem o brilho dourado
apag = rgb * 0.22 + cinza * 0.78
out = np.zeros((H, W, 4), np.float32)
PILARES = [(282, 0, 116, 410), (884, 0, 116, 410), (512, 0, 52, 400), (716, 0, 58, 400)]
for (x, y, w, h) in PILARES:
    sl = np.s_[y:y + h, x:x + w]
    m = a2[sl].copy()
    pe = np.clip((y + h - np.arange(y, y + h)) / 40.0, 0, 1)[:, None]   # funde na base
    out[y:y + h, x:x + w, :3] = apag[y:y + h, x:x + w]
    out[y:y + h, x:x + w, 3] = m * pe * 255
Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA").save(f"{dst}/salao_pilares_apagados.png")
print("ok")
