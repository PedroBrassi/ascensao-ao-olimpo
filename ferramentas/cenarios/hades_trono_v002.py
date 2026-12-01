"""Câmara do trono de Hades (fase 3, v002): tratamento das camadas existentes para dar identidade e leitura.
- o verde-vivo do fundo (cascatas, chamas, brilhos) vira azul-frio e perde saturação: o verde fica só para os
  ataques de Hades (correntes, arco do machado) e para o que é interativo;
- tudo escurece um pouco, menos o trono (ponto focal ao fundo, atrás de Hades);
- a frente (estante e Cérbero) vira quase silhueta, emoldurando a cena.
Uso: python -I hades_trono_v002.py <Projeto>"""
import sys, numpy as np, colorsys
from PIL import Image
P = sys.argv[1] + "/assets/cenario/hades/"
ORIG = str(__import__("pathlib").Path(__file__).resolve().parents[2] / "producao" / "originais" / "assets") + "/"  # arte-fonte fora do jogo
a = np.asarray(Image.open(ORIG + "cenario/hades/area06_L1_fundo.png").convert("RGB")).astype(np.float32) / 255.0
r, g, b = a[..., 0], a[..., 1], a[..., 2]
mx = a.max(-1); mn = a.min(-1); sat = (mx - mn) / np.maximum(mx, 1e-4)
verde = np.clip((g - np.maximum(r, b)) / 0.12, 0, 1) * np.clip(sat / 0.25, 0, 1)
lum = (a * [0.3, 0.59, 0.11]).sum(-1, keepdims=True)
frio = lum * np.array([0.78, 0.95, 1.18])          # mesmo brilho, tom azul-frio
novo = a * (1 - verde[..., None] * 0.85) + frio * (verde[..., None] * 0.85)
novo = novo * 0.86 + lum * 0.14 * np.array([0.9, 0.95, 1.05])   # menos saturado no geral
h, w = a.shape[:2]; y, x = np.mgrid[0:h, 0:w]
foco = np.exp(-(((x - 640) / 230.0) ** 2 + ((y - 230) / 210.0) ** 2))   # trono
escurecer = 0.64 + 0.36 * foco
novo = novo * escurecer[..., None]
Image.fromarray((np.clip(novo, 0, 1) * 255).astype(np.uint8)).save(P + "trono_fundo.png")
f = np.asarray(Image.open(ORIG + "cenario/hades/area06_L3_frente.png").convert("RGBA")).astype(np.float32)
f[..., :3] = f[..., :3] * 0.42 + np.array([8, 12, 16]) * 0.58 * (f[..., :3].mean(-1, keepdims=True) / 255.0)
Image.fromarray(f.clip(0, 255).astype(np.uint8), "RGBA").save(P + "trono_frente.png")
print("ok")
