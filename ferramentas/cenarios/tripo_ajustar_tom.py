"""Ajusta o tom de um sprite renderizado do Tripo ao da arte que ele substitui (média e desvio por canal nos pixels
opacos), para a peça não destoar da pintura do cenário. Uso: python tripo_ajustar_tom.py <novo.png> <referencia.png> <saida.png> [forca=0.8]"""
import sys
import numpy as np
from PIL import Image
novo, ref, sai = sys.argv[1:4]; forca = float(sys.argv[4]) if len(sys.argv) > 4 else 0.8
a = np.array(Image.open(novo).convert("RGBA")).astype(np.float32)
r = np.array(Image.open(ref).convert("RGBA")).astype(np.float32)
ma = a[..., 3] > 128; mr = r[..., 3] > 128
out = a.copy()
for c in range(3):
    ca, cr = a[..., c][ma], r[..., c][mr]
    aj = (a[..., c] - ca.mean()) / max(ca.std(), 1.0) * cr.std() + cr.mean()
    out[..., c] = a[..., c] * (1 - forca) + aj * forca
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(sai)
print("tom: média antes", a[..., :3][ma].mean(0).round(1), "ref", r[..., :3][mr].mean(0).round(1), "depois", out[..., :3][ma].mean(0).round(1))
