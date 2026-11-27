"""Portões de Ares v011 — cenário final a partir da pintura s41 (ComfyUI, 1536×864 → 1280×720, mesmo enquadramento).
Gera em <saida>:
  entrada_s41_fundo.png  — a pintura com o vão do arco reconstruído (corredor da edição ComfyUI s29, só dentro do vão)
                           e as chamas pintadas dos braseiros apagadas (as chamas agora são animadas)
  entrada_s41_frente.png — recorte x 800–1280: arco e muralha por cima da grade, com o vão transparente e sem as duas
                           correntes curtas que se movem (o trecho atrás delas vem da edição s29)
  entrada_s41_luz.png    — brilho quente dentro do vão (luz da antecâmara; somado quando a grade sobe)
  corrente_s41.png       — um período (37 px) da corrente longa pintada (textura repetida na vertical)
Uso: portoes_s41_camadas.py <s41.png> <limpo_s29.png> <saida>"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
s41, limpo, saida = sys.argv[1:4]
o = Image.open(s41).convert('RGB').resize((1280, 720), Image.LANCZOS)
c = Image.open(limpo).convert('RGB').resize((1280, 720), Image.LANCZOS)
P = {"xl": 866, "xr": 1112, "yl_chao": 592, "yr_chao": 646, "yl_arco": 298, "yr_arco": 258, "ax": 990, "ay": 206}

def vao(p, n=60):
    L, R = p["xl"], p["xr"]; pts = [(L, p["yl_chao"]), (L, p["yl_arco"])]
    for i in range(n + 1):
        t = i / n; x = L + (R - L) * t
        y0 = p["yl_arco"] + (p["yr_arco"] - p["yl_arco"]) * t
        a = (x - p["ax"]) / ((p["ax"] - L) if x < p["ax"] else (R - p["ax"]))
        pts.append((x, y0 - (y0 - p["ay"]) * np.sqrt(max(0.0, 1 - a * a))))
    return pts + [(R, p["yr_chao"])]

def mascara(pts, borda=1.2, escala=4):
    m = Image.new('L', (1280 * escala, 720 * escala), 0)
    ImageDraw.Draw(m).polygon([(x * escala, y * escala) for x, y in pts], fill=255)
    m = m.resize((1280, 720), Image.LANCZOS)
    return m.filter(ImageFilter.GaussianBlur(borda)) if borda else m

mv = mascara(vao(P))
# correntes curtas: trocadas pelo trecho da edição s29 (a corrente animada é desenhada por cima, na mesma coluna)
fr = o.copy()
for x0, x1, y1 in ((866, 895, 168), (1080, 1110, 152)):
    mc = Image.new('L', (1280, 720), 0); ImageDraw.Draw(mc).rectangle((x0, 0, x1, y1), fill=255)
    fr.paste(c, (0, 0), mc.filter(ImageFilter.GaussianBlur(1.5)))
fundo = fr.copy(); fundo.paste(c, (0, 0), mascara(vao(P), 3.0))
# chamas pintadas: escurecidas (ficam a boca do braseiro e o brilho em volta)
a = np.array(fundo).astype(float)
for x0, y0, x1, y1 in ((10, 360, 140, 462), (318, 380, 375, 418), (725, 395, 780, 450)):
    r = a[y0:y1, x0:x1]; lum = r[..., 0] * 0.3 + r[..., 1] * 0.59 + r[..., 2] * 0.11
    q = (r[..., 0] > 150) & (r[..., 0] > r[..., 2] * 1.5) & (lum > 120)
    for ch, k in ((0, 0.25), (1, 0.18), (2, 0.16)): r[..., ch][q] *= k
fundo = Image.fromarray(a.clip(0, 255).astype(np.uint8))
fundo.save(saida + '/entrada_s41_fundo.png')
f = fr.convert('RGBA'); al = np.array(f)[..., 3].astype(float)
al = al * (1 - np.array(mv).astype(float) / 255.0)
fa = np.array(f); fa[..., 3] = al.astype(np.uint8)
Image.fromarray(fa).crop((800, 0, 1280, 720)).save(saida + '/entrada_s41_frente.png')
yy, xx = np.mgrid[0:720, 0:1280]
g = np.clip(1 - np.sqrt(((xx - 1000) / 150.0) ** 2 + ((yy - 470) / 190.0) ** 2), 0, 1) ** 1.6
g = g * np.array(mascara(vao(P), 2.0)).astype(float) / 255.0
luz = np.zeros((720, 1280, 4), np.uint8); luz[..., 0] = 255; luz[..., 1] = 150; luz[..., 2] = 70; luz[..., 3] = (g * 200).astype(np.uint8)
Image.fromarray(luz).crop((840, 180, 1140, 680)).save(saida + '/entrada_s41_luz.png')
ch = o.crop((1163, 300, 1189, 337))   # 26 × 37: um período (elo aberto + elo de perfil) da corrente longa
ch.save(saida + '/corrente_s41.png')
print("ok", ch.size)
