"""Recorta o fundo de cor sólida (chroma key) gerado pelo Flux e salva PNG RGBA.

Uso: python recortar_magenta.py entrada.png saida.png [--borda topo|todas] [--largura 1280] [--corte_vazio]
- a cor-chave é MEDIDA na borda da imagem (o Flux não pinta a cor exata pedida);
- alfa pela distância RGB à cor-chave (transição macia entre t0 e t1);
- erosão de 1 px, suavização e remoção do reflexo da cor-chave nas bordas (despill);
- --corte_vazio recorta a área totalmente transparente (pisos/objetos).
Cores-chave por fase: Ares e Zeus = verde #00FF00; Hades e Poseidon = magenta #FF00FF; Santuário de Afrodite = azul #0000FF.
"""
import argparse
import numpy as np
from PIL import Image, ImageFilter

ap = argparse.ArgumentParser()
ap.add_argument("ent"); ap.add_argument("sai")
ap.add_argument("--borda", default="todas")
ap.add_argument("--largura", type=int, default=0); ap.add_argument("--altura", type=int, default=0)
ap.add_argument("--t0", type=float, default=40); ap.add_argument("--t1", type=float, default=95)
ap.add_argument("--corte_vazio", action="store_true")
ap.add_argument("--cor", default="", help="verde|magenta|azul: procura essa cor-chave nas bordas")
a = ap.parse_args()

im = np.asarray(Image.open(a.ent).convert("RGB")).astype(np.float32)
h, w, _ = im.shape
amostra = im[:6].reshape(-1, 3) if a.borda == "topo" else np.concatenate(
    [im[:6].reshape(-1, 3), im[:, :6].reshape(-1, 3), im[:, -6:].reshape(-1, 3)])
med = np.median(amostra, 0)
# fica só com a moda (pixels de borda próximos da mediana) para não contar objetos que tocam a borda
perto = amostra[np.linalg.norm(amostra - med, axis=1) < 60]
chave = np.median(perto, 0) if len(perto) > 50 else med
if a.cor:  # usa só os pixels de borda que parecem a cor-chave pedida (ignora objetos que tocam a borda)
    bordas = np.concatenate([im[:6].reshape(-1, 3), im[-6:].reshape(-1, 3), im[:, :6].reshape(-1, 3), im[:, -6:].reshape(-1, 3)])
    R, G, B = bordas[:, 0], bordas[:, 1], bordas[:, 2]
    if a.cor == "verde": ok = (G > R + 70) & (G > B + 70)
    elif a.cor == "azul": ok = (B > R + 70) & (B > G + 70)
    else: ok = (R > G + 70) & (B > G + 40)
    if ok.sum() > 50: chave = np.median(bordas[ok], 0)
d = np.linalg.norm(im - chave, axis=2)
alfa = np.clip((d - a.t0) / (a.t1 - a.t0), 0, 1)
A = Image.fromarray((alfa * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.7))
alfa = np.asarray(A).astype(np.float32) / 255.0
# chave saturada (verde): transparência também pelo "excesso" da cor-chave, desfazendo a mistura
cn = chave / 255.0; rgb = im / 255.0
dom = int(np.argmax(cn)); outros = [i for i in range(3) if i != dom]
if cn[dom] - cn[outros].max() > 0.3:
    ek = cn[dom] - cn[outros].max()
    e = rgb[..., dom] - rgb[..., outros].max(axis=2)
    a_exc = 1.0 - np.clip(e / ek, 0, 1)
    alfa = np.minimum(alfa, a_exc)
    am = np.maximum(alfa, 0.05)[..., None]
    rgb = np.clip((rgb - (1 - am) * cn) / am, 0, 1)          # desmistura: C = a*F + (1-a)*K
    lim = rgb[..., outros].max(axis=2)
    rgb[..., dom] = np.minimum(rgb[..., dom], lim + 0.03)    # tira o reflexo restante
else:                                                        # magenta: R e B altos, G baixo
    lim = rgb[..., 1] + 0.10
    for c in (0, 2):
        rgb[..., c] = np.where(alfa < 0.98, np.minimum(rgb[..., c], np.maximum(lim, rgb[..., c] * alfa)), rgb[..., c])
o = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), alfa]) * 255).astype(np.uint8), "RGBA")
if a.corte_vazio:
    bb = o.getchannel("A").point(lambda v: 255 if v > 10 else 0).getbbox()
    if bb: o = o.crop(bb)
if a.largura and a.altura:
    o = o.resize((a.largura, a.altura), Image.LANCZOS)
elif a.largura:
    o = o.resize((a.largura, round(o.height * a.largura / o.width)), Image.LANCZOS)
o.save(a.sai)
print(a.sai, o.size, "chave", chave.round())
