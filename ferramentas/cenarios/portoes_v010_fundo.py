"""Portões de Ares v010: ajusta a camada do meio (entrada_meio.png) a partir da versão anterior.
1) apaga as chamas pintadas dos braseiros do fundo (as chamas agora são 3D); 2) a grade central perde o destaque:
os vãos entre as barras (que mostravam o céu claro) recebem fumaça escura e a grade escurece/dessatura.
A camada da frente (entrada_frente.png) perde as correntes e o braseiro da direita (lá fica o portão 3D) e a chama
pintada do braseiro da esquerda. Uso: portoes_v010_fundo.py <pasta assets/cenario/ares>"""
import sys
import numpy as np
from numpy.fft import fft2, ifft2, fftfreq
from PIL import Image
P = sys.argv[1]
m = np.array(Image.open(P + '/entrada_meio.png').convert('RGBA')).astype(float)

def chama(a, caixa, alfa=False):
    x0, y0, x1, y1 = caixa; r = a[y0:y1, x0:x1]
    lum = r[..., 0] * 0.3 + r[..., 1] * 0.59 + r[..., 2] * 0.11
    q = (r[..., 0] > 150) & (r[..., 0] > r[..., 2] * 1.5) & (lum > 110)
    if alfa: r[..., 3][q] = 0
    else:
        for c, k in ((0, 0.22), (1, 0.18), (2, 0.18)): r[..., c][q] *= k

for c in [(325, 365, 370, 425), (898, 375, 945, 428), (980, 378, 1028, 432)]: chama(m, c)
x0, x1, y0, y1 = 528, 752, 183, 468
reg = m[y0:y1, x0:x1]
yy, xx = np.mgrid[y0:y1, x0:x1]
d = np.clip(1 - np.maximum(np.abs((xx - 640) / 118.0), np.abs((yy - 330) / 150.0)), 0, 1) ** 0.45
d *= np.clip((yy - y0) / 25.0, 0, 1)
rng = np.random.default_rng(4); N1, N2 = y1 - y0, x1 - x0
fy, fx = np.meshgrid(fftfreq(N1), fftfreq(N2), indexing='ij'); rr = np.sqrt(fx ** 2 + fy ** 2) + 1e-6
fum = np.real(ifft2(fft2(rng.standard_normal((N1, N2))) / rr ** 1.3 * np.exp(-(rr / 0.05) ** 2)))
fum = (fum - fum.min()) / (fum.max() - fum.min())
fundo = np.stack([26 + 34 * fum, 24 + 32 * fum, 28 + 34 * fum], -1)
a = reg[..., 3:4] / 255.0
rgb = reg[..., :3] * a + fundo * (1 - a)
rgb = rgb * 0.5 + fundo * 0.3 * fum[..., None]
k = d[..., None]
base = reg[..., :3] * a + fundo * (1 - a)   # pixels antes transparentes não trazem cor espúria
reg[..., :3] = base * (1 - k) + rgb * k
reg[..., 3] = np.maximum(reg[..., 3], 255 * np.clip(d * 1.8, 0, 1))
m[y0:y1, x0:x1] = reg
Image.fromarray(m.clip(0, 255).astype(np.uint8)).save(P + '/entrada_meio.png')
