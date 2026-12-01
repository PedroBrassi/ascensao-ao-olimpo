"""Converte as saídas do ComfyUI (Ascensao_Camadas) em camadas prontas para o jogo.

Uso: python processar_camadas.py <saida_comfy> <drive_03_cenarios> <pasta_versoes> <projeto_godot>
- L1_ceu / L1_fundo: opaco, 1280x720.
- L2_meio / L3_frente: chroma key recortado (recortar_magenta.py), 1280x720 RGBA.
- <fase>_piso: recortado ao conteúdo, largura 1280.
Destinos: Drive/03_cenarios/fase_XX/camadas/, <pasta_versoes>/cenarios/<fase>/v001/ (use Drive/03_cenarios/_versoes;
até 29/11 era Drive/06_prontos_para_o_jogo, hoje em Drive/_arquivo/06_prontos_ate_29-11),
Projeto/assets/cenario/<fase>/ e uma prévia por área em Drive/03_cenarios/fase_XX/camadas/previa_<area>.jpg.
"""
import sys, os, glob, shutil, subprocess
from PIL import Image

saida, d03, d06, proj = sys.argv[1:5]
AQUI = os.path.dirname(os.path.abspath(__file__))
FASE = {"area03": "ares", "area04": "ares", "area05": "hades", "area06": "hades", "area07": "poseidon", "area08": "poseidon", "area09": "zeus", "area10": "zeus"}
PASTA = {"ares": "fase_02_ares", "hades": "fase_03_hades", "poseidon": "fase_04_poseidon", "zeus": "fase_05_zeus"}


COR = {"ares": "verde", "zeus": "verde", "hades": "magenta", "poseidon": "magenta"}


def recorta(ent, sai, *extra):
    subprocess.run([sys.executable, "-I", os.path.join(AQUI, "recortar_magenta.py"), ent, sai, *extra], check=True)


def destinos(fase, nome, tmp):
    for d in (os.path.join(d03, PASTA[fase], "camadas"), os.path.join(d06, fase, "v001"), os.path.join(proj, "assets", "cenario", fase)):
        os.makedirs(d, exist_ok=True); shutil.copy(tmp, os.path.join(d, nome + ".png"))


tmpdir = "/tmp/proc_camadas"; os.makedirs(tmpdir, exist_ok=True)
por_area = {}
for f in sorted(glob.glob(os.path.join(saida, "*_00001_.png"))):
    base = os.path.basename(f).replace("_00001_.png", "")
    if base.endswith("_verde"):
        base = base[:-6]
    elif os.path.exists(f.replace("_00001_.png", "_verde_00001_.png")):
        continue  # versão magenta substituída pela verde
    tmp = os.path.join(tmpdir, base + ".png")
    if base.endswith("_piso"):
        fase = base[:-5]
        recorta(f, tmp, "--corte_vazio", "--largura", "1280", "--cor", COR[fase]); destinos(fase, "piso", tmp); print("piso", fase); continue
    area = base.split("_")[0]; fase = FASE[area]
    if "_L1_" in base:
        Image.open(f).convert("RGB").resize((1280, 720), Image.LANCZOS).save(tmp)
    else:
        recorta(f, tmp, "--largura", "1280", "--altura", "720", "--cor", COR[fase])
    destinos(fase, base, tmp); por_area.setdefault(area, []).append(tmp); print(base)

for area, fs in por_area.items():
    fase = FASE[area]; fs = sorted(fs)
    c = Image.new("RGBA", (1280, 720), (0, 0, 0, 255))
    for f in [x for x in fs if "_L3_" not in x]:
        c.alpha_composite(Image.open(f).convert("RGBA"))
    piso = os.path.join(tmpdir, fase + "_piso.png")
    if os.path.exists(piso):  # mesma posição da arena (chão em y=574, x 190..1120)
        p = Image.open(piso).convert("RGBA"); esc = 930 / p.width
        p = p.resize((930, round(p.height * esc))); c.alpha_composite(p, (190, 570))
    for f in [x for x in fs if "_L3_" in x]:
        c.alpha_composite(Image.open(f).convert("RGBA"))
    c.convert("RGB").save(os.path.join(d03, PASTA[fase], "camadas", f"previa_{area}.jpg"), quality=85)
