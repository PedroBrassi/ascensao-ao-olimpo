"""Entregar v14c: o pano avermelhado do herói (faixa e saiote) vira o marrom-escuro da túnica da forma jogável.
Recolorização só dentro da silhueta do herói ajoelhado (caixa medida na imagem 1280×720), só nos pixels de matiz
vermelho/vinho saturados abaixo do peito — os fios de essência (rosa/vermelho) ficam acima e fora da caixa.
Uso: python e5_roupa_marrom.py <entrada.jpg> <saida.jpg>
"""
import sys
import numpy as np
from PIL import Image

im = Image.open(sys.argv[1]).convert("RGB").resize((1280, 720), Image.LANCZOS)
hsv = np.array(im.convert("HSV")).astype(np.float32)
rgb = np.array(im).astype(np.float32)
h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
yy, xx = np.mgrid[0:720, 0:1280]
caixa = (xx > 470) & (xx < 860) & (yy > 422) & (yy < 660)          # da faixa da cintura para baixo (o tronco nu fica de fora)
for (cx, cy, r) in [(540, 446, 26), (626, 436, 22)]:   # mãos: pele no mesmo matiz do pano
    caixa &= (xx - cx) ** 2 + (yy - cy) ** 2 > r * r
vermelho = ((h < 26) | (h > 330)) & (s > 0.3) & (v > 0.08) & (v < 0.5)   # vinho e ferrugem do pano
m = (caixa & vermelho).astype(np.float32)
# borda suave da máscara
from PIL import ImageFilter
m = np.array(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32) / 255
# marrom-escuro da túnica da forma jogável (~ #3b2a20): matiz 24°, saturação baixa, valor reduzido
alvo_h = 24 / 360 * 255; nova = hsv.copy()
nova[..., 0] = alvo_h; nova[..., 1] = np.minimum(hsv[..., 1], 0.42 * 255) * 0.85; nova[..., 2] = hsv[..., 2] * 0.62
nova_rgb = np.array(Image.fromarray(nova.clip(0, 255).astype(np.uint8), "HSV").convert("RGB")).astype(np.float32)
out = rgb * (1 - m[..., None]) + nova_rgb * m[..., None]
Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(sys.argv[2], quality=92)
print("pixels recoloridos:", int((m > 0.5).sum()))
