"""Mockup 1280×720 da Galeria dos Espelhos (v009): fundo sem porta (v008c s11) + frente (v008c s29, chave azul),
porta e disco, os dois espelhos na escala do jogo (referência 3/4 v009 s5 recortada do fundo cinza), o feixe
janela → espelho 1 → espelho 2 → disco e o protagonista (110 px) para comparar a escala.
Uso: python mockup_galeria_v009.py <brutos_v008> <brutos_v009> <assets_afrodite> <protagonista_png> <saida_png>"""
import sys, numpy as np
from collections import deque
from PIL import Image, ImageDraw, ImageFilter, ImageFont
b8, b9, A, prot, out = sys.argv[1:6]
def fundo_cinza(im, tol=26):  # remove o fundo liso cinza por inundação a partir das bordas
    a = np.asarray(im.convert("RGB")).astype(int); H, W, _ = a.shape; ref = np.median(np.r_[a[0], a[-1], a[:, 0], a[:, -1]], 0)
    perto = np.abs(a - ref).sum(2) < tol * 3; fora = np.zeros((H, W), bool); q = deque()
    for y in range(H):
        for x in (0, W - 1): q.append((y, x))
    for x in range(W):
        for y in (0, H - 1): q.append((y, x))
    while q:
        y, x = q.popleft()
        if 0 <= y < H and 0 <= x < W and not fora[y, x] and perto[y, x]:
            fora[y, x] = True; q.extend(((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)))
    al = Image.fromarray(np.where(fora, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
    r = im.convert("RGBA"); r.putalpha(al); return r.crop(r.getbbox())
def alt(im, h): return im.resize((max(1, int(im.width * h / im.height)), int(h)), Image.LANCZOS)
bg = Image.open(f"{b8}/fase1_v008c_sala_sem_porta_s11_00001_.png").convert("RGBA").resize((1280, 720), Image.LANCZOS)
CHAO = 574; FONTE = (150, 72)
porta = alt(Image.open(f"{A}/porta_fechada.png").convert("RGBA"), 330); bg.alpha_composite(porta, (1120 - porta.width // 2, CHAO + 4 - 330))
esp = fundo_cinza(Image.open(f"{b9}/fase1_v009_espelho_34_s5_00001_.png")); esp.save(out.replace(".png", "_espelho_recorte.png"))
e1 = alt(esp, 185); m1 = (430, CHAO - 185 + int(185 * 0.33)); bg.alpha_composite(e1, (430 - e1.width // 2, CHAO - 185))
col = Image.open(f"{A}/espelho_coluna.png").convert("RGBA"); col = col.crop((0, int(col.height * 0.14), col.width, col.height)); col = alt(col, 170)
bg.alpha_composite(col, (760 - col.width // 2, CHAO - 170))
e2 = alt(esp, 185); topo2 = CHAO - 170 - 185 + 18; m2 = (760, topo2 + int(185 * 0.33)); bg.alpha_composite(e2, (760 - e2.width // 2, topo2))
rec = alt(Image.open(f"{A}/receptor_aceso.png").convert("RGBA"), 56); RC = (1120, 206); bg.alpha_composite(rec, (RC[0] - 28, RC[1] - 28))
luz = Image.new("RGBA", bg.size, (0, 0, 0, 0)); d = ImageDraw.Draw(luz)
for (a, b, c) in [(FONTE, m1, (255, 243, 190)), (m1, m2, (255, 230, 200)), (m2, RC, (255, 180, 215))]:
    d.line([a, b], fill=c + (60,), width=22); d.line([a, b], fill=c + (230,), width=4)
luz = luz.filter(ImageFilter.GaussianBlur(1.2)); bg.alpha_composite(luz)
p = Image.open(prot).convert("RGBA"); p = p.crop(p.getbbox()); p = alt(p, 110); bg.alpha_composite(p, (330 - p.width // 2, CHAO - 110))
fr = Image.open(f"{b8}/fase1_v008c_sala_frente_s29_00001_.png").convert("RGB").resize((1280, 720), Image.LANCZOS)
f = np.asarray(fr).astype(float); al = np.clip(1 - (f[..., 2] - np.maximum(f[..., 0], f[..., 1]) - 20) / 40, 0, 1)
fr = Image.fromarray(np.dstack([f.astype(np.uint8), (al * 255).astype(np.uint8)]), "RGBA"); bg.alpha_composite(fr)
d = ImageDraw.Draw(bg)
try: fn = ImageFont.truetype("DejaVuSans.ttf", 15)
except Exception: fn = ImageFont.load_default()
for (x, y, t) in [(430, CHAO + 18, "ESPELHO 1 · pedestal fixo, moldura gira no pino"), (760, topo2 - 24, "ESPELHO 2 · mesmo modelo, sobre coluna"), (1120, 150, "DISCO"), (330, CHAO + 52, "protagonista 110 px")]:
    w = d.textlength(t, font=fn); d.rectangle([x - w / 2 - 6, y - 3, x + w / 2 + 6, y + 19], fill=(15, 10, 12, 200)); d.text((x - w / 2, y), t, font=fn, fill=(255, 230, 170))
bg.convert("RGB").save(out); print(out, m1, m2)
