"""Nivela os efeitos sonoros: compressão leve + ganho até um volume médio-alvo, com limitador (pico <= -1 dB).
Alvos por categoria (dB de volume médio): avisos -13, golpes/dano -15, ações -17, ambiente/UI -19.
Uso: python3 nivelar_sfx.py <pasta_entrada> <pasta_saida>"""
import os, re, subprocess, sys
ALVO = {"aviso_carga": -13, "raio_aviso": -13, "raio_queda": -15, "golpe_inimigo": -15, "jogador_dano": -14, "espada_golpe": -16,
        "acerto": -15, "projetil_disparo": -16, "projetil_impacto": -16, "inimigo_derrota": -17, "selo_absorver": -16, "vitoria": -17,
        "derrota": -17, "portal_abre": -17, "checkpoint": -17, "pulo": -18, "aterrissar": -18, "passo": -19,
        "ui_confirmar": -19, "ui_navegar": -19, "ui_pausa": -19}
def medir(f, filtro=""):
    o = subprocess.run(["ffmpeg", "-hide_banner", "-i", f, "-af", (filtro + "," if filtro else "") + "volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float(re.search(r"mean_volume: (-?[\d.]+)", o).group(1)), float(re.search(r"max_volume: (-?[\d.]+)", o).group(1))
ent, sai = sys.argv[1], sys.argv[2]; os.makedirs(sai, exist_ok=True)
for arq in sorted(os.listdir(ent)):
    if not arq.endswith(".ogg"): continue
    nome = arq[:-4]; alvo = ALVO.get(nome, -17); f = os.path.join(ent, arq)
    comp = "acompressor=threshold=-24dB:ratio=3:attack=3:release=80:makeup=1"
    m, _ = medir(f, comp)
    filtro = "%s,volume=%.1fdB,alimiter=limit=0.89:level=false" % (comp, alvo - m)
    out = os.path.join(sai, arq)
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", f, "-af", filtro, "-c:a", "libvorbis", "-q:a", "5", out], check=True)
    m2, p2 = medir(out)
    print("%-18s alvo %4d  -> médio %6.1f  pico %5.1f" % (nome, alvo, m2, p2))
