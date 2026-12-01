# Registro de prompts e configurações de criação

Toda criação (IA de imagem, Tripo, render, áudio) entra aqui: data, ferramenta, prompt/config e saída.

> **Caminhos finais (publicação, 01/12/2026).** As entradas abaixo citam os caminhos da época.
> - **O que está no jogo:** a cópia aprovada está no Drive, em `aprovado/` de cada pasta:
>   - `03_cenarios/fase_0X_*/aprovado`, `03_cenarios/portais/aprovado`, `03_cenarios/modelos_3d/aprovado`;
>   - `04_interface/aprovado`, `05_audio/aprovado`;
>   - `07_documentos/historia_ilustracoes/aprovado`;
>   - `02_personagens/fase_04_poseidon/aprovado/sprites_poseidon_reforma2`;
>   - a cópia inteira de `Projeto/assets` está em `06_prontos_para_o_jogo`.
> - **Arquivados:**
>   - `Drive/06_prontos_para_o_jogo/...` de antes de 01/12 está em `Drive/_arquivo/06_prontos_ate_29-11/...`;
>   - `02_personagens/_previas` foi para `02_personagens/_arquivo/_previas`;
>   - `03_cenarios/v004_estige_poseidon_zeus` e `v005_travessia_subida` foram para `03_cenarios/_arquivo/`.
> - **Imagens que saíram de `Projeto/assets`** e são usadas como referência:
>   - camadas antigas `area03_*`, `area06_L1/L3`, `area07_L3`;
>   - `arquivos_fundo`, `entrada_frente`, `piso_arena`, `arco*`;
>   - epílogos `e1`–`e5` originais.
>   - Todas estão em `producao/originais/assets/<mesmo caminho>`.
> - **Validação v12–v14:** `Drive/08_validacao/v12`, `v13`, `v14` e `publicacao_github`.

## Tripo3D — modelos (criados pelo grupo antes de 23/11)
| Data | Ativo | Prompt / origem | ID Tripo |
| --- | --- | --- | --- |
| 17/11 | Protagonista ("personagem masculino") | "a young male character with dark messy hair wearing ragged brown and w…" (texto truncado no slug do Tripo) | 6387ee84-3766-4845-ba6e-9f53994c6107 |
| 18/11 | Afrodite ("rainha") | não registrado | 5e049a4b-182f-4b60-9a16-b6a930d8e77e |
| 18/11 | Ares ("guerreiro") | não registrado | 72fb6716-ed53-4cff-a2b6-4d5abdfca5d2 |
| 18/11 | Hades ("dark knight") | não registrado | 9a3ae5c9-f436-42dd-94cf-7e1fc07929dc |
| 18/11 | Poseidon ("sea king") | não registrado | 2da8e069-8d55-4304-ac4d-672ce63a0c7c |
| 18/11 | Zeus ("deus grego") | não registrado | fd07a141-481e-466d-8b23-8a1390a84db2 |
| 18/11 | Armas: espada, crescente, lança, escudo, machado, tridente, cajado | não registrado | ver `README_AGENTS.md` §7 |

## Tripo3D — operações (23/11)
| Ativo | Operações | Créditos |
| --- | --- | --- |
| Protagonista | Retopologia triângulos, Malha Smart P1.0, 20 000 polígonos → Auto Rig humanoide Mixamo → predefinições: ocioso, caminhar, correr, pular, golpear, golpe_no_corpo_01, derrota_02 | 35 + 20 |
| Afrodite | Auto Rig humanoide Mixamo (sem retopologia, 29 200 faces) → predefinições: ocioso, caminhar, lançar_feitiço, golpe_no_corpo_01, derrota_02 | 20 |
| Ares | Auto Rig Mixamo (28 036 faces) → ocioso, caminhar, golpear, golpe_no_corpo_01, derrota_02 | 20 |
| Hades | Auto Rig Mixamo (28 550 faces) → mesmas predefinições do Ares | 20 |
| Poseidon | Auto Rig Mixamo (29 792 faces) → mesmas predefinições; modelo virado 90° (render com `--yaw 0`) | 20 |
| Zeus | Auto Rig Mixamo (28 332 faces) → mesmas predefinições (lançar_feitiço não aplicou) | 20 |

Exportação: GLB, textura 2k, Exportar Esqueleto = sim, Animação no Lugar = **não** (exceção: o primeiro export do protagonista usou "sim"; a derrota foi reexportada sem).

## Render de sprites (bpy 5.3)

Fonte única de parâmetros: `ferramentas/sprites/personagens.sh` (armas, pivô, eixo, tamanho, ângulo, yaw e intervalos). Arma no chão na derrota: maior eixo na horizontal, eixo médio inclinado 25° para a câmera.
Parâmetros comuns: 256×256, 12 fps, Cycles CPU 24 amostras, sol 5.0, mundo 1.0, ortográfica 1.3× altura, pés a 16 px.

```
# Protagonista v002
render_sprites.py -- protagonista.glb render/protagonista --arma espada_pivo_no_cabo.glb \
  --anims idle,walk,run,jump,chop,hit_to_body_01 --max 48 --range chop:26:78:3
render_sprites.py -- protagonista_derrota.glb ... --anims defeat_03 --range defeat_03:0:134:5 --ref_anim defeat_03
pack: idle:parado,walk:andar,run:correr,jump:pular,chop:atacar,hit_to_body_01:dano,defeat_03:derrota

# Afrodite v001
render_sprites.py -- afrodite.glb render/afrodite --arma afrodite_crescente_base_v01.glb \
  --pivo 0.08,0.5,0.5 --eixo x --arma_tam 0.38 --arma_ang_extra 0 \
  --anims idle,walk,cast_a_spell,hit_to_body_01,defeat_03 --max 48 \
  --range cast_a_spell:0:129:4,defeat_03:0:134:5
pack: idle:parado,walk:andar,cast_a_spell:atacar,hit_to_body_01:dano,defeat_03:derrota
```

## Tripo3D — animações por IA (23/11, 20 créditos cada; NÃO usadas)
| Personagem | Prompt | Resultado |
| --- | --- | --- |
| Hades | "The character holds a heavy battle axe in the right hand, raises it high over the head with both arms, then swings it down powerfully in front of him, and returns to a ready stance. Standing in place, no walking." | Gerou "Axe Swing Attack": personagem gira 180° e o golpe é lateral; descartado |
| Poseidon | "The character holds a long trident in the right hand, pulls it back, then thrusts it forward powerfully with both hands toward an enemy in front, and returns to a ready stance. Standing in place, no walking." | Gerado, não exportado (ficou o "golpear") |

Observação: a predefinição "cortar" (slash) é a mesma animação de "golpear" (chop).

