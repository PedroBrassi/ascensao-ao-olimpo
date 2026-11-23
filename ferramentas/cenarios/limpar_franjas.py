"""Limpa franjas de chroma key nas camadas recortadas (L2/L3).
Uso: python limpar_franjas.py <png> [--franja magenta|verde] [--reforcar_verde]
- franja: cor complementar que sobrou na borda (fundo verde deixa franja magenta e vice-versa).
- Em pixels semitransparentes e na borda opaca (2 px da transparência) puxa a franja para o cinza local.
- Alpha < 24 vira 0 (névoa de recorte).
- --reforcar_verde: objetos verdes que ficaram translúcidos (corais de Poseidon) ganham opacidade.
Os originais continuam em Drive/03_cenarios/<fase>/camadas."""
import sys
import numpy as np
from PIL import Image

def borda(al, n=2):
    t = al < 10; m = np.zeros_like(t)
    for _ in range(n):
        a = t | m; m2 = np.zeros_like(t)
        m2[1:, :] |= a[:-1, :]; m2[:-1, :] |= a[1:, :]; m2[:, 1:] |= a[:, :-1]; m2[:, :-1] |= a[:, 1:]
        m |= m2
    return m & ~t

def main():
    p = sys.argv[1]; franja = "magenta"
    if "--franja" in sys.argv: franja = sys.argv[sys.argv.index("--franja") + 1]
    a = np.array(Image.open(p).convert("RGBA")).astype(np.float32)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    zona = ((al > 0) & (al < 250)) | borda(al)
    if franja == "magenta":
        exc = np.clip(np.minimum(r, b) - g, 0, None)
        m = zona & (exc > 12)
        r[m] -= exc[m] * 0.9; b[m] -= exc[m] * 0.9
        solto = (al < 200) & (r - g > 40) & (b - g > 40)  # manchas magenta soltas
    else:
        exc = np.clip(g - np.maximum(r, b), 0, None)
        m = zona & (exc > 12)
        g[m] -= exc[m] * 0.9
        solto = np.zeros_like(m)
    al[solto] = 0
    if "--reforcar_verde" in sys.argv:
        v = (al > 80) & (al < 250) & (g > r + 25) & (g > b + 25)
        al[v] = np.minimum(255, al[v] * 1.7)
    al[al < 24] = 0
    a[..., 0], a[..., 1], a[..., 2], a[..., 3] = r, g, b, al
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(p)
    print(p, "franja:", int(m.sum()), "soltos:", int(solto.sum()))

main()
