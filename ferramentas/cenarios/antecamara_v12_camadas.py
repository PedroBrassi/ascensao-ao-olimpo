"""Antecâmara v12: camadas pintadas a partir do ComfyUI (Ascensao_V12).
- fundo: v12_ante_aberta_s23 (mesma composição do antecamara_fundo, com o vão aberto e a seteira vazia) → 1280×720
- grade: v12_ante_grade_s61 em chave verde → PNG com alfa, recortado no contorno
- engrenagem: v12_ante_engrenagem_s23 em chave verde → PNG com alfa, recortado e quadrado
Chave por dominância do verde (os vãos entre as barras e entre os raios são fechados: a busca a partir da borda não
alcança), com despill nas bordas. Uso: python antecamara_v12_camadas.py <pasta_saida_comfy> <pasta_assets>
"""
import sys
import numpy as np
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]


def chave_verde(caminho):
    a = np.array(Image.open(caminho).convert("RGB")).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    dom = g - np.maximum(r, b)            # quanto o verde passa dos outros canais
    alfa = 1.0 - np.clip((dom - 18.0) / 40.0, 0.0, 1.0)
    g2 = np.minimum(g, np.maximum(r, b) * 1.02)   # despill
    out = np.dstack([r, g2, b, alfa * 255.0]).clip(0, 255).astype(np.uint8)
    im = Image.fromarray(out, "RGBA")
    bb = im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    return im.crop(bb)


fundo = Image.open(f"{src}/v12_ante_aberta_s23_00001_.png").convert("RGB").resize((1280, 720), Image.LANCZOS)
# um buraco escuro que o ComfyUI deixou no pé da parede, embaixo da seteira: coberto com as pedras vizinhas
fundo.paste(fundo.crop((881, 532, 906, 583)), (854, 532))
fundo.save(f"{dst}/antecamara_fundo_v12.png")
grade = chave_verde(f"{src}/v12_ante_grade_s61_00001_.png")
grade.save(f"{dst}/antecamara_grade_v12.png")
eng = chave_verde(f"{src}/v12_ante_engrenagem_s23_00001_.png")
lado = max(eng.size)
q = Image.new("RGBA", (lado, lado), (0, 0, 0, 0)); q.paste(eng, ((lado - eng.width) // 2, (lado - eng.height) // 2))
q.resize((256, 256), Image.LANCZOS).save(f"{dst}/antecamara_engrenagem_v12.png")
print("fundo", fundo.size, "grade", grade.size, "engrenagem", q.size)