## Cenários — ComfyUI Flux 3 Klein (fases 2–5)
- Etapa A, conceitos v001 (23/11/2026): `ferramentas/cenarios/prompts/conceitos_v001.json` (8 prompts completos).
  - Prefixo comum: usar a referência (`previa_composicao.jpg` de Afrodite) só como guia de estilo; mesma composição de plataforma lateral com parallax, moldura de pilares nas bordas, balaustrada embaixo, centro livre; sem personagens/texto.
  - Ares "Fields of Carnage" · Hades "Shores of the Styx" · Poseidon "Abyss of Atlantis" · Zeus "Gates of Olympus".
  - Seeds: v1 = 1001..1004, v2 = 2001..2004. 1536×864, 16 passos, cfg 1, euler/simple, ReferenceLatent.
  - Saídas: `Drive/03_cenarios/fase_XX_<deus>/conceitos/v001/`; prancha `Drive/03_cenarios/conceitos_fases_2a5_v001.jpg`.
  - Observação: Poseidon herdou rosas e trepadeiras da referência de Afrodite (corrigir na próxima versão).
- **Correção de rumo (Pedro, 23/11):** seguir a *temática* de cada deus, não o template de Afrodite (sem moldura de colunas/balaustrada obrigatória). Sem imagem de referência; só o estilo é descrito no texto. Entrega fase por fase.
- Ares v002: `ferramentas/cenarios/prompts/ares_v002.json` — A campo de batalha, B fortaleza com estátua de Ares, C passagem na montanha. Seeds 3001–3003. Saída `Drive/03_cenarios/fase_02_ares/conceitos/v002/` + `prancha_ares_v002.jpg`.
- Ares **aprovado** (23/11): A → área 03 Campo de treinamento, B → área 04 Arena de Ares. Cópias em `Drive/03_cenarios/fase_02_ares/aprovados/`. C descartada.
- Hades v002: `ferramentas/cenarios/prompts/hades_v002.json` — área 05 (A Margens do Estige, B Labirinto sobre o abismo), área 06 (A Salão do trono, B Salão dos registros). Seeds 4001–4004. Prancha `fase_03_hades/prancha_hades_v002.jpg`.
- Hades **aprovado** (23/11): área 05 = 05 A sem as almas (edição por referência: `prompts/hades_v003_05a_sem_almas.json`, seed 4101), área 06 = 06 A Salão do trono. Cópias em `fase_03_hades/aprovados/`.
- Poseidon v002: `prompts/poseidon_v002.json` — área 07 (A Costa das Tempestades, B Ruínas do templo marinho), área 08 (A Atlântida sob a cúpula, B Salão do trono). Seeds 5001–5004. Prancha `fase_04_poseidon/prancha_poseidon_v002.jpg`.
- Poseidon **aprovado** (23/11): área 07 = 07 B Ruínas do templo marinho; área 08 = 08 A refeita com arquitetura grega (edição por referência: `prompts/poseidon_v003_08a_grego.json`, seed 5101). Cópias em `fase_04_poseidon/aprovados/`.
- Zeus v002: `prompts/zeus_v002.json` — área 09 (A Pontes suspensas, B Pátios do Olimpo), área 10 (A Salão do trono, B Cume na tempestade). Seeds 6001–6004. Prancha `fase_05_zeus/prancha_zeus_v002.jpg`.
- Zeus **aprovado** (23/11): área 09 = 09 A Pontes suspensas; área 10 = 10 A com o trono vazio (edição: `prompts/zeus_v003_10a_trono_vazio.json`, seed 6101). Cópias em `fase_05_zeus/aprovados/`.
- Prancha final: `Drive/03_cenarios/cenarios_aprovados_fases_2a5.jpg`.
- Camadas v001 (23/11): `prompts/camadas_v001.json` (20 edições Flux: céu / meio sem céu e sem bordas / só objetos de borda, + 3 pisos) e `prompts/camadas_teste_area03_verde.json` (Ares 03 + piso de Ares). Seeds 7001–7004 e 8001–8020. Cor-chave: verde (Ares, Zeus), magenta (Hades, Poseidon). Prévias: `Drive/03_cenarios/camadas_previa_fases_2a5.jpg` e `arenas_chefes_godot.jpg`.

## Inimigos comuns — conceitos (ComfyUI, sem créditos)
- v001 (23/11): `ferramentas/inimigos/conceitos_inimigos_v001.json` — 11 opções (Ares: hoplita morto-vivo, espartano de brasas, autômato de bronze; Hades: sombra com foice, alma acorrentada, esqueleto carcereiro; Poseidon: tritão, homem-caranguejo, marinheiro afogado; Zeus: sentinela celestial, harpia). Pose A, 3/4 frente, fundo cinza (formato bom para imagem→3D no Tripo). Seeds 9001–9011.
- Saídas: `Drive/02_personagens/_inimigos_conceitos/v001/` e `prancha_inimigos_v001.jpg`.
- **Escolha do Pedro (23/11):** Ares B espartano de brasas · Hades B alma acorrentada · Poseidon C marinheiro afogado · Zeus A sentinela celestial.
- Tripo imagem→3D (Modelo HD, 30 créditos cada), imagens em `Drive/02_personagens/_inimigos_conceitos/para_tripo/`:
  - Ares espartano de brasas: 93058627-2af2-45ae-ab89-cf35c32ae4ba
  - Hades alma acorrentada: 0ea97dfa-a914-48c3-a903-82c19a027e04
  - Poseidon marinheiro afogado: cca92024-a33f-4781-9923-04d0ff4bd9cf
  - Zeus sentinela celestial: de584fa0-4f2f-44a6-b665-062d0275c94d
- Espartano: a fumaça do desenho virou volume nos ombros → imagem limpa com Flux (`ferramentas/inimigos/inimigo_ares_v002_sem_fumaca.json`, seed 9101; v003 e a máscara manual foram descartadas) e novo modelo Tripo **358c326d-0dd3-472e-a75b-c409c44f1577** (substitui 93058627).
- Os 4: Auto Rig Humanoide/Mixamo (20 cada) + predefinições ocioso, caminhar, golpear, golpe_no_corpo_01, derrota_02; exportados GLB com esqueleto, 5 animações, sem "Animação no Lugar". GLBs em `Drive/02_personagens/fase_XX/inimigo_*/tripo/v001/inimigo_<fase>.glb`.
- Créditos gastos com inimigos: 5×30 (modelos) + 4×20 (rig) = 230 → saldo 2 355.

