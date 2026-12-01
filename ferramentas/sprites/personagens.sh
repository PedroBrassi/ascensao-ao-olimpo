#!/usr/bin/env bash
# Configuração de render de cada personagem (fonte única). Uso:
#   PY=python3.13-com-bpy DRIVE=".../Projeto - CG/Drive" ./personagens.sh <nome> [anims]
# Saída: render/<nome>  →  depois pack_godot.py para Drive/02_personagens/pacotes/<nome>/<versão>
# (até 29/11 ia para Drive/06_prontos_para_o_jogo/personagens, hoje em Drive/_arquivo/06_prontos_ate_29-11;
#  o 06_prontos_para_o_jogo atual é a cópia exata de Projeto/assets da entrega)
set -e
cd "$(dirname "$0")"
P="$DRIVE/02_personagens"
RANGES="chop:26:78:3,defeat_03:0:134:5"
case "$1" in
  protagonista) GLB="$P/00_principal/tripo/v002/protagonista.glb"; ARGS=(--arma "$P/00_principal/tripo/v002/espada_pivo_no_cabo.glb");
                DEFEAT_GLB="$P/00_principal/tripo/v002/protagonista_derrota.glb"; ANIMS="idle,walk,run,jump,chop,hit_to_body_01"
                PACK="idle:parado,walk:andar,run:correr,jump:pular,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v002 ;;
  # Formas do herói (reforma): mesmo rig e animações; peças presas aos ossos por --poses (ver docs/PROMPTS.md).
  protagonista_hades) GLB="$P/00_principal/tripo/v002/protagonista.glb"; DEFEAT_GLB="$P/00_principal/tripo/v002/protagonista_derrota.glb"
                export ACESS_DIR="$P/00_principal/tripo/reforma_v001" ACESS_LADO=Right OMBREIRA_ESC=0.20 BRACADEIRA_ESC=0.13
                ARGS=(--arma "$ACESS_DIR/reforma_espada_hades_v001.glb" --pivo 0.5,0.5,0.1 --eixo z --poses "$PWD/acessorios_hades.py")
                ANIMS="idle,walk,run,jump,chop,hit_to_body_01"; PACK="idle:parado,walk:andar,run:correr,jump:pular,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v001 ;;
  protagonista_poseidon) GLB="$P/00_principal/tripo/v002/protagonista.glb"; DEFEAT_GLB="$P/00_principal/tripo/v002/protagonista_derrota.glb"
                export ACESS_DIR="$P/00_principal/tripo/reforma_v002" ACESS_LADO=Right OMBREIRA_ESC=0.20 BRACADEIRA_ESC=0.13
                # espada da maré: mesmo tamanho e mesma altura de empunhadura da de Hades; o cabo fica em x=0,394 da caixa
                ARGS=(--arma "$ACESS_DIR/reforma_espada_mare_v002.glb" --pivo 0.394,0.5,0.1 --eixo z --poses "$PWD/acessorios_poseidon.py")
                ANIMS="idle,walk,run,jump,chop,hit_to_body_01"; PACK="idle:parado,walk:andar,run:correr,jump:pular,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v002 ;;
  afrodite) GLB="$P/fase_01_afrodite/afrodite/tripo/v001/afrodite.glb"; RANGES="cast_a_spell:0:129:4,defeat_03:0:134:5"
            ARGS=(--arma "$P/fase_01_afrodite/afrodite/tripo/v001/afrodite_crescente_base_v01.glb" --pivo 0.08,0.5,0.5 --eixo x --arma_tam 0.38 --arma_ang_extra 0)
            ANIMS="idle,walk,cast_a_spell,hit_to_body_01,defeat_03"; PACK="idle:parado,walk:andar,cast_a_spell:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v001 ;;
  ares) D="$P/fase_02_ares/ares/tripo/v001"; GLB="$D/ares.glb"
        ARGS=(--arma "$D/ares_lanca_base_v01.glb" --pivo 0.5,0.5,0.35 --eixo z --arma_tam 0.95 --arma_ang_extra -10 --arma2 "$D/ares_escudo_base_v01.glb" --escudo2 --arma2_tam 0.42)
        ANIMS="idle,walk,chop,hit_to_body_01,defeat_03"; PACK="idle:parado,walk:andar,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v001 ;;
  hades) D="$P/fase_03_hades/hades/tripo/v001"; GLB="$D/hades.glb"
         ARGS=(--arma "$D/hades_machado_base_v01.glb" --pivo 0.2 --eixo pca --arma_tam 0.8 --arma_ang_extra -10)
         ANIMS="idle,walk,chop,hit_to_body_01,defeat_03"; PACK="idle:parado,walk:andar,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v001 ;;
  poseidon) D="$P/fase_04_poseidon/poseidon/tripo/v001"; GLB="$D/poseidon.glb"
            ARGS=(--yaw 0 --arma "$D/poseidon_tridente_base_v01.glb" --pivo 0.3 --eixo pca --arma_tam 1.0 --arma_ang_extra -10)
            ANIMS="idle,walk,chop,hit_to_body_01,defeat_03"; PACK="idle:parado,walk:andar,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v002 ;;
  zeus) D="$P/fase_05_zeus/zeus/tripo/v001"; GLB="$D/zeus.glb"
        ARGS=(--arma "$D/zeus_cajado_base_v01.glb" --pivo 0.5,0.5,0.35 --eixo z --arma_tam 0.9 --arma_ang_extra -10)
        ANIMS="idle,walk,chop,hit_to_body_01,defeat_03"; PACK="idle:parado,walk:andar,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v001 ;;
  # Inimigos comuns (Tripo imagem→3D, ver docs/PROMPTS.md). A arma já vem modelada no corpo, exceto o espartano,
  # que recebe a espada do protagonista na mão (a dele fica presa ao cinto).
  inimigo_ares) GLB="$P/fase_02_ares/inimigo_espartano_brasas/tripo/v001/inimigo_ares.glb"; ARGS=(--arma "$P/00_principal/tripo/v002/espada_pivo_no_cabo.glb")
                ANIMS="idle,walk,chop,hit_to_body_01,defeat_03"; PACK="idle:parado,walk:andar,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v001 ;;
  inimigo_hades) GLB="$P/fase_03_hades/inimigo_alma_acorrentada/tripo/v001/inimigo_hades.glb"; ARGS=()
                 ANIMS="idle,walk,chop,hit_to_body_01,defeat_03"; PACK="idle:parado,walk:andar,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v001 ;;
  inimigo_poseidon) GLB="$P/fase_04_poseidon/inimigo_marinheiro_afogado/tripo/v001/inimigo_poseidon.glb"; ARGS=()
                    ANIMS="idle,walk,chop,hit_to_body_01,defeat_03"; PACK="idle:parado,walk:andar,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v001 ;;
  inimigo_zeus) GLB="$P/fase_05_zeus/inimigo_sentinela_celestial/tripo/v001/inimigo_zeus.glb"; ARGS=()
                ANIMS="idle,walk,chop,hit_to_body_01,defeat_03"; PACK="idle:parado,walk:andar,chop:atacar,hit_to_body_01:dano,defeat_03:derrota"; VER=v001 ;;
  *) echo "personagem desconhecido: $1"; exit 1 ;;
