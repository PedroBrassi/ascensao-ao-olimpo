# Cenários das fases — geração com ComfyUI (Flux 3 Klein)

Fluxo usado para criar os cenários das fases 2 a 5 (Ares, Hades, Poseidon, Zeus)
seguindo a identidade visual do cenário de Afrodite (fase 1).

## Identidade visual (herdada da fase 1)
- Pintura 2D digital estilo "jogo de fantasia", pinceladas suaves, iluminação quente/dramática.
- Composição de plataforma lateral 1280×720 em **5 camadas de parallax**:
  `01_ceu` (opaco) · `02_montanhas` · `03_meio` · `04_moldura` (colunas nas bordas + balaustrada) · `05_primeiro_plano`.
- Moldura: pilares grandes à esquerda e à direita, balaustrada/beirada embaixo, centro livre para a jogabilidade.
- Paleta por deus (mesmas cores do shader de essência):
  Afrodite rosa · Ares vermelho/bronze · Hades verde-espectral/teal · Poseidon azul/turquesa · Zeus dourado/roxo-tempestade.

## Como a geração funciona (sem usar a tela do usuário)
1. `Agents/ComfyUI_windows_portable/ComfyUI/custom_nodes/fila_por_arquivos.py` — nó criado para o projeto.
   Ao iniciar o ComfyUI ele vigia `Agents/_fila_comfy/pendentes/`. Cada `.json` (workflow formato API)
   é enviado ao servidor local e movido para `enviados/` (ou `erros/`, com o motivo em `.erro.txt`).
   Grava também `object_info.json` (nós disponíveis) e `status.json` (fila atual).
2. `ferramentas/cenarios/fila_comfy.py <jobs.json> <pendentes>` monta o workflow Flux 3 Klein
   (UNET `flux3-image-klein-int8-convrot`, CLIP `qwen3vl_4b_int8_convrot` tipo flux3, VAE `flux2-vae`,
   16 passos, cfg 1, euler/simple) com **ReferenceLatent** da imagem de referência de estilo.
3. Saída em `ComfyUI/output/Ascensao_Cenarios/`. As aprovadas são copiadas para
   `Drive/03_cenarios/fase_XX_<deus>/`.
- Requisito: o ComfyUI precisa estar aberto (`run_nvidia_gpu.bat`). ~85 s por imagem 1536×864 na GPU local.

## Etapas
| Etapa | O quê | Prompts | Situação |
|---|---|---|---|
| A | Conceitos v001 com referência de Afrodite (rejeitado: copiava o template) | `prompts/conceitos_v001.json` | descartado |
| A2 | Conceitos v002 por fase, só pela temática do deus, sem referência, 2 opções por área, entregue fase por fase | `prompts/<deus>_v002.json` (+ edições v003) | **concluída e aprovada** |
| B | Camadas a partir das imagens aprovadas (edição Flux + recorte por cor) | `prompts/camadas_v001.json` (+ `camadas_teste_area03*.json`) | **concluída** (8 áreas + 4 pisos) |
| C | Piso/plataformas e importação nas arenas dos chefes | — | pendente |

Plano B (se os conceitos ficarem ruins): gerar elementos em 3D no Tripo e renderizar no Blender.

## Cenários aprovados (1536×864, `Drive/03_cenarios/fase_XX/aprovados/`)
| Área | Arquivo | Origem |
|---|---|---|
| 03 Campo de treinamento (Ares) | `area03_campo_de_treinamento.png` | ares_v002 A |
| 04 Arena de Ares | `area04_arena_de_ares.png` | ares_v002 B |
| 05 Margens do Estige (Hades) | `area05_margens_do_estige.png` | hades_v002 05A + edição sem almas (v003) |
| 06 Trono de Hades | `area06_trono_de_hades.png` | hades_v002 06A |
| 07 Ruínas alagadas (Poseidon) | `area07_ruinas_alagadas.png` | poseidon_v002 07B |
| 08 Atlântida | `area08_atlantida.png` | poseidon_v002 08A + edição arquitetura grega (v003) |
| 09 Subida ao Olimpo (Zeus) | `area09_subida_ao_olimpo.png` | zeus_v002 09A |
| 10 Trono de Zeus | `area10_trono_de_zeus.png` | zeus_v002 10A + edição trono vazio (v003) |

Edições pontuais: a própria imagem vai como ReferenceLatent e o prompt pede só a mudança ("Keep everything else identical").

## Etapa B — camadas, piso e paralaxe
Todas as áreas do jogo são **telas fixas 1280×720** (como Afrodite). Cada área recebe:
- `L1_ceu` (cenas abertas: 03, 04, 07, 09, 10) ou `L1_fundo` (cenas fechadas: 05, 06, 08) — opaco;
- `L2_meio` (só nas cenas abertas) — o cenário sem o céu e sem os objetos de borda, recortado;
- `L3_frente` — objetos das bordas, desenhados **na frente** do personagem (papel das colunas de Afrodite); a área 10 não tem;
- `piso.png` da fase — faixa de chão onde o personagem pisa (y = 574 na arena, largura 930 px).

Como é feito (sem desenhar à mão):
1. Edição Flux por referência da imagem aprovada: "só o céu", "sem o céu e sem os objetos de borda" e "só os objetos de borda", com o resto pintado de uma **cor-chave sólida**.
2. Cor-chave longe da paleta do deus: **verde** em Ares e Zeus, **magenta** em Hades e Poseidon (o rosa do Flux se confundia com o vermelho de Ares).
3. `ferramentas/cenarios/recortar_magenta.py`: mede a cor-chave real na borda (o Flux nunca pinta o valor exato), alfa pela distância de cor, desmistura (fumaça e bordas semitransparentes ficam sem reflexo da cor-chave).
4. `ferramentas/cenarios/processar_camadas.py`: recorta, redimensiona e copia para `Drive/03_cenarios/fase_XX/camadas/`, `<pasta_versoes>/cenarios/<fase>/v001/` (até 29/11 era `Drive/06_prontos_para_o_jogo`, hoje em `Drive/_arquivo/06_prontos_ate_29-11`) e `Projeto/assets/cenario/<fase>/`, além de uma prévia composta por área.

Na Godot (`scripts/arena_chefe.gd`): `fundos` (camadas de trás), `primeiro_plano` (L3), `piso`, e **paralaxe leve guiada pela posição do jogador** (`paralaxe` por camada, `paralaxe_frente`), porque a câmera é fixa; as camadas são ampliadas o suficiente para não mostrar borda. Sem `paralaxe`, o comportamento antigo (Afrodite) é mantido.
