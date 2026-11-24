"""Santuário de Afrodite (fase 1, v006): camadas finais a partir das edições Flux do conceito C_s7
(prompts/fase1_v006_santuario_camadas.json; chave azul #0000FF recortada por recortar_magenta.py).
- santuario_ceu.png    céu e mar de nuvens (opaco, paralaxe)
- santuario_meio.png   arquitetura + chão (parado: o chão não desliza sob os pés), com uma faixa
                       levemente escurecida/dessaturada na altura dos personagens (contraste com Afrodite e a esfera)
- santuario_frente.png roseiras dos cantos (na frente dos personagens)
- braseiro.png         braseiro de bronze sem chama (a chama é animada na Godot)
Uso: python -I santuario_v006.py <ceu_original.png> <pasta_recortes> <Projeto>"""
import sys, numpy as np
from PIL import Image
CEU, R, P = sys.argv[1], sys.argv[2], sys.argv[3]; S = P + "/assets/cenario/afrodite/"
Image.open(CEU).convert("RGB").resize((1280, 720), Image.LANCZOS).save(S + "santuario_ceu.png")
m = np.asarray(Image.open(R + "/L2.png")).astype(np.float32)
y = np.arange(720)[:, None]; x = np.arange(1280)[None, :]
def rampa(v, a, b): return np.clip((v - a) / (b - a), 0, 1)
faixa = rampa(y, 360, 450) * (1 - rampa(y, 560, 580)) * rampa(x, 150, 260) * (1 - rampa(x, 1020, 1130))
k = faixa[..., None]
rgb = m[..., :3]; lum = (rgb * [0.299, 0.587, 0.114]).sum(-1, keepdims=True)
rgb = rgb * (1 - 0.28 * k) + lum * 0.28 * k       # dessatura
rgb = rgb * (1 - 0.2 * k) + np.array([60, 30, 55]) * 0.2 * k * 0.4  # escurece puxando para violeta
m[..., :3] = rgb
Image.fromarray(m.clip(0, 255).astype(np.uint8), "RGBA").save(S + "santuario_meio.png")
Image.open(R + "/L3.png").save(S + "santuario_frente.png")
b = Image.open(R + "/braseiro.png"); b.resize((round(b.width * 300 / b.height), 300), Image.LANCZOS).save(S + "braseiro.png")
print("ok")
