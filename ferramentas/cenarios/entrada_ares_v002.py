"""Entrada da fortaleza de Ares (fase 2, v002): pós-processo das camadas recortadas (chave verde).
O despill do verde deixa o ferro cinza-escuro arroxeado; aqui o roxo vira cinza neutro (não mexe em fogo nem estandartes).
Uso: python -I entrada_ares_v002.py <Projeto>"""
import sys, numpy as np
from PIL import Image
P = sys.argv[1] + "/assets/cenario/ares/"
ORIG = str(__import__("pathlib").Path(__file__).resolve().parents[2] / "producao" / "originais" / "assets") + "/"  # arte-fonte fora do jogo
def _cam(nome):  # entrada_frente.png saiu do jogo (v010) e virou arte-fonte
    return ORIG + "cenario/ares/" + nome if nome == "entrada_frente.png" else P + nome


for nome in ("entrada_meio.png", "entrada_frente.png"):
    a = np.asarray(Image.open(_cam(nome))).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    roxo = np.clip(np.minimum(r - g, b - g) / 25.0, 0, 1) * (b > g * 1.02)
    cinza = (r + g + b) / 3.0
    for c in range(3): a[..., c] = a[..., c] * (1 - roxo) + cinza * roxo * [1.02, 1.0, 0.98][c]
    Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA").save(_cam(nome))
print("ok")
