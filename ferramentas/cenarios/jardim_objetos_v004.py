"""Objetos do Jardim (fase 1, v004) a partir dos recortes do Flux (fase1_v004_*, fundo verde removido
por recortar_magenta.py). Gera em Projeto/assets/cenario/afrodite/ (2x o tamanho de exibição):
espelho_moldura, espelho_pedestal, receptor, receptor_aceso, arco, arco_interior (máscara da abertura), piso.
Uso: python -I jardim_objetos_v004.py <pasta_recortes> <Projeto>"""
import sys, numpy as np
from PIL import Image, ImageFilter, ImageEnhance
from collections import deque
R, P = sys.argv[1], sys.argv[2]; S = P + "/assets/cenario/afrodite/"
ORIG = str(__import__("pathlib").Path(__file__).resolve().parents[2] / "producao" / "originais" / "assets") + "/"  # arte-fonte fora do jogo

def alt(im, h):
    return im.resize((round(im.width * h / im.height), h), Image.LANCZOS)

alt(Image.open(R + "/espelho_moldura_s11.png"), 160).save(S + "espelho_moldura.png")
alt(Image.open(R + "/espelho_pedestal_s23.png"), 220).save(S + "espelho_pedestal.png")
rec = alt(Image.open(R + "/receptor_s11.png"), 112); rec.save(S + "receptor.png")
# aceso: cristal mais claro e saturado + brilho interno rosado
a = np.asarray(rec).astype(np.float32)
rosa = ((a[..., 0] > a[..., 1] + 25) & (a[..., 0] > 120)).astype(np.float32)
rosa = np.asarray(Image.fromarray((rosa * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))) / 255.0
a[..., :3] = a[..., :3] * (1 - rosa[..., None] * 0.35) + np.array([255, 205, 230]) * rosa[..., None] * 0.35
Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA").save(S + "receptor_aceso.png")

arco = alt(Image.open(R + "/arco_s11.png"), 420); arco.save(ORIG + "cenario/afrodite/arco.png")
al = np.asarray(arco)[..., 3]; h, w = al.shape
vazio = al < 40; fora = np.zeros_like(vazio); q = deque()
for x in range(w):
    for y in (0, h - 1):
        if vazio[y, x]: fora[y, x] = True; q.append((y, x))
for y in range(h):
    for x in (0, w - 1):
        if vazio[y, x] and not fora[y, x]: fora[y, x] = True; q.append((y, x))
while q:
    y, x = q.popleft()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        yy, xx = y + dy, x + dx
        if 0 <= yy < h and 0 <= xx < w and vazio[yy, xx] and not fora[yy, xx]: fora[yy, xx] = True; q.append((yy, xx))
# só a abertura: componente vazio que contém o centro do arco (descarta frestas entre as roseiras)
dentro = np.zeros_like(vazio); c = (int(h * 0.6), w // 2); dentro[c] = True; q.append(c)
while q:
    y, x = q.popleft()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        yy, xx = y + dy, x + dx
        if 0 <= yy < h and 0 <= xx < w and vazio[yy, xx] and not dentro[yy, xx]: dentro[yy, xx] = True; q.append((yy, xx))
assert not (dentro & fora).any(), "abertura vaza para fora do arco"
ys, xs = np.where(dentro)
m = np.zeros((h, w), np.uint8); m[dentro] = 255
m = Image.fromarray(m).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.5))
Image.merge("RGBA", [m, m, m, m]).save(ORIG + "cenario/afrodite/arco_interior.png")
print("abertura: x", xs.min(), xs.max(), "y", ys.min(), ys.max(), "de", w, h)

piso = Image.open(R + "/piso_s23.png"); piso = piso.resize((1850, round(piso.height * 1850 / piso.width)), Image.LANCZOS)
# o recorte deixa o mármore cinza da face frontal meio transparente (sombra esverdeada ≈ cor-chave):
# dentro da silhueta (do tampo até a base, coluna a coluna) o piso é sólido
pa = np.asarray(piso).copy(); al = pa[..., 3]
for x in range(pa.shape[1]):
    col = np.where(al[:, x] > 110)[0]
    if len(col): pa[col.min():col.max() + 1, x, 3] = 255
piso = Image.fromarray(pa, "RGBA")
piso.save(S + "piso.png")
pa = np.asarray(piso)[..., 3]; linhas = np.where((pa > 128).mean(1) > 0.5)[0]
print("piso", piso.size, "primeira linha opaca", linhas.min())
# altura do tampo (face de cima, clara) até a faixa dourada
rgb = np.asarray(piso)[..., :3].astype(int); lum = rgb.mean(-1)[:, 900]
print("luminancia coluna 900 (y:lum)", [(y, int(lum[y])) for y in range(0, 80, 4)])
