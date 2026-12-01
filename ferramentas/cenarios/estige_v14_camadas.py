"""Estige v14: peças do ComfyUI em chave verde → PNG com alfa recortado (poste, poste com os elos, base e haste da alavanca).
Imprime o tamanho e os pontos de encaixe medidos na textura:
  poste: centro da argola (pixels escuros de ferro do lado esquerdo, na faixa da cinta) e a linha da base;
  base: centro do encaixe do eixo (o cubo de bronze no topo); haste: pé (encaixe) e topo (cristal).
Uso: python estige_v14_camadas.py <pasta_saida_comfy> <pasta_assets>
"""
import sys, json
import numpy as np
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
PECAS = {"estige_poste_v14": "v14b_poste_verde", "estige_poste_elos_v14": "v14b_poste_elos_verde",
         "estige_alavanca_base_v14": "v14b_alavanca_base_verde", "estige_alavanca_haste_v14": "v14_alavanca_haste_verde"}
med = {}
for nome, arq in PECAS.items():
    try:
        a = np.array(Image.open(f"{src}/{arq}_00001_.png").convert("RGB")).astype(float)
    except FileNotFoundError:
        print("falta", arq); continue
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    dom = g - np.maximum(r, b)
    alfa = 1.0 - np.clip((dom - 14.0) / 36.0, 0.0, 1.0)
    g2 = np.minimum(g, np.maximum(r, b) * 1.02)   # tira o verde que vaza nas bordas
    im = Image.fromarray(np.dstack([r, g2, b, alfa * 255.0]).clip(0, 255).astype(np.uint8), "RGBA")
    bb = im.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox()
    im = im.crop(bb); im.save(f"{dst}/{nome}.png")
    x = np.array(im).astype(float); h, w = x.shape[:2]; op = x[..., 3] > 160
    m = {"tam": [w, h]}
    if nome == "estige_alavanca_haste_v14":
        cols = np.nonzero(op[int(h * 0.9):].any(axis=0))[0]
        m["pe"] = [float(cols.mean()), float(h - 1)]; m["topo"] = [float(np.nonzero(op[0])[0].mean()), 0.0]
    elif nome == "estige_alavanca_base_v14":
        # cubo de bronze: pixels quentes (r > b + 30) no terço de cima
        cima = x[: h // 3]; q = (cima[..., 0] - cima[..., 2] > 30) & (cima[..., 3] > 160)
        ys, xs = np.nonzero(q); m["eixo"] = [float(xs.mean()), float(ys.mean())] if len(xs) else None
    else:
        # argola: ferro marrom-escuro na metade esquerda, entre 25% e 60% da altura
        faixa = x[int(h * 0.25): int(h * 0.6), : w // 2]
        q = (faixa[..., 0] - faixa[..., 2] > 18) & (faixa[..., 3] > 160) & (faixa[..., :3].sum(axis=2) < 420)
        ys, xs = np.nonzero(q)
        if len(xs):
            xe = np.percentile(xs, 3)   # a argola é o ferro mais à esquerda
            sel = xs < xe + 0.12 * w
            m["argola"] = [float(xs[sel].mean()), float(ys[sel].mean() + int(h * 0.25))]
    med[nome] = m
print(json.dumps(med, indent=1))
