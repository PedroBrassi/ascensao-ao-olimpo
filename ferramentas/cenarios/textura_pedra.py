"""Textura de pedra contínua (sem emenda), sem luz pintada: ruído filtrado por FFT (várias escalas) + manchas e
pontos. Uso: textura_pedra.py <saida.png> <r> <g> <b> [semente]  (cor média 0–1)."""
import sys
import numpy as np
from PIL import Image
N = 512
saida, cor = sys.argv[1], np.array([float(x) for x in sys.argv[2:5]])
rng = np.random.default_rng(int(sys.argv[5]) if len(sys.argv) > 5 else 1)
f = np.fft.fftfreq(N)
fx, fy = np.meshgrid(f, f); r = np.sqrt(fx ** 2 + fy ** 2) + 1e-6
def ruido(expo, corte):
    esp = np.fft.fft2(rng.standard_normal((N, N))) / r ** expo * np.exp(-(r / corte) ** 2)
    v = np.real(np.fft.ifft2(esp)); return (v - v.mean()) / v.std()
base = 0.55 * ruido(1.0, 0.08) + 0.3 * ruido(0.6, 0.3) + 0.15 * rng.standard_normal((N, N))
manchas = np.clip(ruido(1.4, 0.03), 0, None) * 0.35
v = 1.0 + 0.16 * base - 0.18 * manchas
pontos = rng.random((N, N)) > 0.995
v[pontos] *= 0.7
img = np.clip(v[..., None] * cor[None, None, :], 0, 1)
Image.fromarray((img * 255).astype(np.uint8)).save(saida)
print("ok", saida, img.mean(axis=(0, 1)))
