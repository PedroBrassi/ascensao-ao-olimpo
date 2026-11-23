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
| B | Camadas de parallax a partir do conceito aprovado (recorte de fundo) | — | pendente |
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
