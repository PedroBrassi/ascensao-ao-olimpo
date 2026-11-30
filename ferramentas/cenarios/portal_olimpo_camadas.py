"""Portal do Olimpo (arte aprovada: zeus_v005_portal_olimpo_arco_s31) → camadas para o jogo.
Uso: python portal_olimpo_camadas.py <arte.png> <pasta_assets>
- recorta o fundo verde ligado às bordas (BFS a partir da borda; o interior escuro do vão não é tocado);
- tira o reflexo verde das bordas;
- abre o VÃO do arco (retângulo + meia elipse, medidos na arte) — a grade pintada sai; no jogo entram a luz do
  palácio e a grade 3D (portao_olimpo.gd);
- salva portal_olimpo_frente.png (arco, colunas, águia, degraus) e portal_olimpo_vao.png (máscara do vão)
  já recortados à caixa do objeto, e imprime o vão em px da arte recortada."""
import sys
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
ent, pasta = sys.argv[1], sys.argv[2]
src = Image.open(ent).convert('RGB'); a = np.array(src).astype(float); h, w, _ = a.shape
verd = a[:, :, 1] - np.maximum(a[:, :, 0], a[:, :, 2])      # fundo ≈ +55..+70; mármore e ouro < 0
par = verd > 22
fundo = np.zeros((h, w), bool); q = deque()
for x in range(w):
    for y in (0, h - 1):
        if par[y, x] and not fundo[y, x]: fundo[y, x] = True; q.append((y, x))
for y in range(h):
    for x in (0, w - 1):
        if par[y, x] and not fundo[y, x]: fundo[y, x] = True; q.append((y, x))
while q:
    y, x = q.popleft()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        yy, xx = y + dy, x + dx
        if 0 <= yy < h and 0 <= xx < w and par[yy, xx] and not fundo[yy, xx]: fundo[yy, xx] = True; q.append((yy, xx))
perto = np.array(Image.fromarray((fundo * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 0
suave = np.clip((verd - 8) / 22.0, 0, 1)
alfa = np.where(fundo, 0.0, np.where(perto, 1 - suave, 1.0))
alfa = np.array(Image.fromarray((alfa * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))).astype(float) / 255.0
b = a.copy(); lim = np.maximum(b[:, :, 0], b[:, :, 2]); b[:, :, 1] = np.where(perto & (b[:, :, 1] > lim + 4), lim + 4, b[:, :, 1])
X0, X1, YM, YB, RY = 300, 528, 452, 836, 134                 # vão medido na arte 768×1024
vao = Image.new('L', src.size, 0); d = ImageDraw.Draw(vao)
d.rectangle((X0, YM, X1, YB), fill=255); d.ellipse((X0, YM - RY, X1, YM + RY), fill=255)
vao = vao.filter(ImageFilter.GaussianBlur(0.6))
alfa = alfa * (1 - np.array(vao) / 255.0)
fr = Image.fromarray(np.dstack([b.clip(0, 255).astype(np.uint8), (alfa * 255).astype(np.uint8)]), 'RGBA')
bb = Image.fromarray(((1 - fundo) * 255).astype(np.uint8)).getbbox()
fr = fr.crop(bb); vao = vao.crop(bb)
fr.save(pasta + '/portal_olimpo_frente.png')
mascara = Image.new('RGBA', vao.size, (255, 255, 255, 0)); mascara.putalpha(vao); mascara.save(pasta + '/portal_olimpo_vao.png')   # branco, alfa = vão (clip_children)
print('caixa', bb, 'tamanho', fr.size, '| vão: x', X0 - bb[0], X1 - bb[0], 'topo', YM - RY - bb[1], 'meio', YM - bb[1], 'base', YB - bb[1])