## Interface — kit da HUD v001 (ComfyUI, 23/11)
- `ferramentas/interface/hud_v001.json` (seeds 9501–9510): emblema de vida (rubi em medalhão de ouro com louros), tentativa (folha de bronze da história), moldura da barra do chefe, painel de objetivo, botão, 5 selos das essências (rosa/pomba, lança e elmo, bidente e caveira, tridente, raio). Fundo verde (#00FF00); o selo de Hades em magenta.
- Recorte com `ferramentas/cenarios/recortar_magenta.py --corte_vazio`; `vida_vazia` derivada da `vida` (cinza e escurecida).
- Fontes OFL: Cinzel (títulos) e Alegreya Sans Medium (texto), em `Projeto/assets/fontes/` com as licenças.
- Arquivos: `Drive/04_interface/global/hud_v001/`, prévias `previa_hud_v001.jpg` e `kit_hud_v001.jpg`.

## Áudio (23/11)
- **Efeitos (21):** síntese com numpy + ffmpeg, `ferramentas/audio/sfx.py` (seed fixa). Saída `Drive/05_audio/global/sfx/v001/` e `Projeto/assets/audio/sfx/`; prévia `Drive/05_audio/global/sfx/sfx_previa_v001.ogg`. Aprovados pelo Pedro ("pode adicionar").
- **Músicas (8):** ACE-Step 1.5 turbo AIO no ComfyUI (`ace_step_1.5_turbo_aio.safetensors`, 9,34 GB, baixado pelo Pedro em `ComfyUI/models/checkpoints`). Pedidos: `ferramentas/audio/faixas_v001.json` + `musica_comfy.py` (2 variações por faixa, seeds `seed + 1000·v`).
  - Lição: com letra só "[Instrumental]" e `generate_audio_codes` ligado, o modelo planeja ~40 s e deixa o resto mudo; com seções marcadas e códigos ligados saiu **mudo**. Solução: `"codigos": false` (o DiT preenche a duração toda).
  - Pós-processamento `processar_musica.py`: corta silêncio das pontas, -16 LUFS, emenda final→início (3 s) para loop, Ogg Vorbis.
  - Saídas: `Drive/05_audio/global/musica/v001/<faixa>_v1|v2.ogg` e prévias v1×v2 em `.../previas/`. No jogo está a **v1** de cada (`Projeto/assets/audio/musica/<faixa>.ogg`) até o Pedro escolher.
- **Músicas v002 (23/11, refeitas a pedido do Pedro):** `ferramentas/audio/faixas_v002.json`, seguindo o guia oficial de composição do ACE-Step (legenda é o fator principal; combinar gênero + clima + instrumentos + timbre + produção + dica de estrutura; nada de BPM na legenda; letra com seções instrumentais coerentes com a legenda, ex. `[Intro - solo lyre]`, `[Build]`, `[Drum Break]`). Instrumentos gregos (lira, buzuki, duduk), coro sem palavras. Seeds `101..108 + 1000·v`, `codigos: false`. Saídas `Drive/05_audio/global/musica/v002/` + prévias; v1 de cada no jogo.
  - **Aprovadas pelo Pedro (23/11):** menu v2, afrodite v2, ares v2, hades v1, poseidon v1, zeus v1, batalha_zeus v2, encerramento v1 (lista também em `Drive/05_audio/global/musica/v002/ESCOLHIDAS.txt`).
- **Ilustrações da história (23/11):** Flux 3 Klein pela fila de arquivos (1536×864, 16 passos). Prompts em `ferramentas/cenarios/prompts/historia_v001.json` (9 cenas × 2 seeds) e `historia_v002_e2.json` (Cronos refeito: herói adulto visto de costas, com as cinco marcas). Estilo: pintura digital de livro de histórias, assunto nos 2/3 de cima e terço de baixo calmo (fica sob a caixa de texto). Escolhas do Pedro: a1 v2, a2 v1, a3 v2, a4 v2, e1 v1, e2 refeita → v4 (v002), e3 v2, e4 v2, e5 v1. Originais em `Drive/07_documentos/historia_ilustracoes/`; no jogo em `Projeto/assets/historia/` (1280×720).
- Rodada 3 (extra): "faça um local que eu consiga definir os controles que eu vou usar" → tela Controles no menu e na pausa, teclas salvas em opcoes.cfg.
- Fase 1 visual, Etapa 1 (Jardim): prompts em `ferramentas/cenarios/prompts/fase1_v004_jardim.json` (espelho_moldura, espelho_pedestal, receptor, arco, piso; seeds 11 e 23; Flux 3 Klein 16 passos; fundo verde #00FF00). Escolhidos: arco s11, espelho_moldura s11, espelho_pedestal s23, receptor s11, piso s23.
- Fase 1 visual, Etapa 2 (Santuário): conceitos `prompts/fase1_v005_santuario.json` (aprovado C_s7), camadas/braseiro `prompts/fase1_v006_santuario_camadas.json` (edições com referência `ascensao_santuario_afrodite_C_s7.png` em ComfyUI/input; escolhidos L2_meio_b e braseiro_s31).
- Fase 2, Etapa 2: conceitos/pisos `prompts/fase2_v001.json` (aprovados entrada A_s5 e piso s13); camadas da entrada `prompts/fase2_v002_entrada_camadas.json` (referência `ascensao_entrada_ares_A_s5.png`; usado L2_meio_b).
- Fase 3, Etapa 4 (Pedro): "porque nao podemos usar a plataforma base da imagem que esta em quadrado azul? Além disso, quero que melhore ainda mais o posicionamento das plataformas. Pode fazer a Etapa 4 em paralelo." → chão do Estige = calçada pintada (y 655), rota lateral pelas pedras da esquerda, escadaria, levadiça e porta do templo; validação completa da fase 3. Sem geração de imagem.
- Correção (Pedro): "o terceiro vigia não aparece no mapa, ele brota e cai pro limbo, ai o jogo trava... corrija isso! e depois, pode atualizar o zip+exec do jogo." → nascimento preso dentro da arena + rede de segurança; exe e zip v3.
- Fase 4 (Pedro): reforma visual de Poseidon (ruínas alagadas, travessia, arena); Etapa 1 = onda animada sincronizada com o tridente, preservando tempos e alcance. Sem geração por IA nesta etapa (poses do rig existente no Blender + desenho procedural na Godot).
- Fase 5 (Pedro): reforma visual de Zeus (área 09, subida, arena final); Etapa 1 = raios animados com avisos precisos (simples e duplo), preservando dano, alcance e tempos. Sem geração por IA (poses do rig existente no Blender + desenho procedural na Godot).
- Polimento, prioridade 1 (espada): nenhum asset novo gerado ou retocado — só código (quadros do clipe existente escolhidos por fase, rastro e efeitos desenhados na Godot).
- Polimento, prioridade 2 (onda): nenhum asset gerado — só o desenho procedural de `onda.gd` (paleta e opacidades no README).
- Polimento, prioridade 3 (interface): nenhum asset gerado — só textos e regras de exibição da HUD.
- Polimento, prioridade 4 (Estige): nenhum asset gerado — apoios desenhados na Godot e shaders de cor (verde_contido, agua_estige.verde_menos).
- Portais temáticos v001 — Ares (24/11, Pedro: "Sim, pode gerar"): `ferramentas/cenarios/prompts/portais_v001_ares.json` (Flux 3 Klein int8, 16 passos, cfg 1, euler/simple; seeds 31 e 47; fundo verde #00FF00). Peças: moldura 1024×1024 ("massive gateway frame of the fortress of Ares … blackened riveted iron plates over dark stone blocks, thin glowing orange ember cracks … round empty socket in the middle of the lintel; doorway opening filled with flat pure green"), folhas 768×1024 ("two closed heavy double doors of blackened iron … ember seams … vertical seam exactly in the center, no emblem"), emblema 1024×1024 ("round bronze Greek hoplite shield pierced diagonally by a long iron spear … blackened iron rim with rivets, faint ember glow"). Escolhidos: moldura s47, folhas s31, emblema s31. Recorte `--cor verde --corte_vazio`; folhas cortadas em duas metades na junta (x 358).
- Portais temáticos v002 — Hades, Poseidon, Zeus, Afrodite (24/11, Pedro: "Sim, pode gerar"): `ferramentas/cenarios/prompts/portais_v002_demais.json` (mesma config do v001: Flux 3 Klein int8, 16 passos, cfg 1, euler/simple, seeds 31 e 47, fundo verde; moldura/emblema 1024², folhas 768×1024). Hades: basalto com correntes, névoa verde; folhas de pedra com correntes em X e cadeados; emblema elo de corrente partido. Poseidon: pedra marinha molhada com conchas/coral/algas; folhas = cortina d'água; emblema tridente em medalhão de vidro do mar com conchas e pérolas. Zeus: colunas de mármore e lintel com ouro-bronze e veios elétricos; portas de mármore com raios dourados; emblema raio dourado em medalhão de mármore. Afrodite: arco de mármore rosado com roseiras; portões de filigrana rosé; emblema rosa no crescente prateado. Escolhas e juntas no README_AGENTS.
- v004 (24/11, Pedro: "Sim, as duas" e "Ponte em primeiro plano"): `estige_poseidon_v004.json` — praia de Atlântida (1536×864, seeds 6101–6104; escolhida 6104: calçada reta na frente) e ruínas do Estige (colunas a/b 512×1024 e pórtico 1024², seeds 31/47; escolhidas as s47). `zeus_v004_ponte_frente.json` — ponte de mármore em primeiro plano (1536×640, seeds 31/47/59/73; escolhida s47). Flux 3 Klein int8, 16 passos, cfg 1, euler/simple.
- v005 (24/11, Pedro: "Sim, as duas"): `travessia_subida_v005.json` — altar da fonte das ondas (768×1024, seeds 31/47/59/73; escolhida 73) e escadaria monumental de mármore (1536×896, mesmas seeds; escolhida 59, a mais próxima de perfil). Flux 3 Klein int8, 16 passos, cfg 1, euler/simple. Recorte próprio (alfa pela distância ao verde, reflexo verde → min(G, max(R,B)), corte nas bordas).
- Fase 1 v007 (26/11, Pedro: "As duas"): `ferramentas/cenarios/prompts/fase1_v007_prologo_jardim.json` — close da folha de bronze no pescoço da mãe na oficina (1344×768, seeds 31/47/59/73; escolhida 59 → `assets/historia/a1b_folha.jpg`, 1280×720) e coluna de mármore caída com rosas e hera (1024×640, fundo verde; escolhida 73 → `assets/cenario/afrodite/coluna_caida.png`, recorte próprio: alfa pela distância ao verde + despill leve). Flux 3 Klein int8, 16 passos, cfg 1, euler/simple. Brutos em `Drive/03_cenarios/fase_01_afrodite/v007_prologo_jardim/`.

## Fase 1 — Galeria dos Espelhos e narrativa do Santuário (26/11, branch `fase2-narrativa`)
Flux 3 Klein int8, 16 passos, cfg 1, euler/simple (fila `ferramentas/cenarios/fila_comfy.py`). Brutos em `Drive/03_cenarios/fase_01_afrodite/v008_sala_mapa/brutos/` e `.../v009_espelho_galeria/brutos/`.
- **v008** (`prompts/fase1_v008_sala_mapa.json`): sala (ref `ascensao_santuario_afrodite_C_s7.png`, 1536×864, seeds 11/23/37/53 → **s53**); porta fechada (768×1024, verde, 11/29/43 → **s29** → `porta_fechada.png`); coluna com garfo (512×1024, 11/29/43 → **s29** → `espelho_coluna.png`); mapa em pergaminho sem texto (1344×768, verde, 11/29/43/61 → **s29** → `mapa_rota.png`; rótulos e legenda são texto da Godot em `scripts/mapa_rota.gd`); cacos de vitral (1024², 11/29 → **s11**, 8 peças `cacos/caco_0..7.png`); rosácea partida (edição do C_s7, 11/29 → **s11** → `rosacea_partida.png` pelo `ferramentas/cenarios/rosacea_v008.py`, recorte circular na região 430,22 420×420). Recortes: `ferramentas/cenarios/sala_v008.py` (chave verde própria; cacos por componentes conexos).
- **v008b** (`prompts/fase1_v008b_porta_aberta.json`): porta aberta, edição da porta s29 (ref `ascensao_porta_v008_s29.png`), seeds 11/29 → **s11** → `porta_aberta.png`.
- **v008c** (`prompts/fase1_v008c_sala_camadas.json`, ref `ascensao_sala_v008_s53.png`): fundo sem a porta pintada (11/29 → **s11** → `sala_fundo.png`, 1280×720) e primeiro plano de roseiras em chave azul (11/29 → **s29** → `sala_frente.png`, abaixado 80 px na Godot).
- **v009 espelho** (`prompts/fase1_v009_espelho_ref.json`, ref `ascensao_espelho_jardim_ref.png` = pedestal + moldura aprovados do Jardim montados na proporção do jogo): vistas frente/lado (1536×864, 5/17/31/47 → **s17**), partes separadas (1024², 5/17 → **s5**), 3/4 (1024², 5/17 → **s5**). Mockup 1280×720: `ferramentas/cenarios/mockup_galeria_v009.py` → `v009_espelho_galeria/mockup_galeria_1280.png`. Aprovados pelo Pedro (20:01).
- **Tripo3D, piloto do espelho** (26/11, studio.tripo3d.ai, Chrome "Browser 2"): Modelo HD, imagem única = 3/4 s5 (`v009_espelho_galeria/para_tripo/espelho_34_s5.png`), IA H3.5 Prévia, Qualidade de malha Ultra **desligada**, textura 2K, Remover iluminação ligado, PBR **desligado**, 200 000 polígonos, público. **Custo real: 30 créditos (145 → 115).** (Com os padrões eram 60; "várias imagens" no Tripo é lote = 1 modelo por imagem, 90; o modo multivista pede frente/lados/verso, então as vistas s17 não entraram.) Modelo `c241f4e4-e9d8-4257-a8a3-81dd2b6824bc` (~191 mil faces): moldura com os dois pinos, garfo e base de bronze; do pedestal de mármore saiu só a laje. **Exportação bloqueada**: o Exportar pede assinatura (conta sem plano ativo); nada foi comprado.
- **Áudio** (`ferramentas/audio/sfx_afrodite.py`, numpy + ffmpeg, determinístico, semente 20261126): `zumbido_perda.ogg` (4,5 s: senoides 3 900/3 907 Hz em batimento, a 0,18, + rumor de ruído filtrado 40–260 Hz; entra em 1,2 s, sai em 1,4 s; pico 0,6) e `vidro_partir.ogg` (1,6 s: estalo 2,5–15 kHz + corpo 0,4–3 kHz + 28 tilintares 2,6–7,2 kHz). Reaproveitados: sussurro da voz (`correntes_afundar` −16 dB + `raio_dissipar` −20 dB), `aviso_carga`, `acerto`, `espada_golpe`, `checkpoint`, `portal_abre`.
- **Tripo3D, espelho definitivo (26/11, 20:35)**: o piloto c241f4e4 ficou numa conta sem plano (Chrome "Browser 2" da 1ª sessão, 115 créditos) e não exporta. Na conta do projeto (a dos personagens, 2 305 créditos, plano que exporta GLB; testado antes exportando o braseiro já existente) o Pedro aprovou regerar com as **mesmas configurações** (3/4 s5, H3.5 Prévia, sem malha Ultra, textura 2K, Remover iluminação ligado, PBR desligado, 200 000 polígonos, privado): **custo real 30 créditos (2 305 → 2 275)**. Modelo **376f711d-f193-49c4-9abf-5e47b6ec23c1** (197 594 faces), exportado GLB 2K como `espelho_galeria_v009.glb` → `Drive/03_cenarios/fase_01_afrodite/v009_espelho_galeria/tripo/`. Total gasto no espelho: 60 créditos (2 contas).
- **Blender** (`ferramentas/cenarios/espelho_v009_blender.py`, bpy 5.x CPU): separa "Moldura" (faces acima de z 0,2 a menos de 0,045 do plano inclinado da moldura, |x| < 0,30; 77 647 faces) da "Base" (garfo, base, laje; 119 947); pivô da moldura no centro dos pinos (−0,002; −0,046; 0,657 em Blender); vidro duplicado no verso (10 582 faces azuis pela textura, achatadas atrás da moldura, normais invertidas = espelho de dupla face); Decimate 0,25 (22 056 + 29 986 faces); GLB `espelho_galeria_v009_pivo.glb` → `Projeto/assets/modelos/espelho_galeria.glb`. Renders de conferência (moldura girando 0–150°) em `tripo/giro/` e `tripo/giro_folha.jpg`.
- **Acabamento do espelho (27/11, `espelho_v009_blender.py` → `tripo/espelho_galeria_v010_acabamento.glb` = `Projeto/assets/modelos/espelho_galeria.glb`)**, a partir do mesmo GLB exportado (sem nova geração): (1) pivô sobe para z 0,84 (antes do ajuste de chão; final 0,764 m) e os braços acima do "U" (z > 0,39) se esticam na mesma proporção; (2) braços 7 cm para fora (rampa entre z 0,22 e 0,36); (3) laje de mármore removida pela cor da textura (faces abaixo de z 0,11 com min(RGB) > 0,42; 56 938 faces) — o espelho apoia na base de bronze; (4) haste central acima do "U" achatada (×0,05); (5) botões dos pinos 6 cm para fora, até encostar nos braços. Conferência numérica em 72 ângulos (passo 5°): folga mínima moldura×garfo **2,4 cm** (antes: contato em 47 ângulos); pinos a 0,1–7 cm dos braços. Decimate 0,25 (moldura 22 056 faces, base ~21 mil). Renders antes/depois: `tripo/giro_antes_depois.jpg`. Na Godot: câmera 30° de cima (antes 14°), ortho 1,5 m, alvo y 0,6; sombra de contato desenhada sob o pé do modelo.

## Ares — Antecâmara (27/11, branch `fase3-ares`)
- Protótipo feito só com assets existentes: fundo `entrada_ceu`/`entrada_meio` (Portões) escurecido, `entrada_frente` em primeiro plano; grade, corrente e mecanismo desenhados em código (`antecamara_ares.gd`, `mecanismo_grade.gd`); guarda = `inimigo_ares` (escala 0,95). Sons reaproveitados: `correntes_irromper`, `portal_abre`, `raio_dissipar`, `escudo_bloqueio`, `projetil_impacto`.
- Nenhuma geração no ComfyUI nem no Tripo nesta rodada (0 créditos). Plano proposto: ComfyUI (Flux 3 Klein, mesma fila) para o fundo da antecâmara e vistas do mecanismo; Tripo H3.5 Prévia, Ultra desligado, textura 2K, PBR desligado (30 créditos por geração) só para o mecanismo, depois de o Pedro aprovar referências e custo.
- Clipe: ffmpeg libx264 veryfast crf 22, yuv420p, aac 128k, a partir de `--write-movie` 1280×720 30 FPS (xvfb, opengl3).

## Ares v010 — portão, antecâmara e fogo (27/11, branch `fase3-ares`)
- ComfyUI Flux 3 Klein int8, 16 passos, cfg 1, euler/simple; ref `ascensao_portoes_v010_ref.png` (composição das camadas dos Portões). Prompts em `ferramentas/cenarios/prompts/ares_v010_portao_fogo.json`; brutos em `Drive/03_cenarios/fase_02_ares/v010_portao_fogo/brutos/`, pranchas `prancha_v010.jpg` e `prancha_v010_portao.jpg`.
  - `portao_cena` s7/s19/**s41** (referência de composição: arco, emblema na pedra-chave, correntes laterais); `portao_vistas` s5/**s23** (frente/perfil); `antecamara` s11/**s29** (usada como fundo, 1280×720)/s53; `mecanismo` **s3**/s37 (engrenagem com lança no cubo, arco de pedra); `muralha_fogo` s13/s31 (paleta e fumaça).
- Modelos 3D: procedurais no Blender 5.3 (bpy, `portao_ares_blender.py`), 0 créditos. Texturas de pedra procedurais sem luz pintada (`textura_pedra.py`, ruído por FFT; semente 5 cinza-azulado, 9 oliva).
- **Tripo (proposta, não gerado):** estrutura do portão e mecanismo a 30 créditos cada (H3.5 Prévia, Ultra off, 2K, PBR off), referência s41/s23 e s3; 60 créditos no total, saldo 2 275.
- Clipes: `--write-movie` 1280×720 30 FPS (xvfb, opengl3), ffmpeg libx264 veryfast crf 22.

## Ares v011 — Portões no cenário s41 (27/11)
- Escolha do Pedro: `ares_v010_portao_cena_s41` (1536×864, a maior resolução gerada) como cenário final.
- Placa limpa (ComfyUI Flux 3 Klein, edição com ref `ascensao_portoes_s41.png`; `ferramentas/cenarios/prompts/ares_v011_s41_limpo.json`): "mesma imagem; dentro do arco, sem a grade: túnel de pedra escuro com chão contínuo e luz quente de tocha ao fundo; sem as duas correntes curtas". Seeds 3/17/29 (a 3 não saiu); **s29** usada só dentro do vão e nas faixas das correntes curtas. Brutos em `Drive/03_cenarios/fase_02_ares/v011_portoes_s41/brutos/`.
- Grade e ferrolho: Blender procedural (`grade_s41()`), 0 créditos. Tripo não usado.

## Ares v013/v014 — vitória, Arquivos e Estige (27/11, branch `fase3-ares`)
ComfyUI Flux 3 Klein int8, 16 passos, cfg 1, euler/simple (fila `ferramentas/cenarios/fila_comfy.py`). Brutos em `Drive/03_cenarios/fase_02_ares/v013_vitoria_arquivos_estige/brutos/`.
- **v013** (`prompts/ares_v013_vitoria_arquivos_estige.json`, 13 imagens): arena em ruínas s7/s19 (ref `ascensao_arena_ares_ref.png` — descartadas, referência antiga); bloco da estátua s3/**s29** (fundo verde, chave → `ares/bloco_estatua.png` 240 px); Arquivos s5/**s23**/s41 (→ `ares/arquivos_fundo.png` 1280×720); estandarte da folha **s11**/s37 (→ `ares/arquivos_estandarte.png`); registro com mapa **s13**/s31 (→ `ares/arquivos_registro.png`); coluna s9/s27 (magenta, ref `ascensao_estige_ref.png` — descartadas, baixas demais).
- **v014** (`prompts/ares_v014_ruinas_coluna.json`): ruínas s7/**s19**/s31 com ref `ascensao_arena_ares_L12_ref.png` (= `area04_L1_ceu` + `area04_L2_meio` compostos, 1536×864): "Exactly the same fortress courtyard as the reference image, same camera…", estátua rachada, portão soterrado, brecha com escada à direita → `ares/arena_ruinas.png`; coluna alta s5/**s17** (magenta, chave → `hades/coluna_quebrada.png`, 157×400).
- Base narrativa: `Drive/_doc_base_/Historia_Completa.pdf` (Áreas 03 e 04: a fortaleza, os registros da linhagem da folha e a Cidade dos Condenados) e o storyboard v012 aprovado.


## Poseidon v017 — vistas limpas para o Tripo (28/11)
- ComfyUI Flux 3 Klein int8, 16 passos, seeds 7 e 29 (`ferramentas/cenarios/prompts/poseidon_v017_vistas_tripo.json`, 22 imagens). Todo prompt termina com: objeto isolado sobre fundo cinza-claro liso (#B8B8B8), mesmo estilo de arte.
- Referências em `ComfyUI/input/`:
  - `ascensao_ref_ruinas_alagadas.png` (= `Drive/03_cenarios/fase_04_poseidon/aprovados/area07_ruinas_alagadas.png`);
  - `ascensao_ref_atlantida.png` (= `area08_atlantida.png`);
  - `ascensao_ref_altar_tridente.png` (recorte de `fonte_ondas.png`);
  - `ascensao_ref_plataforma_longa.png`;
  - `ascensao_ref_plataforma_curta.png`;
  - `ascensao_ref_afogado.png` (= `Drive/02_personagens/_inimigos_conceitos/para_tripo/inimigo_poseidon_marinheiro_afogado.jpg`).
- Peças: afogado, altar_tridente, plataforma_longa, plataforma_curta, coluna_quebrada, coluna_caida, casco_barco, destrocos_anforas, portal_atlantida, bloco_praia e crista_onda.
- Folha de contato: `_revisao/v017/vistas/folha_vistas_v017.jpg`.
- Tripo: **ainda não gerado** (proposta aguardando aprovação; 0 créditos gastos).


## Poseidon v017 — Tripo, 9 peças geradas (28/11, aprovado até 330 créditos)
- Conta **pedro.luccas** (Browser 1), Studio → 3D Workspace → HD Model, imagem única. Configuração conferida antes de cada geração:
  - H3.5 Preview;
  - Ultra Mesh off, Part completion off;
  - Texture on, 2K;
  - Remove Lighting on, PBR off;
  - Polycount 200000, Private.
  - Preço no botão: **30** (promoção, riscado 100).
- Entradas (`_revisao/v017/tripo_entrada/`, vistas ComfyUI v017):

  | Peça | Vista |
  |---|---|
  | altar_tridente | s7 |
  | plataforma_curta | s29 |
  | plataforma_longa | s7 |
  | coluna_quebrada | s29 |
  | coluna_caida | s7 |
  | casco_barco | s29 |
  | destrocos_anforas | s29 |
  | bloco_praia | s29 |
  | portal_atlantida | s7 |

- **Gasto real:** 9 × 30 = **270 créditos** (saldo 2 275 → 2 005).
  - Reserva de 60 não usada: nenhuma peça teve problema de geometria, textura ou exportação.
  - Afogado não regerado; mantém o GLB, o rig e as animações atuais.
- GLBs exportados em GLB 2K, em `Drive/03_cenarios/fase_04_poseidon/tripo_v017/glb/poseidon_<peça>_v001.glb`. Medidas no Studio (m), para o render:
  - longa: 0,42 × 1,00 × 0,11, eixo longo em X no GLB;
  - coluna caída: 0,42 × 1,00 × 0,38;
  - barco: 1,00 × 0,31 × 0,34, eixo longo em Y no GLB, render com giro 90;
  - portal: 0,56 × 1,00 × 0,87.
- **Render na câmera do jogo:** `ferramentas/cenarios/tripo_render_v017.py`.
  - Cycles, ortográfica de frente; elevação 6–14°, 7° nas plataformas.
  - Giros: barco 90°, bloco 90° (face da espiral).
- **Tom:** `ferramentas/cenarios/tripo_ajustar_tom.py`, que iguala média e desvio por canal.
  - Plataformas: referência `travessia_plat_1/2.png`, força 0,8.
  - Altar: referência `fonte_ondas.png`, força 0,7.
  - Destroços: referência `area07_L3_frente.png`, força 0,45.
- Renders: `Drive/.../tripo_v017/render/`. Provisórios do jogo: `Projeto/assets/cenario/poseidon/tripo_v017/` (`.gdignore`, carregados só com `TRIPO_V017=1`).
- **Validação:**
  - Altar: o tridente manteve a silhueta.
  - Plataforma curta: quina frontal do topo a 4 px da linha da colisão.
  - Antes e depois: `Drive/08_validacao/poseidon_v017_tripo/ad_*.jpg`. Clipe: `travessia_modelos_provisorios.mp4` (8,7 s, uma falha e a travessia).
- **Modelos aprovados:** nenhum ainda; aguardando o Pedro.
- **Aprovados (28/11):** altar_tridente, plataforma_curta (topo clareado 22%), portal_atlantida, bloco_praia, coluna_quebrada, coluna_caida, casco_barco, destrocos_anforas.
  - Viraram arte em `Projeto/assets/cenario/poseidon/modelos3d/`.
  - A plataforma_longa não foi aprovada para a travessia e está guardada em `tripo_v017/reservado/`.
  - Créditos: nenhum gasto a mais (total da rodada 270; saldo 2 005).


## Reforma v001 — referências do Abismo de Atlântida (29/11)
- ComfyUI Flux 3 Klein int8, 16 passos, cfg 1, euler/simple. Seeds 7 e 29.
- Prompts: `ferramentas/cenarios/prompts/reforma_v001_referencias.json` (22) e `reforma_v001_acessorios.json` (4). Saída: `ComfyUI/output/Ascensao_Reforma/`, copiada para `Drive/01_referencias/reforma_v001/`.
- Referências em `ComfyUI/input/`:

  | Arquivo | Origem |
  |---|---|
  | `ascensao_ref_abismo_jogo.png` | captura da arena |
  | `ascensao_ref_evo_mortal.png` / `_evo_hades.png` | recortes dos estágios 0 e 3 da folha de evolução |
  | `ascensao_ref_heroi_atual.png` | `_views/front.png` |
  | `ascensao_ref_poseidon_frente.png` | recorte de `poseidon_referencia.jpeg` |
  | `ascensao_ref_tridente.png` | — |
  | `ascensao_ref_espada.png` | — |
  | `ascensao_ref_hades_comparacao.png` | saída `comparacao_mortal_hades_s29` |

- Todo prompt de peça isolada termina com: fundo cinza liso #B8B8B8, objeto inteiro, luz uniforme, sem sombra no fundo, mesmo estilo pintado.
- Tripo: nada gerado (proposta aguardando aprovação).


## Reforma v001 — Tripo, lote 1 (29/11, aprovado até 120 créditos)
- Conta pedro.luccas (Browser 1), 3D Workspace → HD Model, imagem única.
- Configuração conferida antes de cada geração:
  - H3.5 Preview;
  - Ultra Mesh off, Part completion off;
  - Texture 2K, Remove Lighting on, PBR off;
  - Polycount 200000, Private.
  - Preço no botão: **30** (Black Friday, riscado 100).

| Peça | Entrada (ComfyUI) | GLB | Medidas no Studio (m) |
|---|---|---|---|
| Ombreira de Hades | `reforma_v001_ombreira_hades_s7` | `Drive/02_personagens/00_principal/tripo/reforma_v001/reforma_ombreira_hades_v001.glb` | 0,60 × 0,67 × 1,00 |
| Braçadeira de Hades | `reforma_v001_bracadeira_hades_s29` | `.../reforma_bracadeira_hades_v001.glb` | 0,41 × 1,00 × 0,43 |
| Espada de Hades | `reforma_v001_espada_hades_s29` | `.../reforma_espada_hades_v001.glb` | 0,15 × 0,18 × 1,00 |
| Tridente | `reforma_v001_tridente_s7` | `Drive/02_personagens/fase_04_poseidon/poseidon/tripo/reforma_v001/reforma_tridente_v001.glb` | 0,27 × 0,23 × 1,00 |

- **Gasto real:** 4 × 30 = **120 créditos** (saldo 2 005 → 1 885). Reserva e lote 2 não usados.
- **Montagem (Blender, `ferramentas/sprites`):**
  - Forma de Hades: `render_sprites.py` com o rig e as animações do `protagonista.glb` v002, mais `--poses acessorios_hades.py`. Esse script prende a ombreira ao osso Arm e a braçadeira ao ForeArm, posicionadas na pose de referência:
    - ombreira = 0,20 × altura (≈ +30% sobre a referência);
    - braçadeira = 0,13 × altura;
    - `ACESS_LADO=Right`.
  - Espada de Hades: `--arma reforma_espada_hades_v001.glb --pivo 0.5,0.5,0.1 --eixo z`.
  - Sprites: `assets/characters/protagonista_hades/` (7 animações, `Drive/_arquivo/06_prontos_ate_29-11/personagens/protagonista_hades/v001`).
  - Poseidon com o tridente novo: mesmo rig, mais `--arma reforma_tridente_v001.glb --pivo 0.3 --eixo pca --arma_tam 1.0 --arma_ang_extra -10`.
    - Poses de `poses_poseidon.py`: guarda e onda a 384 px (zoom 1,95), tridente a 448 px (zoom 2,275).
    - Sprites: `assets/characters/poseidon_reforma/`.
- **Modelos aprovados:** nenhum ainda (prévia com `REFORMA_V001=1`).

- **Tridente v002 (29/11, sem créditos):** `reforma_tridente_v002.glb`, gerado do v001 por `tridente_afinar.py` (afinar 0,55, brilho 0,7, giro 0) e montado com `DENTES_FRENTE=1` em `poses_poseidon.py`. Aguardando aprovação.
- **Forma de Hades aprovada (29/11):** ombreira, braçadeira e espada de Hades viraram os sprites definitivos `protagonista_hades` (orientação B, brilho 30%).

## Reforma v002: forma de Poseidon (ComfyUI, 29/11)
- Fila: `ferramentas/cenarios/prompts/reforma_v002_forma_mare.json`, 6 jobs (caneleira_mare, espada_mare, heroi_mare_lateral × seeds 7 e 29). Referências: `ascensao_ref_evo_poseidon.png` e `ascensao_ref_espada_hades.png`.
- Saídas: `ComfyUI/output/Ascensao_Reforma/reforma_v002_*_00001_.png`. Prancha: `_revisao/reforma/forma_mare_comfy_v002.jpg`. Tamanho do jogo: `forma_mare_tamanho_jogo.png`.
- Leitura no tamanho real (herói ≈155 px):
  - caneleira s29: a barbatana lê melhor (o náutilo some abaixo de ~45 px);
  - espada s7: o gancho é mais fechado e a fenda azul aparece.
  - Nas duas espadas, a crista fica na ponta. No Tripo, o gancho vai para o dorso, logo atrás da ponta, e a lâmina não alonga: a ponta continua no alcance atual.
- Tripo: nada gasto. Estimativa 2 × 30 = 60 créditos (caneleira + espada), aguardando aprovação.

## Reforma v002: Tripo (29/11)
- Preço conferido na tela: 30 créditos por modelo (imagem → 3D, HD Model, configuração padrão). Gasto real: 60 (1 885 → 1 825).
- Caneleira: `reforma_v002_caneleira_mare_s29_00001_.png` → `reforma_caneleira_mare_v002.glb` (190 912 faces, textura 2k).
- Espada: `espada_mare_s7_dorso.png` (seed 7 com a crista levada ao dorso, logo atrás da ponta; comprimento preservado) → `reforma_espada_mare_v002.glb` (197 630 faces, textura 2k).
- Arquivos: `Drive/02_personagens/00_principal/tripo/reforma_v002/`. Montagem e ajustes no README_AGENTS ("Forma de Poseidon: Tripo v002").

## Zeus v005: portal físico do Olimpo (ComfyUI, 29/11)
- `ferramentas/cenarios/prompts/zeus_v005_portal_olimpo.json` (Flux 3 Klein, 768×1024), com refs `ascensao_ref_subida_patamar.png` (patamar da Subida no jogo, recorte 720–1280 × 0–560) e `ascensao_portoes_s41.png` (Portões de Ares).
- Variações: templo com portas de bronze e raio (s31, s47); arco de mármore com grade dourada e águia no fecho (s31, s47). Fundo verde (chave medida ~[76,145,86]); recorte com `recortar_magenta.py --cor verde --t0 55 --t1 110 --corte_vazio`.
- Saídas: `ComfyUI/output/Ascensao_Zeus/zeus_v005_*`. Cópias, recortes e prévias na câmera: `Drive/03_cenarios/portais/v005_olimpo/`. Tripo: nada gasto (estimativa de 30 créditos só para a águia, se for pedida).

## Final v001: desfecho de Zeus e prisão de Cronos (ComfyUI, 29–30/11)
- `ferramentas/cenarios/prompts/final_v001_cronos.json`: Flux 3 Klein, 1536×864, seeds 11 e 37, 10 pedidos. Saídas em `ComfyUI/output/Ascensao_Final/final_v001_*`.
- Refs em `ComfyUI/input/`: `ascensao_hist_a1b_folha.jpg` (folha de bronze), `ascensao_hist_e2_cronos.jpg` (prisão), `ascensao_hist_a1_oficina.jpg` (oficina), `ascensao_hist_e4_reconstruir.jpg` e `ascensao_hist_trono.png` (area10_L2_meio).
- Temas:
  - `folha_degrau`: a folha no degrau do trono;
  - `poco_prisao`: o piso rachado abrindo para o poço com correntes e olhos;
  - `folha_sinal`: a mão segura a folha diante do relevo dos que fugiram;
  - `menu_romper`: a folha na bancada consertada;
  - `menu_entregar`: a folha entre correntes.
- Escolhidas:
  - folha_degrau s11;
  - poco_prisao s37 (olhos mais claros);
  - folha_sinal s37 (o sinal e a fuga legíveis);
  - menu_romper s11 (s37 tem uma lira fora do tema);
  - menu_entregar s37 (s11 tem uma silhueta).
- As escolhidas foram reduzidas para 1280×720 JPG em `assets/historia/`. A fila foi reenviada uma vez (o ComfyUI reiniciou com 4 pedidos pendentes). Tripo: nada gasto.

## v12: Antecâmara e Arquivos (ComfyUI, 30/11)
- `ferramentas/cenarios/prompts/v12_cenarios.json` (Flux 3 Klein, seeds 23 e 61). Refs `ascensao_ante_fundo.png` (antecamara_fundo.png) e `ascensao_arquivos_fundo.png` (arquivos_fundo.png).
- Pedidos:
  - antecâmara com o vão aberto e a seteira vazia (mesma composição);
  - grade isolada e engrenagem isolada, em verde #00FF00;
  - Arquivos sem a mesa;
  - mesa baixa isolada, em verde.
- Saídas em `ComfyUI/output/Ascensao_V12/`. Escolhidos: ante_aberta s23, grade s61, engrenagem s23, arq_sem_mesa s61, arq_mesa s61.
- A chave do verde é feita por dominância do canal verde, com despill, porque os vãos entre as barras e os raios são fechados.
- Tripo: nada gasto.

## v13: atril de Hades (ComfyUI, 30/11)
- `prompts/v13_atril.json`: conceito, mockup ao pé do trono (ref. `ascensao_hades_arena.png` = cenário limpo do jogo) e close da folha sobre o registro (ref. `ascensao_hist_a1b_folha.jpg`); escolhido `v13_close_folha_s43` para o quadro 0.
- `prompts/v13_atril_vistas.json` e `v13_atril_vistas2.json`: vistas isoladas 3/4, frente, lado (fundo branco, para o Tripo) e verde (sprite 2D); a segunda passada removeu a folha erguida no topo e pôs a folha do pingente deitada na página. Sprite: `atril_v13_camadas.py`.

## v14: Margens do Estige (ComfyUI, 01/12)
- Referência: `ascensao_estige_cais.png` (cenário limpo da área 05, capturado no jogo). Modelo: o mesmo fluxo de edição com referência da fila (`flux3-image-klein`, 16 passos).
- `prompts/v14_estige.json`: conceito do poste (s17/s43; escolhido s43), conceito da alavanca em três estados (s17/s43; escolhido s43) e mockup na câmera do jogo (s17/s43). Os mockups põem as duas peças no cais, mas grandes demais. A escala final foi medida no jogo, com o herói ao lado.
- `prompts/v14_estige_pecas.json`: peças em chave verde e vistas para o Tripo. O poste veio com o piso junto e as vistas do poste saíram todas em 3/4; a base da alavanca veio com letras no glifo. `v14_estige_pecas2.json` refez esses itens (seed 71) com "floating, NO floor" e "single trident-shaped glyph, no letters".
- Sprites no jogo: `v14b_poste_verde`, `v14b_poste_elos_verde`, `v14b_alavanca_base_verde`, `v14_alavanca_haste_verde` → `ferramentas/cenarios/estige_v14_camadas.py`.
- Vistas para o Tripo (não enviadas): poste `v14b_poste_tripo_34/frente/lado`; alavanca `v14_alavanca_tripo_34/frente/lado`.
- **Custos:** ComfyUI local, sem custo de créditos (22 imagens). Tripo: 0 créditos gastos. Estimativa, se aprovado: ~30 créditos por modelo (poste + alavanca ≈ 60), a confirmar na tela antes de gerar.

## v14b: Salão Cedido e continuidade do herói (ComfyUI, 01/12)
- `prompts/v14_salao.json`: arena limpa (`ascensao_zeus_salao.png` = L1+L2) + `e6_poco`. s17 escolhido; o s43 desviou mais a câmera. A ilustração não manteve o enquadramento exato, então só o poço foi aproveitado, levado ao círculo do jogo por escala (`salao_cedido_camadas.py`). Os pilares apagados vêm da própria pintura do jogo.
- `prompts/v14_epilogo_heroi.json` (+ `_e5.json`, `_e5b.json`): refs = imagem original (composição) + `ascensao_heroi_forma_poseidon.png` (sprites da forma usada contra Zeus, ampliados) + recorte do rosto de `a4_ruinas`. Escolhas: e3 s43, e2 s43, e4 s17 (`ascensao_heroi_sem_poderes.png` no lugar da forma), e5 `v14b` s17 (reenquadrado com o herói acima da caixa de texto).
- Custos: só o ComfyUI local (2 + 10 imagens). Nenhum crédito do Tripo.