esac
ANIMS="${2:-$ANIMS}"
OUT="${RENDER:-$HOME/render}/$1"
if [[ "$1" == protagonista* ]] && [[ "$ANIMS" == *defeat_03* ]]; then
  ANIMS="${ANIMS//,defeat_03/}"; ANIMS="${ANIMS//defeat_03,/}"; [ "$ANIMS" = defeat_03 ] && ANIMS=""
  "$PY" -I render_sprites.py -- "$DEFEAT_GLB" "$OUT.derrota" "${ARGS[@]}" --anims defeat_03 --range "$RANGES" --ref_anim defeat_03
  rm -rf "$OUT/defeat_03"; mkdir -p "$OUT"; cp -r "$OUT.derrota/defeat_03" "$OUT/"
fi
[ -n "$ANIMS" ] && "$PY" -I render_sprites.py -- "$GLB" "$OUT.tmp" "${ARGS[@]}" --anims "$ANIMS" --max 48 --range "$RANGES" && \
  mkdir -p "$OUT" && for a in ${ANIMS//,/ }; do rm -rf "$OUT/$a"; cp -r "$OUT.tmp/$a" "$OUT/"; done
# manifesto consolidado a partir das pastas presentes
"$PY" -I - "$OUT" <<'PYEOF'
import sys, os, json
out = sys.argv[1]
anims = {d: {'quadros': len([f for f in os.listdir(os.path.join(out, d)) if f.endswith('.png')]), 'loop': d in ('idle', 'walk', 'run')}
         for d in sorted(os.listdir(out)) if os.path.isdir(os.path.join(out, d))}
json.dump({'size': 256, 'fps': 12, 'pes_px': 16, 'anims': anims}, open(os.path.join(out, 'manifest.json'), 'w'), indent=2)
PYEOF
DEST="$DRIVE/02_personagens/pacotes/$1/$VER"
rm -rf "$DEST"; "$PY" -I pack_godot.py "$OUT" "$DEST" "res://assets/characters/$1" "$PACK"
