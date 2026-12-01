# README_AGENTS — como continuar este projeto com qualquer IA

> Leia este arquivo inteiro antes de mexer em qualquer coisa. Atualize-o ao fim de cada etapa.
> Última atualização: 01/12/2026 (Claude, publicação no GitHub; ver a última seção). Visão geral para humanos: `README.md` e `docs/`.
>
> **Caminhos desde a publicação (01/12):** as seções antigas citam caminhos que mudaram.
> - `Drive/06_prontos_para_o_jogo/personagens/<nome>/vNNN` e `.../cenarios/<fase>/v001` foram arquivados em `Drive/_arquivo/06_prontos_ate_29-11/`. O `Drive/06_prontos_para_o_jogo/` atual é a cópia exata de `Projeto/assets`.
> - Pacotes novos de sprites vão para `Drive/02_personagens/pacotes/<nome>/<versão>`.
> - `Drive/02_personagens/_previas` foi para `Drive/02_personagens/_arquivo/_previas`.
> - `Drive/03_cenarios/v004_*` e `v005_*` foram para `Drive/03_cenarios/_arquivo/`.
> - A arte-fonte que saiu do jogo está em `producao/originais/assets/<mesmo caminho>`: `assets/cenario/ares/{area03_L1–L3,arquivos_fundo,entrada_frente,piso_arena}`, `hades/area06_L1/L3`, `poseidon/area07_L3`, `afrodite/arco*` e `historia/e1–e5` originais.
> - Removidos do jogo: os objetos 2D antigos (`assets/cenario/objetos/`, `plataformas/`, `hades/lateral_plat_*`, `fundos/jardim_composto.jpg`), `characters/poseidon` e `poseidon_reforma` e `REFORMA_TRIDENTE`, `shaders/portal_interior`, `visual.tscn` e `COMPLETE`.
> - `requirements.txt` agora é `ferramentas/requirements.txt`.

## 1. O projeto
- **Jogo:** "Ascensão ao Olimpo" — plataforma 2D na **Godot 4.7.2** (GL Compatibility), 5 fases: Afrodite, Ares, Hades, Poseidon, Zeus.
- **Trabalho de Computação Gráfica (UNIFAL)** em grupo: Pedro (programação/integração/build), Aurélio (arte/SFX), Julia (docs/interface/validação).
- **Prazos:** jogo pronto **25/11/2026 18h**; entrega acadêmica **03/12/2026**.
- **Escopo decidido:** 5 fases completas. Ver `docs/decisoes_de_jogo.md`.
- **Situação geral (feito × falta):** documento "Ascensão ao Olimpo — Situação do projeto" (Claude Docs): https://claude.ai/artifact/STkXFYLwMQUx4PsccysjPg

## 2. Regras de trabalho (do Pedro)
1. **Uma etapa por vez**, com aprovação do Pedro antes da seguinte.
2. Responder em **português**, direto e com entregas prontas.
3. **Nunca apagar** nada sem confirmação explícita (exclusões são permanentes).
4. Registrar **todo prompt/configuração de criação** em `docs/PROMPTS.md`.
5. Manter este arquivo e o documento de situação **sempre atualizados**.
6. Commits pequenos e descritivos; não fazer push sem pedido.

## 3. Onde fica cada coisa (raiz: `C:\Users\pedro\Desktop\Projeto - CG`)
| Caminho | Conteúdo |
| --- | --- |
| `ascensao-ao-olimpo/Projeto` | **Projeto Godot oficial** (cena inicial `cenas/menu_inicial.tscn`) |
| `ascensao-ao-olimpo/_testes/01..11` | Histórico dos testes incrementais (não editar) |
| `ascensao-ao-olimpo/ferramentas/sprites` | Pipeline Tripo → sprites (`render_sprites.py`, `pack_godot.py`) |
| `ascensao-ao-olimpo/docs` | Decisões e `PROMPTS.md` |
| `Drive/02_personagens/<fase>/<nome>/tripo/vNNN` | GLBs do Tripo (modelo riggado + arma) |
| `Drive/02_personagens/pacotes/<nome>/vNNN` | Pacotes Godot gerados por `pack_godot.py` (até 29/11: `Drive/_arquivo/06_prontos_ate_29-11/personagens/`) |
| `Drive/06_prontos_para_o_jogo` | Cópia exata de `Projeto/assets` da entrega v14 |
| `Drive/*/aprovado/` | O que está no jogo, por tipo (cenários por fase, portais, modelos 3D, áudio, interface, ilustrações, Poseidon); regra em `Drive/README_ORGANIZACAO.md` |
| `Drive/09_entrega_v14` | ZIPs entregues, `SHA256SUMS.txt`, `BUILD.txt`, `LEIA-ME.txt` |
| `ascensao-ao-olimpo/producao/originais` | Arte-fonte que as ferramentas leem e o jogo não usa |
| `Drive/03_cenarios/fase_XX/aprovado` | Cenários finais de cada fase |
| `Drive/_doc_base_` | `Pre_Projeto.pdf`, `Historia_Completa.pdf` (fonte de verdade da história) |
| `guia_ascensao_ao_olimpo` | Guia por etapas (01–14) + planilhas `99_planilhas/*.csv` |
| `CG_Dev` | Pipeline 2D antigo (Wan2.2); só usar se inimigos forem 2D |
| `C:\Users\pedro\Desktop\development\Agents` | ComfyUI portátil (Flux 3 Klein) e FooocusPipeline |

## 4. Pipeline de personagens (o que funciona)
1. **Tripo3D** (studio.tripo3d.ai, conta do Pedro): modelo → (retopologia 20 mil triângulos se o rig recusar por excesso de polígonos) → **Auto Rig** humanoide **Mixamo** → predefinições de animação (grátis) → **Exportar GLB** com esqueleto, **sem** "Animação no Lugar" (essa opção trava a altura e estraga quedas).
2. **Render** (Blender `bpy` 5.3 em Python 3.13, sem janela):
   ```
   python -I render_sprites.py -- personagem.glb render/<nome> --arma arma.glb \
     --anims idle,walk,... --max 48 --range anim:ini:fim:passo
   ```
   - Câmera ortográfica lateral, 256×256, 12 fps, PNG RGBA, pés a 16 px da base; deslocamento horizontal do quadril anulado.
   - Arma: encaixada no punho (eixo dos nós dos dedos), mão direita fechada; `--pivo fx,fy,fz` e `--eixo` para armas sem cabo na origem; `--arma_ang_extra` inclina.
   - Animações `defeat*`: a arma solta da mão e cai ao lado do corpo.
3. **Pacote:** `python -I pack_godot.py render/<nome> Drive/02_personagens/pacotes/<nome>/vNNN res://assets/characters/<nome> idle:parado,walk:andar,...`
4. **Validar** na Godot sem janela (carregar `personagem.tres` e `visual.tscn`).
Configuração de cada personagem: `ferramentas/sprites/personagens.sh <nome> [anims]` (renderiza e empacota direto no Drive). Veja também `docs/PROMPTS.md`.
5. Dicas: armas com o cabo inclinado dentro do arquivo (machado do Hades, tridente do Poseidon) → `--eixo pca --pivo <fração>` (detecta o cabo por PCA; empunhadura no centro real do cabo); o punho é o centro da malha da mão (vértices dos ossos da mão). Modelo virado de costas → `--yaw 0` (Poseidon); a predefinição "derrota" do Tripo não cai — usar **derrota_02**; aplicar predefinições uma por vez, esperando ~10 s; abrir a exportação noutra aba para não interromper um rig em andamento.

## 5. Ambiente
- O shell do agente é **Linux** (VM no notebook do Pedro); não roda .exe do Windows. Ferramentas instaladas em `$HOME/tools`: `Godot_v4.7.2-stable_linux.x86_64`, venv `bpyenv` (bpy 5.3 + pillow). Se sumirem: Godot do GitHub `godot-builds`, `bpy` via `uv` (Python 3.13). O site do Blender é bloqueado pelo proxy.
- Teste rápido do jogo: `Godot --headless --path Projeto --quit-after 300`. Importar sprites novos: `--headless --import` (pode precisar rodar 2× por causa do limite de 180 s).
- **Teste visual automatizado** (renderiza de verdade com Mesa/llvmpipe): `xvfb-run -a -s "-screen 0 1280x720x24" Godot --path Projeto --rendering-driver opengl3 --resolution 1280x720 -s res://testes/visuais/captura.gd -- <cena> <pasta> "quadro:acao,..."` (ações: direita, esquerda, soltar, pular, atacar, essencia, cap).
- `testes/visuais/vitrine.tscn`: todos os personagens animados + os 7 estágios do shader (teclas 1–7 trocam a animação) — serve de evidência de CG.
- Downloads do Tripo caem em `C:\Users\pedro\Downloads` (renomear e copiar para o Drive).
- Notebook: RTX 3070 8 GB, 32 GB RAM, Windows.

## 6. Estado atual (resumo — detalhes no documento de situação)
- **Feito:** projeto Godot com menu, pausa, encontro com Espinheiro, checkpoint, salvamento; **6 personagens em sprites com armas** (validados na Godot): protagonista v002 (7 anim.), Afrodite v001, Ares v001 (lança + escudo), Hades v001, Poseidon v002, Zeus v001 (5 anim. cada: parado, andar, atacar, dano, derrota). Prancha: `Drive/02_personagens/_previas/prancha_personagens.png`.
- **Etapa 07 (em andamento):** protagonista integrado ao jogo (`scripts/visual_personagem.gd`: parado/andar/correr/pular/atacar/dano/derrota; ~110 px, colisão 36×104); shader `shaders/essencia.gdshader` (contorno + marcas por fase, 0 mortal … 6 Cronos; `EstadoTeste.fase_essencia`; tecla E alterna na demo); 6 pacotes copiados para `Projeto/assets/characters`. Chefe genérico `scripts/chefe.gd` (ataques "corpo", "projetil", "raio"; aviso visível na preparação; animações do pacote) + `scripts/arena_chefe.gd` (arena montada por código: fundos, chão, paredes, jogador, chefe, barra de vida, tela de vitória/derrota; vitória → `EstadoTeste.fase_essencia = indice_essencia`). **Afrodite pronta**: `cenas/chefes/chefe_afrodite.tscn` (projétil rosa, 12 de vida); o trecho do Espinheiro leva ao santuário. Para criar Ares…Zeus basta uma cena igual com outro `chefe_config` e `fundos`. Falta: inimigo-base comum, fases 2–5, salvar a essência no arquivo.
- Teste de jogabilidade sem render (física em tempo real): `Godot --headless --path Projeto -s res://testes/visuais/captura.gd -- <cena> /tmp/x "10:direita,60:atacar,...,300:log"` (ação `log` imprime a vida de jogador e inimigos).
- **Falta:** inimigos comuns (guerreiro, sombra, criatura aquática), cenários das fases 2–5, programação das fases, interface, áudio, narrativa, testes, build, apresentação.
- **Pendências de decisão:** shader de visual por fase do protagonista (7 estágios, imagem de referência do Pedro); inimigos comuns via Tripo (créditos) ou 2D local; tamanho de sprite dos chefes.
- **Tripo:** plano pago desde 23/11 (≈2 625 créditos). Rig = 20, retopologia = 35, gerar modelo = 30; predefinições e exportação grátis. No plano gratuito a exportação é limitada.

## 7. Armas (nomes no Tripo)
| Personagem | Arma | Arquivo |
| --- | --- | --- |
| Protagonista | espada de pedra | `espada_pivo_no_cabo.glb` |
| Afrodite | lua crescente de cristal | `afrodite_crescente_base_v01.glb` |
| Ares | lança + escudo de lava | `ares_lanca_base_v01.glb`, `ares_escudo_base_v01.glb` |
| Hades | machado | `hades_machado_base_v01.glb` |
| Poseidon | tridente | `poseidon_tridente_base_v01.glb` |
| Zeus | cajado de raio | `zeus_cajado_base_v01.glb` |

## Cenários (ComfyUI sem usar a tela)
- O ComfyUI roda no Windows (`Agents/ComfyUI_windows_portable/run_nvidia_gpu.bat`, aberto pelo Pedro). O nó `custom_nodes/fila_por_arquivos.py` (cópia em `ferramentas/cenarios/`) vigia `Agents/_fila_comfy/pendentes/`.
- Para gerar: `python3 ferramentas/cenarios/fila_comfy.py <jobs.json> "$HOME/mnt/Agents/_fila_comfy/pendentes"`; resultados em `ComfyUI/output/Ascensao_Cenarios/`; erros em `_fila_comfy/erros/`.
- Não usar computer use nem o Chrome para o ComfyUI (o Chrome não abre 127.0.0.1:8188 e o Pedro não quer a tela bloqueada).
- Detalhes, identidade visual e etapas: `docs/CENARIOS.md`.
- **Camadas dos cenários (fases 2–5):** prontas em `Projeto/assets/cenario/<fase>/` (L1 céu/fundo, L2 meio, L3 frente, piso). Regerar: pôr os pedidos de `ferramentas/cenarios/prompts/camadas_v001.json` na fila e rodar `ferramentas/cenarios/processar_camadas.py` (ver `docs/CENARIOS.md`).
- **Arenas dos chefes:** `cenas/chefes/chefe_{afrodite,ares,hades,poseidon,zeus}.tscn`, encadeadas por `proxima_cena` (Afrodite → Ares → Hades → Poseidon → Zeus → menu). `arena_chefe.gd` tem paralaxe guiada pelo jogador. `fase_essencia` agora é salva no arquivo de progresso.
- Teste do robô (anda + ataca sem desviar): vence Afrodite, perde dos outros 4 deixando o chefe com 5–9 de vida → falta teste humano e ajuste fino de dificuldade.
- **Inimigos comuns:** `inimigo_ares` (espartano de brasas, espada do protagonista na mão), `inimigo_hades` (alma acorrentada), `inimigo_poseidon` (marinheiro afogado), `inimigo_zeus` (sentinela celestial, ataca com projétil). Configurados em `ferramentas/sprites/personagens.sh`; pacotes em `Drive/06_prontos_para_o_jogo/personagens/inimigo_*/v001` e `Projeto/assets/characters/inimigo_*`. Usam o mesmo `chefe.gd` (vida 3–4, escala 0.8).
- **Áreas de exploração:** `cenas/areas/area03_ares, area05_hades, area07_poseidon, area09_zeus.tscn` (`arena_chefe.gd` com `inimigos_config`: derrotados todos, abre um portal à direita). Ordem do jogo: Espinheiro → Afrodite → área 03 → Ares → área 05 → Hades → área 07 → Poseidon → área 09 → Zeus → menu.
- `testes/visuais/captura.gd` ganhou a ação `cena` (imprime a cena atual) para testar o encadeamento.

## Interface e sensação de jogo (23/11)
- **Prazo do jogo adiado para 30/11/2026** (entrega acadêmica continua 03/12). Foco: deixar o jogo bom de jogar.
- `scripts/hud_jogo.gd` (HUD criada pela `arena_chefe.gd` e pelo `teste_afrodite.gd`): vida (rubis) e tentativas (folhas de bronze) no canto, objetivo temporário, barra do chefe embaixo com rastro de dano, contador de inimigos, dica de controles só na primeira vez da sessão, **pausa (Esc)** com objetivo, selos e controles, **reiniciar área** com confirmação (gasta tentativa), telas de resultado e animação do selo na absorção.
- `scripts/ui_estilo.gd` (`UiEstilo`): tema (Cinzel/Alegreya Sans, botões e painéis de mármore e ouro). Arte em `assets/interface/` (origem: `Drive/04_interface/global/hud_v001`).
- `scripts/efeitos.gd` (autoload **Efeitos**): `impacto(pos, cor, forte)` = pausa de impacto + tremor (Camera2D da cena) + faíscas.
- **Tentativas:** 3 por fase (`EstadoTeste.tentativas`, `fase_id`); cada cena tem `fase_id`, `inicio_fase` e `objetivo` exportados. `cena_atual` é salva → o menu "Continuar" volta à última área.
- Menu principal refeito (Olimpo ao fundo com deriva, título Cinzel, Créditos). `menu_inicial.gd -- --creditos` abre os créditos (para captura).
- `testes/visuais/captura.gd`: novas ações `esc`, `morrer`, `cena` (imprime cena e tentativas). Em `--headless`, a pausa de impacto conta tempo real: deixe intervalos maiores entre `morrer` e `botao`.

## Áudio (23/11)
- Autoload **Audio** (`scripts/audio.gd`): `Audio.tocar(nome, db, variacao)` (efeitos em `assets/audio/sfx/<nome>.ogg`), `Audio.musica(nome)` (faixas em `assets/audio/musica/<nome>.ogg`, transição suave, loop), `Audio.ligar_botoes(no)`, `Audio.criar_controles_volume()`; volumes em `user://opcoes.cfg` (canais Musica/Efeitos).
- Cada cena toca a música da fase (`fase_id`) ou a do `@export musica` (chefe_zeus = `batalha_zeus`); menu = `menu`. `encerramento` fica pronta para a tela final.
- Gerar música: ComfyUI aberto + `python3 ferramentas/audio/musica_comfy.py ferramentas/audio/faixas_v001.json "$HOME/mnt/Agents/_fila_comfy/pendentes"`; depois `processar_musica.py`. Detalhes e a armadilha do ACE-Step em `docs/PROMPTS.md`.

## Rodada de melhorias — Etapa 1 (23/11): combate, tentativas e salvamento
- **Direção do golpe:** durante o ataque (`Ataque.fase != 0`) o protagonista não vira; o deslocamento continua livre. Visual e área de acerto sempre do mesmo lado.
- **Avisos = área real:** em `chefe.gd`, o golpe "corpo" desenha o retângulo exato da zona de dano (`_zona_golpe()`); o alvo do raio fecha na largura real (90 px). O Espinheiro já usava o mesmo retângulo da `ZonaGolpe`.
- **Abertura (recuperação):** chefe/inimigo fica azulado e inclinado, com arma baixa, e aparece um losango dourado "ATAQUE!" com barra do tempo restante (`chefe.gd: desenhar_abertura()`, também usado pelo Espinheiro).
- **Jardim = tutorial:** tentativas livres. A HUD mostra "TUTORIAL · TENTATIVAS LIVRES" (`hud.set_tentativas_livres()`), a derrota diz isso e o reinício não gasta nada. O Jardim registra `fase_id = "jardim"`, então o Santuário de Afrodite começa com 3 tentativas. Vencer o Jardim desativa o checkpoint e "Continuar" leva ao santuário (antes o progresso era apagado).
- **Atalhos de desenvolvimento** (E essência, G guias, N apagar progresso, R reiniciar) só funcionam rodando pelo editor: `EstadoTeste.modo_dev()` = `OS.has_feature("editor")`; no executável exportado não existem.
- **Jornada concluída:** `EstadoTeste.concluir_jornada()` após vencer Zeus (salva `jornada_concluida`, limpa a cena). No menu, "Continuar" vira "Rever o final" (por ora abre os créditos; o epílogo entra na Etapa 2). Saves antigos: `fase_essencia >= 5` conta como concluído, sem reabrir a luta.
- **Validação:** `testes/visuais/captura.gd` ganhou `dir` (lado do visual × zona do golpe), `esquerda_so` e `estado` (save + botão Continuar). Capturas em `Drive/08_validacao/etapa1/`.

## Rodada de melhorias — Etapa 2 (23/11): abertura e encerramento
- **Ilustrações** em `assets/historia/` (ver docs/PROMPTS.md). **Abertura** (`cenas/historia/abertura.tscn`, `scripts/historia.gd`, modo `abertura`): 4 telas resumidas do prólogo de `Historia_Completa.pdf` (oficina, sonhos, ataque de Zeus, a voz e as essências). "Novo jogo" → abertura → Jardim. Espaço/J/Enter/clique avança (o 1º toque completa o texto), Esc pula.
- **Puzzle do espelho** (`scripts/espelho_luz.gd`, criado pelo `teste_afrodite.gd` em x=345): feixe de sol → espelho; **E** (ação `interagir`) gira o espelho entre 6 ângulos; no ângulo certo o reflexo acende o receptor sobre o portal. Sem punição, sem tentativa gasta. O portal só abre com **disco aceso + Espinheiro derrotado**. Estado salvo em `espelho_resolvido`. Arte: `assets/cenario/objetos/espelho_*.png`, `receptor_*.png` (do Drive, fase 01).
- **Tutorial do combate** (`teste_afrodite.gd: _tutorial_combate()`): dicas no alto da tela (`hud.dica(texto, dur, chave)`) no alerta, no aviso laranja ("pule ou recue"), na abertura ("Agora! Ataque com J…") e no primeiro contra-ataque certo; se apanhar no golpe, a dica explica o erro. Objetivo muda: espelho → Espinheiro → portal.
- **Epílogo** (`cenas/historia/epilogo.tscn`): vencer Zeus → epílogo (desfecho do PDF) com a **escolha final**: "Romper o vínculo" (final da história) ou "Entregar as essências" (final alternativo curto). Isso cumpre o "Uma escolha" do subtítulo do menu. Depois: menu com os créditos abertos ("Fim da jornada · obrigado por jogar"). "Rever o final" no menu reabre o epílogo; no epílogo, Esc leva direto à escolha (não a pula).
- Controles exibidos agora incluem **E interagir**. Atalho de essência do editor passou de E para **F9**.
- **Testes:** `testes/visuais/captura.gd` ganhou `interagir`, `espaco` e `x<num>` (teleporta o jogador). Use `--fixed-fps 60` para tempos estáveis (sem isso, headless roda rápido demais e a renderização lenta pula física). Capturas: `Drive/08_validacao/etapa2/`.

## Rodada de melhorias — Etapa 3 (23/11): uma mecânica por deus
`scripts/chefe.gd` ganhou ataques novos (o aviso desenha sempre a área real de dano) e `scripts/onda.gd`:
| Deus | Ataque | Resposta do jogador | Ajustes |
| --- | --- | --- | --- |
| Afrodite | `projetil`: esfera desce da mão e corre **rente ao chão** (36 px); trilha pontilhada + "PULE!" no aviso | pular | vida 12, rec. 1,3 s, dist. 280 |
| Ares | `estocada` + `escudo_frontal`: bloqueia golpes pela frente (faíscas + dica); avanço com a lança, que para ~60 px antes de onde o jogador estava; aviso "RECUE OU PASSE!" com a faixa varrida | recuar ou **passar por trás** (na arena de Ares o jogador atravessa o corpo dele); atacar na abertura | vida 12, prep. 1,0 s, rec. 1,2 s |
| Hades | `faixa`: marca 230 px do chão onde o jogador está e golpeia com atraso (correntes espectrais); de perto usa o machado (`ataque_perto: corpo`) | sair da faixa e avançar na abertura | vida 14, prep. 1,0 s, rec. 1,4 s, dist. 230 |
| Poseidon | `onda`: onda baixa (44 px) que corre pelo chão até a borda; tridente de perto | pular | vida 14, rec. 1,35 s, dist. 250 |
| Zeus | `raio` + `raio_duplo`: na metade da vida, sinal de fúria e um 2º raio (aviso de 0,8 s, rótulo "2º RAIO!") onde o jogador estiver | sair do alvo duas vezes | vida 16, rec. 1,4 s |
- **Piso alinhado à colisão:** `arena_chefe.gd` mede a primeira linha opaca da arte do piso (`_topo_piso`) e sobe o sprite; Poseidon tinha ~19 px de diferença.
- **Robô de dificuldade:** `testes/bots/bot_chefe.gd` joga lendo os avisos com tempo de reação configurável. `Godot --headless --fixed-fps 60 --path Projeto -s res://testes/bots/bot_chefe.gd -- res://cenas/chefes/chefe_ares.tscn 0.25 150` (`BOTLOG=1` mostra as fases). Resultado final (reação 0,25 s): vence os 5 deuses; Ares é o único que ainda tira 2 de vida; com reação 0,4 s o robô perde para Ares e demora demais com Hades (ele não arrisca chegar perto).
- **Depende de pessoas jogando:** se a esfera/onda são puláveis com um toque curto no Espaço, se "passar por trás" de Ares é descoberto sem ler o objetivo, se Ares (2º) está mais difícil que Hades/Poseidon, e a duração total de cada luta (robô: 25–60 s).

## Rodada de melhorias — Etapa 4 (23/11): polimento e executável
- **Contraste:** avisos de ataque com halo escuro + traço claro na cor do ataque (`chefe.gd: _borda`, `_borda_elipse`) — legíveis no piso vermelho de Ares; trilha da esfera com halo. HUD: placa escura atrás de vida e tentativas, folhas maiores (32 px), texto do objetivo e contador com contorno.
- **Franjas dos recortes:** `ferramentas/cenarios/limpar_franjas.py` (despill da cor complementar em pixels semitransparentes e na borda de 2 px, alpha < 24 → 0, `--reforcar_verde` para os corais de Poseidon). Aplicado nas L2/L3 de Ares, Hades, Poseidon e Zeus em `Projeto/assets/cenario/` (originais continuam em `Drive/03_cenarios/*/camadas`). Comparação: `Drive/08_validacao/etapa4/franjas_antes_depois.png`.
- **Piso × personagens:** corrigido na Etapa 3 (`_topo_piso`).
- **Volumes:** `ferramentas/audio/nivelar_sfx.py` nivela os 21 efeitos (compressor + ganho + limitador) com alvos por categoria: avisos −13 dB médio, golpes/dano −14 a −16, ações −18, UI/passos −19. Saída em `Drive/05_audio/global/sfx/v002` e no jogo. Música toca 3 dB abaixo (`Audio.MUSICA_DB`). Não há trilha de ambiente separada (o "ambiente" é a própria música da fase).
- **Executável:** `Projeto/export_presets.cfg` (Windows Desktop, PCK embutido, sem a pasta `testes/`; preset Linux só para teste). Modelos de exportação 4.7.2 em `~/.local/share/godot/export_templates/4.7.2.stable/` (baixados só os 2 arquivos necessários do .tpz com `~/tools/tpl/pega.py`, leitura por intervalo HTTP). Exportar: `Godot --headless --path Projeto --export-release "Windows Desktop"` → `Projeto - CG/Entrega/AscensaoAoOlimpo_Windows/AscensaoAoOlimpo.exe` (+ `LEIA-ME.txt`, zip `Entrega/AscensaoAoOlimpo_Windows_v1.zip`).
- **Validação possível na VM:** o build Linux equivalente abre e roda o menu sem erros (sem áudio por falta de placa na VM). O template de release ignora `-s` (scripts de teste), então o roteiro jogável foi validado no editor; **o .exe precisa ser aberto no Windows** (abertura, controles, pausa, áudio, salvar/continuar, final).

## Rodada 2 — Etapa 1 (23/11): leitura dos avisos de combate
- Texto dos avisos medido pela largura real (`chefe.gd: _texto_aviso`, nunca corta); Ares agora mostra "RECUE" + seta para onde ir. Conferido em 1280×720 e na janela padrão 1152×648.
- Formas próprias por ataque (a área desenhada continua sendo `_zona_golpe()`): Ares = faixa + setas deslizando na direção da estocada; Poseidon = linha de crista ondulada + espuma correndo; Hades = rachaduras em zigue-zague que crescem + elos de corrente surgindo; Zeus = mira no chão (anel, cruz e marcas nas bordas da área).
- Linguagem corporal por fase: preparação = recua e brilha quente (pulsando); golpe = avança e clareia; recuperação = azulado, inclinado, "ATAQUE!".
- Inimigos comuns atacam um de cada vez (`_vez_do_comum`, folga de 450 ms em tempo de jogo) e não se empilham (~70 px entre eles). Teste no Estige com o protagonista colado em dois inimigos: os ataques saem alternados.
- Dicas de 1ª ocorrência nas arenas/áreas (mesmas chaves do Jardim): aviso no chão e guarda aberta. As dicas (`hud.dica`) agora aparecem no topo central, sem cobrir objetivo nem personagens.
- `testes/visuais/captura.gd`: ação `fases` (posição e fase de cada inimigo).

## Rodada 2 — Etapa 2 (23/11): personagens integrados aos cenários
- **Sombra nos pés** (`scripts/sombra.gd`, criada pelo jogador e por `chefe.gd`): 3 elipses suaves; fica no chão durante o pulo, encolhendo e clareando com a altura.
- **Realce de silhueta** (`essencia.gdshader`, uniform `cor_realce`): luz de recorte na borda interna, mais forte em cima. Protagonista = dourado; cada chefe/inimigo = cor do próprio ataque. Separa os dois quando se cruzam.
- **Estátua de Ares atenuada:** `arena_chefe.gd` ganhou `@export atenuar: Array[Rect2]` → `shaders/atenuar.gdshader` (lê a tela, escurece, dessatura e achata o contraste com borda elíptica). Na arena de Ares: `Rect2(730, 90, 250, 360)`.
- **Onda de Poseidon** (`onda.gd`): corpo = exatamente a área de dano (rampa baixa atrás → crista que se enrola na frente), contorno escuro para ler no azul, crista branca com balanço lateral, respingos à frente, traço claro na borda dianteira (onde começa o perigo) e rastro baixo e apagado atrás (inofensivo: dá para cair ali).
- Capturas antes/depois: `Drive/08_validacao/rodada2_etapa2/` (`antes_depois.jpg`, `zoom_cruza.jpg`, `zoom_onda.jpg`).

## Rodada 2 — Etapa 3 (23/11): interface enxuta
- **Espelho:** "[E] Girar espelho" (tecla desenhada + texto medido) aparece junto ao objeto só quando dá para interagir. Na ativação: feixe engrossa e clareia, anel se expande no receptor, receptor fica com halo pulsando, e o portal passa a "meio aceso" com a legenda "FALTA O ESPINHEIRO" (aberto = branco, "SAÍDA LIBERADA"). Depois do flash o feixe fica fino para não disputar com o combate.
- **Objetivo** muda por passo (espelho → Espinheiro → portal) e um objetivo novo substitui o anterior sem piscar (`hud.mostrar_objetivo` cancela o tween anterior).
- **Controles:** a linha completa saiu da tela durante o jogo (fica na pausa). Dicas sob demanda: "A / D · mover  Espaço · pular" no início do Jardim, "J" nas dicas de combate, "E" no espelho, e "Esc · pausa" uma vez por sessão nas arenas.
- **Camadas da tela:** HUD de vida/tentativas no canto, objetivo à esquerda (some sozinho), dica na faixa do topo central, avisos de perigo no chão/mundo. Conferido numa captura com os três ao mesmo tempo (`Drive/08_validacao/rodada2_etapa3/jardim_juntos.jpg`).

## Protótipo de jogabilidade (23/11): travessia de Poseidon
- **Cena:** `cenas/areas/travessia_poseidon.tscn` (`scripts/travessia.gd`), entre a área 07 e a arena de Poseidon (`area07.proxima_cena` → travessia → `chefe_poseidon`). Mesma fase (`fase_id = poseidon`, tentativas compartilhadas; "Continuar" retoma aqui).
- **Peças existentes:** fundo da área 07 (L1 + L2), plataformas = fatias da arte do piso de Poseidon, onda = `onda.gd` (mesmo visual da arena), avisos na mesma linguagem (faixa baixa, crista ondulada, espuma, "PULE!", som `aviso_carga`).
- **Trajeto:** chão → plataforma curta → plataforma longa (ondas) → chão com o portal. As ondas saem da fonte à direita da plataforma longa a cada 1,9 s, anunciadas 0,9 s antes, a 260 px/s; somem na borda esquerda (não atingem quem espera na plataforma anterior). Da plataforma curta dá para assisti-las e escolher a hora de entrar.
- **Sem punição pesada:** a onda daqui tem `dano = 0` e só empurra para trás (`jogador.empurrar()`, 0,45 s sem controle); perto da borda o empurrão joga na água, e a água devolve à última plataforma pisada, sem gastar tentativa. Dicas de 1ª vez: crista/pulo e "caiu na água".
- **Robô** (`testes/bots/bot_travessia.gd`): "atento" (espera a onda passar e pula as que vêm de frente) atravessa em ~3 s sem empurrões, com reação de 0,2 a 0,5 s; "ingênuo" (só corre) leva ~15 s, 8 empurrões e 4 quedas. Capturas em `Drive/08_validacao/prototipo_travessia/`.

## Travessia de Poseidon — polimento (23/11)
- **Reinício grátis:** na travessia a confirmação da pausa diz "Reiniciar sem gastar tentativa?" (`hud.reinicio_gasta_tentativa = false`); reinicia no começo do trecho com o mesmo contador. Cair na água continua devolvendo à última plataforma pisada (mesma vida, mesmas tentativas).
- **Aviso × comando:** na preparação aparece "ONDA CHEGANDO" sobre a fonte (que borbulha) e o caminho da onda marcado fraco. "PULE!" (com seta) aparece sobre o jogador só quando há perigo para ele: na plataforma longa, onda vindo na direção dele, ainda não passou e contato previsto em ≤ 0,7 s (`JANELA_PULE`), contando a velocidade da onda + a do jogador quando ele anda de encontro a ela, e também a onda que ainda vai sair da fonte. Some quando a onda passa; nunca aparece nas plataformas seguras.
- **Plataformas:** `ferramentas/cenarios/plataformas_travessia.py` gera `assets/cenario/poseidon/travessia_plat_<n>.png` a partir do piso de Poseidon: laterais e base em pedra quebrada (o topo, alinhado à colisão, fica intacto) e parte de baixo molhada. Por cima das bases: água translúcida e espuma baixa, irregular e apagada (decorativa), diferente da crista da onda perigosa (contorno escuro, crista branca alta, sobre a plataforma).
- **Testes** (`testes/teste_travessia.gd -- <parado|andando|seguro|queda|reinicio|chegada>`): parado = PULE! 0,73 s antes do contato e some depois; andando de encontro = 0,57 s antes; plataforma segura = nunca aparece; queda = volta à plataforma 1 com vida 3→3 e tentativas 3→3; reinício = volta ao começo (x 220) com tentativas 3→3; chegada = entra na arena de Poseidon. Robô atento atravessa sem empurrões; ingênuo leva 8 empurrões e 4 quedas.
- **Pendente:** ninguém jogou o trecho pela primeira vez ainda.

## Rodada 3 — Etapa 1 (23/11): Subida ao Olimpo
- **Cena:** `cenas/areas/subida_olimpo.tscn` (`scripts/subida_olimpo.gd`), entre a área 09 e a arena de Zeus (`area09.proxima_cena` → subida → `chefe_zeus`). Fase `zeus` (mesmas tentativas; "Continuar" retoma aqui).
- **Trajeto:** patamar seguro (574) → plataforma 1 (515) → plataforma 2 (450) → topo com o portal (385). Plataformas geradas da arte do piso de Zeus com `ferramentas/cenarios/plataformas_quebradas.py` (genérico: piso, prefixo, topo, larguras). Pontes do fundo (L2) afastadas (modulate) para não parecerem caminho.
- **Raio:** `scripts/raio_marcado.gd` (mesma linguagem do raio do chefe: marca que se fecha na largura real de 90 px, mira, coluna fraca, som `raio_aviso` → relâmpago, clarão, `raio_queda`, tremor). 1º raio = demonstração no meio da plataforma 1 (jogador ainda no patamar seguro, dica "Marca no chão = o raio vai cair ALI"). Depois, enquanto o jogador está nas plataformas 1–2, cada raio marca onde ele está (aviso 1,0 s, intervalo 1,3 s). Patamar e topo são seguros.
- **Regra de queda (diferente da travessia, explicada na tela):** queda nas nuvens = −1 de vida e volta à última plataforma; raio = −1 de vida. Sem vida = gasta 1 tentativa e recomeça do patamar; sem tentativas, volta à área 09. Reiniciar pela pausa gasta tentativa (como nas arenas).
- **Testes** (`testes/teste_subida.gd -- <area09|demo|parado|desvia|queda|morte|chegada>`): área 09 → subida; demo = 1 raio, 0 acertos, vida 3; parado sob o raio = −1 vida; desviando = sem dano; queda = volta à plataforma 2 com vida 3→2 e tentativas 3→3; morte = tentativas 3→2 e "TENTE NOVAMENTE"; chegada = arena de Zeus. Menu "Continuar" retoma na subida. Capturas: `Drive/08_validacao/subida_olimpo/`.

## Rodada 3 — Etapa 2 (23/11): rota alternativa no Estige
- `cenas/areas/area05_hades.tscn` ganhou o nó `RotaLateral` (`scripts/rota_lateral.gd`). Dois caminhos: **ponte** (vencer as almas → portal do chão, como antes) ou **lateral**: alavanca no chão à esquerda (x 250) → ponte levadiça baixa (correntes, som, tremor, faíscas verdes) → pedra de acesso (one-way, dá para passar por baixo) → levadiça → **salto** de ~110 px (pontas marcadas com luz verde, dica "Espaço · salte") → trilha de pedra superior → arco "SAÍDA" (x 1062, y 400).
- Bordas caminháveis com musgo luminoso (lê-se a trilha no fundo escuro). Plataformas da arte do piso de Hades (`plataformas_quebradas.py` → `assets/cenario/hades/lateral_plat_*.png`).
- `arena_chefe.gd: sair_por_rota()`: sair pela lateral vale com almas vivas. Ação `interagir` (E) agora existe também nas arenas/áreas, na travessia e na subida.
- Estado da alavanca não é salvo: reiniciar a área ou retomar pelo menu volta com a alavanca levantada e as 3 almas (coerente com as outras áreas).
- **Testes** (`testes/teste_estige.gd -- <ponte|lateral|lateral_sem_alavanca|reinicio>`): ponte = sai para Hades com 0 almas; lateral = sai para Hades em ~4 s com 3 almas vivas; sem puxar a alavanca não há como subir; reiniciar = alavanca fechada e 3 almas. "Continuar" no menu retoma na área 05.

## Rodada 3 — Etapa 3 (23/11): Bênção de Afrodite
- **Habilidade:** ação `magia` (tecla **K**, registrada no `EstadoTeste`) → `scripts/bencao.gd` (filho do protagonista) dispara `scripts/projetil_magico.gd`: reto, na direção em que o herói olha, 640 px/s, alcance 520 px, dano 1, recarga 1,4 s. Espada (J) e interação (E) intactas. A espada continua melhor de perto (sem recarga, mesmo dano).
- **Desbloqueio e salvamento:** `EstadoTeste.tem_bencao()` = `fase_essencia >= 1` (a essência já é salva): fica para sempre depois de Afrodite, sobrevive a morte/reinício, e saves antigos de quem passou por Afrodite já têm a bênção. "Novo jogo" zera.
- **HUD:** selo rosa ao lado da vida com a recarga em arco e a tecla K; pulsa e toca um som sutil quando fica pronto. Pausa lista "K bênção".
- **Ensino (início de Ares, área 03):** "Vigia de Ares" parado atrás de uma muralha de fogo (`scripts/fogo_barreira.gd`, camada 8: bloqueia o jogador e deixa passar projéteis). Dois disparos derrubam o vigia, o fogo apaga e os dois espartanos chegam (config `vigia`/`depois` em `inimigos_config`). Sem a bênção, vira encontro normal.
- **Escudo de Ares:** disparo pela frente com a guarda alta é rebatido: faíscas claras, som e texto "BLOQUEADO!" (`scripts/texto_flutuante.gd`); na abertura (recuperação) acerta.
- **Testes** (`testes/teste_bencao.gd -- <cenário>`): sem_bencao = K não dispara; vitória sobre Afrodite = desbloqueia e salva essência 1; ensino_ares = fogo + 1 vigia → 2 disparos → vigia morto, fogo apagado, 2 espartanos; escudo_ares = de frente 12→12 (bloqueado), na abertura 12→11; morte_reinicio = bênção mantida e ensino refeito; save_antigo = bênção ativa. Robô contra Afrodite e Ares sem mudança.

## Rodada 3 — Etapa 4 (23/11): assinatura visual e sonora por fase
- `scripts/ambiente_fase.gd` (modo = fase): **Ares** brasas finas subindo (faixa baixa + forja densa na arena) + crepitação; **Hades** névoa baixa esverdeada rolando (NoiseTexture, 2 camadas, atrás dos personagens) + água escura/gotas/correntes; **Poseidon** respingos claros nas bordas (sem contorno escuro: a onda perigosa tem contorno e crista alta) + mar; **Zeus** nuvens lentas + trovão distante a cada 8–15 s (estrondo grave abafado e clarão frio de 7% no céu — o aviso do raio é agudo e marca o chão de amarelo); na arena de Zeus sem trovões ambientes. **Afrodite**: pétalas no feixe do espelho (`espelho_luz.gd`).
- Ligado em `arena_chefe.gd` (`_ambiente()`, pela `fase_id`; `SEM_AMBIENTE=1` desliga para medir), `travessia.gd` (espuma nas bordas) e `subida_olimpo.gd`. Menu desliga o ambiente.
- Sons sintetizados: `ferramentas/audio/ambiente.py` → `Drive/05_audio/global/ambiente/v001` e `assets/audio/sfx/amb_*.ogg`. `Audio.ambiente(nome, db)` toca em loop no canal Efeitos, entre −20 e −17 dB (abaixo da música e dos avisos).
- Desempenho (VM com renderização por software, então os números são altos para tudo): Ares 78,7 × 80,7 ms sem ambiente; Hades 75,6 × 65,2 ms (a névoa em tela cheia é o efeito mais caro); Poseidon 85,8 × 85,8 ms. Em placa de vídeo real a diferença é desprezível; conferir no notebook.

## Teclas configuráveis (rodada 3, extra)
- `scripts/controles.gd` (`class_name Controles`): ações `mover_esquerda`, `mover_direita`, `pular`, `atacar`, `magia`, `interagir`, `pausa` com teclas padrão; salva em `user://opcoes.cfg` seção `[controles]` (volumes preservados). `definir()` troca as teclas se a nova já estiver em uso; `restaurar_padrao()`; `resumo()` e `tecla(acao)` para textos.
- `scripts/tela_controles.gd`: tela "Controles" (clique na ação → aperte a nova tecla), aberta pelo menu inicial e pela pausa.
- Dicas, objetivos e selos de tecla (espelho, alavanca, ícone da bênção) leem a tecla atual em vez de texto fixo. `historia.gd` continua com Espaço/Esc fixos.
- Testes: `testes/teste_controles.gd -- passo1` e depois `-- passo2` (redefinição, troca, ataque e pausa com teclas novas, persistência, restaurar). Capturas: `testes/visuais/captura_controles.gd` → `Drive/08_validacao/controles/`.

## Fase 1 visual — Etapa 1 (23/11): Jardim dos Espelhos
- Antes/depois: `Drive/08_validacao/fase1/antes/`, `depois_jardim/`, `comparativo_jardim.jpg`.
- Novos assets (Flux, `ferramentas/cenarios/prompts/fase1_v004_jardim.json`, fundo verde recortado por `recortar_magenta.py --cor verde --corte_vazio`; originais em `Drive/03_cenarios/fase_01_afrodite/v004_jardim/`): `assets/cenario/afrodite/{espelho_moldura, espelho_pedestal, receptor, receptor_aceso, arco, arco_interior, piso}.png` via `ferramentas/cenarios/jardim_objetos_v004.py` (2x o tamanho de exibição; o piso é preenchido sólido dentro da silhueta; `arco_interior` = máscara da abertura do arco).
- Camadas do Jardim (`ferramentas/cenarios/jardim_v004.py`): colunata sem as duas colunas baixas (atrás do espelho e do portal), jardins e montanhas com névoa quente e leve desfoque. O Santuário ainda usa as camadas originais.
- `espelho_luz.gd`: giro com tween (passa do ponto e volta), reflexo segue o ângulo animado, brilho varrendo o vidro (`shaders/vidro_espelho.gdshader`), setas correndo pelo reflexo + ponto/mancha de luz onde bate, receptor carrega 0,7 s (anel) antes de acender (`resolvido` só vira true ao acender). SOL = (0.4157, 1) para o reflexo em -60° acertar o encaixe do novo arco.
- `portal_jardim.gd` (nó `Portal/Visual`): estados 0 apagado, 1 desperto (receptor aceso), 2 liberado; interior com `shaders/portal_interior.gdshader`; `encaixe()` = posição do receptor.
- `ambiente_jardim.gd`: fachos de sol, poeira, pétalas ao vento, halos atrás do espelho e do portal; primeiro plano com `shaders/balanco_folhagem.gdshader`, um pouco escurecido, e vinheta quente.
- Aviso do Espinheiro: faixa laranja forte no chão (o mármore novo é claro).

## Fase 1 visual — Etapa 2 (24/11): Santuário de Afrodite e travessia
- Conceitos `prompts/fase1_v005_santuario.json` (A terraço/mar, C pátio acima das nuvens); **aprovado C_s7** pelo mockup com personagens e HUD reais (`Drive/08_validacao/fase1/mockup/`, cenas de mockup guardadas lá em `cenas/`).
- Camadas por edição Flux do C_s7 (`prompts/fase1_v006_santuario_camadas.json`, chave **azul #0000FF**, `recortar_magenta.py --cor azul`): `assets/cenario/afrodite/santuario_{ceu,meio,frente}.png` + `braseiro.png` via `ferramentas/cenarios/santuario_v006.py` (faixa levemente escurecida/dessaturada atrás dos personagens). Originais em `Drive/03_cenarios/fase_01_afrodite/v006_santuario/`.
- `chefe_afrodite.tscn`: fundos [céu (paralaxe 0.025), arquitetura+chão (parado)], frente = roseiras (0.045), sem `piso` (o chão é o da pintura; pés em y 574 no pé da escadaria).
- `ambiente_santuario.gd` (criado pela `arena_chefe.gd` quando `fase_id == "afrodite"` e há chefe): braseiros fora da faixa de combate com chama animada (opaca) + brilho aditivo, rosácea pulsando, fachos baixos da direita, poeira e pétalas vermelho-escuras.
- Travessia: `encontro.gd` → `teste_afrodite.atravessar_portal()` (herói entra e some no redemoinho, tela rosa → dourada) → `EstadoTeste.entrada_pendente` → `arena_chefe` chama `hud.entrada(cor, titulo, subtitulo)` (cor some, nome do lugar com faixa escura) e o chefe espera 2,2 s antes do primeiro golpe. O painel "Trecho concluído" não aparece mais na vitória do Jardim.

## Fase 1 visual — Etapa 3 (24/11): ataque de Afrodite e mais animação
- `chefe.gd`: exports `quadros_preparo`/`quadros_golpe` (animações "preparo" e "golpe_esp" montadas com quadros de "atacar" — sem render novo), `estilo_projetil = "petalas"`, `ponto_carga`. Afrodite: preparo [8..14] (ergue a crescente, chega à pose em 80% da preparação), golpe [15..22] (estende a crescente; continua na recuperação). Trajetória, dano, `preparacao` 0,9 / `duracao_golpe` 0,2 / recuperação, ponto de disparo e área de acerto (raio 16) **inalterados**.
- Preparação (`_desenhar_carga_petalas`): pétalas espiralam até a crescente e formam a esfera (contorno escuro, núcleo rosa, centro branco, raios girando). Disparo: clarão + rastro da crescente até a mão no mesmo quadro do som `projetil_disparo`.
- `esfera_petalas.gd` (estende `projetil.gd`): núcleo visível = área de acerto, pétalas orbitando, brilho no chão, rastro pálido (`petalas_soltas.gd`); no impacto ou na borda da arena (x 214/1096) desfaz-se em pétalas que flutuam e caem.
- Fogo dos braseiros: `shaders/fogo.gdshader` (ruído fractal subindo, línguas de fogo, rampa de cor) atrás da borda da bacia + brilho aditivo e fagulhas.
- `shaders/ceu_vivo.gdshader`: nuvens derivando (Jardim e Santuário), mar cintilando e cascata correndo (Jardim). Santuário: roseiras da frente balançando e raios girando na rosácea.

## Fase 1 visual — Etapa 4 (24/11): validação
- `testes/teste_fase1.gd -- <jardim|pulo|contato|vitoria>` (headless, `--fixed-fps 30`; `DIST_PULO` opcional, padrão 130 px):
  jardim = carga do receptor, portal 0→1→2, travessia leva ao Santuário; pulo = sem dano; contato = −1 vida por esfera e esfera se desfaz; vitória = essência 1, bênção, saída para `area03_ares`.
- Clipe com áudio: `--write-movie clip.avi` (Movie Maker, 60 fps, MJPEG + PCM) + ffmpeg → `Drive/08_validacao/fase1/ataque/clipe_ataque_afrodite.mp4`.
- Comparativos e capturas: `Drive/08_validacao/fase1/` (`resumo_fase1.jpg`, `comparativo_jardim.jpg`, `comparativo_santuario.jpg`, `ataque/ataque_fases.jpg`).

## Fase 2 visual — Etapa 1 (24/11): animação do escudo e da estocada de Ares
- Poses novas renderizadas do mesmo rig/lança/escudo: `ferramentas/sprites/poses_ares.py` (via `render_sprites.py --poses`, opção nova): IK nos braços (alvos no mundo), giro de tronco/pernas e orientação da lança corrigida pela mão. Ações: guarda (loop), bloqueio, preparo, estocada, recupera. Render em **384 px com zoom 1.95** (mesma escala de pixel dos 256 px; a lança estendida cabe no quadro):
  `python -I render_sprites.py -- ares.glb saida --size 384 --zoom 1.95 <args de arma do personagens.sh> --poses poses_ares.py --anims ... --range "guarda:1000:1012:1,bloqueio:1100:1108:1,preparo:1200:1213:1,estocada:1300:1307:1,recupera:1400:1413:1"`.
  Quadros em `Projeto/assets/characters/ares/<pose>/` e `Drive/06_prontos_para_o_jogo/personagens/ares/v002_poses/`.
- `chefe.gd`: `poses_extras` {nome: [fps, loop]} carrega as pastas; `_alinhar_pes()` mantém os pés no lugar com quadros de tamanhos diferentes; com "guarda": ESPERA = guarda/andar, PREPARANDO = preparo (chega à pose em 80%), GOLPE = estocada (30 fps), RECUPERANDO = recupera; bloqueio = escudo cede (pose + recuo do sprite), faíscas no escudo e som `escudo_bloqueio`; estocada = som `estocada` + poeira (`poeira.gd`) + rastro fino até a ponta (`ponta_lanca`). Tempos, alcance, avanço e dano **inalterados** (deslocamento continua na lógica). `SEM_POSES=1` volta ao visual antigo (comparação).
- Sons: `ferramentas/audio/sfx_ares.py` → `escudo_bloqueio.ogg`, `estocada.ogg`.
- Teste: `testes/teste_ares_ciclo.gd [pasta]` (estocada evitada recuando no aviso → contra-ataque na abertura → golpe pela frente bloqueado). Capturas antes/depois em `Drive/08_validacao/fase2/{antes,depois}/ciclo/`, clipe `depois/clipe_ciclo_ares.mp4`.

## Fase 2 visual — Etapa 2 (24/11): entrada da fortaleza × arena
- Golpe do protagonista: o arco e a linha desenhados por cima do sprite ("T") foram removidos (`ataque_jogador.gd::_draw`); só a espada do sprite mostra o golpe.
- **Entrada (área 03, "Portões da Fortaleza")**: conceito A_s5 (`prompts/fase2_v001.json`), camadas por edição (`prompts/fase2_v002_entrada_camadas.json`, chave verde, L2_meio_b) → `assets/cenario/ares/entrada_{ceu,meio,frente}.png`; `ferramentas/cenarios/entrada_ares_v002.py` tira o roxo do despill no ferro. Céu com paralaxe 0.025, cenário e frente parados (correntes da frente coincidem com as do fundo). `ambiente_entrada_ares.gd`: fogo por shader nos 5 braseiros (os 2 da frente na frente dos personagens) e estandartes balançando (`shaders/estandartes.gdshader`).
- Muralha de fogo (`fogo_barreira.gd`): 4 chamas por shader (`fogo.gdshader` ganhou `escala_v` e `densidade`), brasas na base, **passagem da magia** (faixa + setas na altura do projétil, -95) e **mira no vigia** (`_fogo.alvo`), só enquanto o fogo está aceso e há bênção.
- **Arena**: piso de pedra clara `assets/cenario/ares/piso_arena.png` (s13), `ambiente_arena_ares.gd` (estandartes balançando, forja tremulando, luz quente baixa nas laterais). Estátua continua atenuada.
- Comparativo: `Drive/08_validacao/fase2/comparativo_cenarios.jpg`; mockups e cenas de mockup em `fase2/mockup/`.

## Fase 2 visual — Etapa 3 (24/11): preparação para Ares
- Área 03: depois do vigia entra **um** espartano com `tipo_ataque = "estocada"` lenta (preparo 1,4 s, golpe 0,3, recuperação 1,7, avanço 120, alcance 110), com o mesmo aviso de faixa/setas/"RECUE" de Ares e dicas próprias (`_ligar_dicas`: chaves "estocada" e "estocada_abertura"). O segundo espartano (golpe "corpo") tem `"reserva": true`: só entra 1 s depois que o primeiro cai (`_reserva` em `arena_chefe.gd`).
- Na arena, Ares combina a mesma estocada (1,0 s) com a guarda frontal do escudo.
- Teste: `testes/teste_entrada_ares.gd [pasta]` (fogo barra o herói → 2 magias derrubam o vigia → 4 estocadas evitadas recuando e contra-ataques na abertura → 2º espartano entra sozinho → portal → `chefe_ares`). Saves de teste agora ficam em `$HOME/tools/saves/` (o /tmp da VM é apagado ao reiniciar).

## Fase 2 visual — Etapa 4 (24/11): validação
- Testes (saídas em `Drive/08_validacao/fase2/testes_log.txt`): `teste_entrada_ares.gd`, `teste_ares_ciclo.gd`, `teste_bencao.gd escudo_ares|ensino_ares`, `teste_ares_vitoria.gd` (golpe final na abertura → essência 2 → área 05). Obs.: a ação `vencer` do `captura.gd` não vence Ares de frente (o escudo bloqueia); use o teste de vitória.
- Clipe: Movie Maker com `--fixed-fps 30 --write-movie x.avi` (assim os testes que contam quadros mantêm o ritmo) + ffmpeg → `Drive/08_validacao/fase2/clipe_combate_fase2.mp4`.
- Comparativos: `comparativo_cenarios.jpg`, `comparativo_ciclo_ares.jpg`.

## Fase 3 visual — Etapa 1 (24/11): ataques de Hades
- Poses novas do mesmo rig/machado: `ferramentas/sprites/poses_hades.py` (derivado de `poses_ares.py`; a direção da arma é medida pelo vértice mais distante da mão = cabeça do machado). Ações: guarda, correntes_{preparo,golpe,recupera} (ergue o machado acima da cabeça → crava à frente → curvado, exposto), machado_{preparo,golpe,recupera} (machado atrás do ombro → corte horizontal → arma baixa). Render 384 px, zoom 1.95. Frames em `assets/characters/hades/<pose>/` e `Drive/06_prontos_para_o_jogo/personagens/hades/v002_poses/`. (Os GLBs `hades_ataque.glb`/`hades_cortar.glb` do Tripo foram testados: a arma some/gira de costas — não usados.)
- `chefe.gd`: `poses_ataque` {ataque: [preparo, golpe, recupera]}, `sons` {"<ataque>_preparo/_golpe/_recupera": sfx}, `estilo = "hades"`: faixa = correntes (`_corrente`) rompem o chão em 0,1 s dentro da área de dano, onda de choque e lascas; na recuperação afundam e apagam em 0,7 s e fica uma cicatriz no chão; machado = arco espectral varrendo de trás do ombro para a frente. Tempos, alcance, dano e zonas inalterados. `SEM_POSES=1` também desliga estilo e sons (comparação).
- Sons: `ferramentas/audio/sfx_hades.py` → correntes_rachar, correntes_irromper, correntes_afundar, machado_corte.
- Teste: `testes/teste_hades_ciclo.gd [pasta|-] [ficar]` (faixa: sair → sem dano / ficar → −1; contra-ataque na recuperação; machado: recuar → sem dano; contra-ataque). Save de teste `$HOME/tools/saves/save_hades.json`.

## Fase 3 visual — Etapa 2 (24/11): travessia do Estige
- `ambiente_estige.gd` (criado pela arena em `area05_hades`): água do fundo com reflexo lento (`shaders/agua_estige.gdshader`, só nos pixels escuros da faixa do rio), barqueiro-silhueta atravessando com lanterna fria, almas-silhueta translúcidas na margem oposta, luz discreta na alavanca e luz fria na saída da ponte.
- Névoa do Hades (`ambiente_fase.gd`) agora cinza-fria (o verde vivo fica só para perigos e interações).
- `rota_lateral.gd`: som `correntes_baixar` (catraca com a duração da descida), rastro na ponta da levadiça descendo, brilho + setas quando ela encosta ("já dá para atravessar"), arco tracejado do salto até a trilha de cima.
- Rota lateral reposicionada (pedido do Pedro): alavanca x 340 com pedestal lavrado, runa e braço de bronze animado; ressalto junto ao portão (205–300, y 470) → sacada do prédio da esquerda (280–450, y 362) → levadiça (450–640) → salto → terraço do templo (740–935, y 300) → saída em x 905. Passa por cima da ponte, longe das almas.
- Testes `teste_estige.gd` (ponte, lateral, lateral_sem_alavanca, reinicio) e menu "Continuar" OK. Comparativo `Drive/08_validacao/fase3/comparativo_estige.jpg`.

## Fase 3 visual — Etapa 3 (24/11): câmara do trono de Hades
- `ferramentas/cenarios/hades_trono_v002.py` → `assets/cenario/hades/trono_fundo.png` (o verde vivo do fundo vira azul-frio e perde saturação; tudo escurece menos o trono, ponto focal atrás de Hades) e `trono_frente.png` (estante e Cérbero quase em silhueta). O verde fica só para os ataques de Hades e para o que é interativo.
- `ambiente_trono_hades.gd` (criado pela arena em `chefe_hades`): colunas em silhueta nas bordas com fio de luz fria, luz localizada (aditiva) no trono, na faixa de combate e nos braseiros, chamas espectrais azuladas por shader (`fogo.gdshader` com cores frias) e cinzas caindo.
- Comparativo `Drive/08_validacao/fase3/comparativo_arena_hades.jpg`.

## Fase 3 visual — Etapa 4 (24/11): Estige no chão pintado + validação
- `arena_chefe.gd`: exports `y_chao` (padrão 574), `chao_x` (extensão da colisão) e `paredes` (x das paredes invisíveis). Jogador, inimigos e portal seguem `y_chao`; névoa de `ambiente_fase.gd` também. As outras arenas não mudam (padrão).
- `area05_hades`: sem o `piso.png` desenhado; o chão é a calçada pintada do fundo (`y_chao = 655`, colisão 120–1103, paredes 110/1110, fundo sem paralaxe para a calçada ficar parada sob os pés).
- Rota lateral nova (pedido do Pedro, marcações em `rota_v3_aberta.png`): alavanca x 340 (o tampo do pedestal, y 607, é um degrau) → margem de pedras (125–225, y 540) → base do templo esquerdo (215–330, y 432) → topo da escadaria (300–455, y 335) → levadiça (455–625, y 335) → salto → terraço do templo do meio (700–830, y 305) → porta do templo acesa (SAÍDA, x 790). Cada degrau ≤ 108 px (o pulo alcança ~136). Sem a levadiça o terraço fica longe demais.
- Testes: `teste_estige.gd` (ponte 2,8 s, 0 almas; lateral 4,3 s, 3 almas vivas; lateral_sem_alavanca não chega; reinício fecha a levadiça e conta tentativa; parâmetro opcional de pasta grava capturas). `teste_hades_ciclo.gd` (sair da faixa 3→3 / ficar 3→2, desvio do machado, contra-ataques 14→12). `teste_hades_vitoria.gd` (essência 3 salva, "Continuar" → `area07_poseidon`). `teste_ares_vitoria.gd` reconfirma que as arenas padrão não mudaram.
- Capturas: `Drive/08_validacao/fase3/depois/estige_v4/`, `comparativo_estige_v2.jpg`, clipe `depois/clipe_ataques_hades_trono.mp4`.

## Correção (24/11): segundo espartano caía no limbo (área 03)
- Causa: o reforço "reserva" (x 1000) nascia em x + 120 = 1120, fora da parede (1110) e do chão (até 1103); caía para sempre e a área nunca abria o portal.
- `arena_chefe._criar_inimigo` agora prende o x de nascimento entre as paredes/chão (+50/−60) e `_process` tem uma rede de segurança: inimigo abaixo de `y_chao + 250` volta para o chão.
- `teste_entrada_ares.gd` verifica o segundo espartano em pé dentro da arena antes de derrotá-lo (antes: x 1098, y 1446; depois: x 927, y 574, no chão). Capturas `Drive/08_validacao/fase2/correcao_segundo_espartano/`.
- Executável re-exportado: `Entrega/AscensaoAoOlimpo_Windows/` e `Entrega/AscensaoAoOlimpo_Windows_v3.zip` (LEIA-ME com notas da versão 3).

## Fase 4 visual — Etapa 1 (24/11): tridente e onda de Poseidon
- Poses novas do mesmo rig/tridente: `ferramentas/sprites/poses_poseidon.py` (derivado de `poses_hades.py`). onda_preparo (firma os pés e ergue o tridente acima da cabeça), onda_golpe (1º quadro já com as pontas cravadas no chão), onda_recupera (curvado, recolhendo o tridente baixo), tridente_{preparo,golpe,recupera} (recua com as pontas para a frente → estocada horizontal → arma baixa), guarda. Onda: 384 px/zoom 1.95; tridente: 448 px/zoom 2,275 (a estocada não cabe em 384). Frames em `assets/characters/poseidon/<pose>/` e `Drive/06_prontos_para_o_jogo/personagens/poseidon/v003_poses/`.
- `chefe.gd` estilo "poseidon" (desenhado num nó por cima do sprite, `_sobre`): água sobe em espiral do ponto do impacto até a cabeça do tridente e forma uma esfera girando, poça com anel de espuma no chão; no golpe, rastro de água da descida + jorro, anel de choque e espuma no ponto onde a onda nasce; estocada com pontas pingando na preparação e jato de água na altura das pontas; recuperação com gotas e poça encolhendo. Posições medidas nos quadros (`PONTA_IMPACTO`, `CABECA_TRIDENTE_*`, `PONTAS_*`).
- `onda.gd`: nasce em 0,1 s do jorro; crista desenhada mais alta que a área de dano (lábio que enrola e quebra em respingos a cada ~0,4 s, tubo escuro, veios claros), borda dianteira branca do chão até a altura da área de dano, lençol de espuma baixo atrás (inofensivo). Na borda da arena a onda se desfaz (0,75 s, sem colisão, som `onda_quebrar`). Área de dano, velocidade, tempos e alcance inalterados.
- Sons: `ferramentas/audio/sfx_poseidon.py` → onda_acumular, onda_impacto, onda_quebrar, tridente_estocada (`Drive/05_audio/fase_04_poseidon/sfx_v002/`).
- Teste: `testes/teste_poseidon_ciclo.gd [pasta|-] [ficar]` (onda pulada 3→3 e pouso na espuma sem dano / ficar 3→2; contra-ataque na recuperação da onda; tridente: recuar → sem dano; contra-ataque 14→12). Capturas `Drive/08_validacao/fase4/antes|depois/ciclo/`, `comparativo_ciclo_poseidon.jpg`, clipe `depois/clipe_ciclo_poseidon_etapa1.mp4`.

## Fase 4 visual — Etapa 2 (24/11): travessia de Poseidon
- A onda da travessia é a mesma `onda.gd` da arena (crista enrolando, espuma atrás, desfaz-se na borda esquerda sem colisão). Continua com dano 0 e empurrão; cair na água devolve à última plataforma.
- Fonte das ondas desenhada (`travessia.gd::_desenhar_fonte`, nó `Fonte` por cima da plataforma longa): bacia de pedra em concha com pilar e tridente esculpido, borbulhas sempre; na contagem ("ONDA CHEGANDO", agora acima do tridente) a água sobe em espiral até uma esfera sobre o tridente e a bacia transborda, com o som `onda_acumular` (o `aviso_carga` ficou bem baixo); no lançamento, jorro + anel de espuma + `onda_impacto`.
- Plataformas v2 (`ferramentas/cenarios/plataformas_travessia.py`): pedra envelhecida no tom cinza-esverdeado das rochas pintadas, manchas de musgo na linha d'água, escorridos de umidade suaves na face; topo alinhado à colisão intacto. Espuma baixa também na base da plataforma longa. v1 e v2 em `Drive/03_cenarios/fase_04_poseidon/travessia_plat_v1|v2/`.
- Testes (`teste_travessia.gd`): parado = PULE! 0,73 s antes do contato e some depois; andando de encontro = 0,57 s; plataforma segura = nunca; queda = volta à plataforma 1, vida 3→3, tentativas 3→3; reinício = x 220, tentativas 3→3; chegada = arena de Poseidon. Robô atento 3,2 s sem empurrões; ingênuo 15,5 s, 8 empurrões, 4 quedas (igual a antes).
- Capturas `Drive/08_validacao/fase4/antes|depois/travessia/`, `comparativo_travessia.jpg`, clipe `depois/clipe_travessia_etapa2.mp4`.

## Fase 4 visual — Etapa 3 (24/11): três lugares de Atlântida, cada vez mais fundo
- `shaders/mar_vivo.gdshader`: anima só os pixels de água/espuma da pintura (ondulação + faixas de brilho), com `forca`, `escurecer` e `tingir` (cor do lugar).
- **Ruínas Alagadas** (`ambiente_ruinas_poseidon.gd`): mar agitado (forca 1), luz de tempestade cinza-esverdeada, arrebentação periódica em 4 rochas da pintura, borrifo levado pelo vento e chuva fina. Faixa de combate: `atenuar` (Rect2 140,300 → 1160,630, `atenuar_forca` 0,45 — export novo em `arena_chefe`).
- **Travessia** (`travessia.gd`): outro enquadramento da mesma ruína (zoom 1,3 no mar e na escadaria), azul de entardecer, água calma (forca 0,55) e fundo mais escuro → plataformas destacadas; nó `Destaques`: quina molhada com reflexo correndo em todas e concha gravada com halo calmo nas plataformas seguras (a longa, perigosa, não tem). Saída: mergulho (água sobe da base com bolhas) e a arena abre com "Abismo de Atlântida / Sob a cúpula, Poseidon aguarda" em azul fundo (`entrada_pendente`).
- **Arena / cúpula** (`ambiente_cupula_poseidon.gd`, `shaders/raios_agua.gdshader`): raios de luz filtrados que somem antes da faixa de combate (limite 66% da altura), cáustica na piscina (filha do piso, atrás dos personagens), bolhas, partículas em suspensão, vinheta escura, fundo tingido de azul profundo; pilar de luz central atenuado na faixa de combate (`atenuar` 520,200 → 820,620, força 0,7) para a crista da onda não sumir no brilho.
- Comparativo `Drive/08_validacao/fase4/comparativo_cenas.jpg`.

## Fase 4 visual — Etapa 4 (24/11): validação
- `testes/teste_poseidon_fluxo.gd [pasta]`: área 07 → travessia → mergulho → arena com o título de chegada; `testes/teste_poseidon_vitoria.gd`: essência 4 → `area09_zeus`. Junto com `teste_travessia.gd`, `bot_travessia.gd` e `teste_poseidon_ciclo.gd`, todos OK (log em `Drive/08_validacao/fase4/testes_log.txt`).
- Entregas: `Drive/08_validacao/fase4/` — `antes/` e `depois/` no mesmo enquadramento, `comparativo_ciclo_poseidon.jpg`, `comparativo_travessia.jpg`, `comparativo_cenas.jpg`, `fluxo_fase4.jpg`, clipes `depois/clipe_luta_cupula_final.mp4` e `depois/clipe_travessia_etapa2.mp4`.

## Fase 5 visual — Etapa 1 (24/11): raios de Zeus
- Poses novas do mesmo rig/cajado: `ferramentas/sprites/poses_zeus.py` (derivado de `poses_hades.py`): guarda, raio_preparo (firma os pés e ergue o cajado acima da cabeça), raio_golpe (1º quadro já apontando para o alvo), raio_recupera (curvado, cajado baixo = guarda aberta), furia (para a Etapa 3). 384 px, zoom 1,95. Frames em `assets/characters/zeus/<pose>/` e `Drive/06_prontos_para_o_jogo/personagens/zeus/v002_poses/`.
- `chefe.gd` estilo "zeus": nó `_atras` (filho da arena, logo antes do herói: por cima do piso, atrás dos personagens) desenha a marca — fundo escuro + preenchimento azul-elétrico (lê sobre o dourado), anel que se fecha até a borda real (90 px) no impacto, bordas brancas, faíscas na borda, coluna fraca —, o raio (caminho irregular com semente por golpe, 4 ramificações + 3 ramos rasteiros, tremulação, clarão localizado no chão) e a cicatriz com brasas na recuperação. `_sobre`: eletricidade se acumulando na ponta do cajado (esfera, arcos, fio para o céu), clarão na ponta e arco até o raio no golpe, faíscas apagando na recuperação.
- Raio duplo: 2ª marca violeta com anel duplo, "2º RAIO!" e som próprio (`raio_aviso2`, `sons.raio_preparo2`); na fúria, contagem ◆◇ / ◆◆ sobre a marca (a abertura só vem depois do 2º). Tempos, dano e área inalterados.
- Sons: `ferramentas/audio/sfx_zeus.py` → raio_carga, raio_aviso2, raio_estalo, raio_dissipar, zeus_furia (`Drive/05_audio/fase_05_zeus/sfx_v002/`).
- Teste: `testes/teste_zeus_ciclo.gd [pasta|-] [ficar]` (sair da marca 3→3 / ficar 3→2; contra-ataque na recuperação; fúria; 2ª marca segue o herói; nenhuma abertura entre os dois raios; esquiva dos dois; contra-ataque depois do 2º). Capturas `Drive/08_validacao/fase5/antes|depois/ciclo/`, `comparativo_raios_zeus.jpg`, clipe `depois/clipe_raios_zeus_etapa1.mp4`.

## Fase 5 visual — Etapa 2 (24/11): Subida ao Olimpo
- `raio_marcado.gd` reescrito com a linguagem do raio da arena: marca escura + azul-elétrico, anel que se fecha até 90 px, faíscas, fio de carga descendo das nuvens; impacto com raio ramificado, clarão localizado e ramos rasteiros; cicatriz com brasas por 1,4 s (já não fere). Sons `raio_carga` → `raio_estalo` → `raio_dissipar`. O nó entra na árvore logo antes do jogador (por cima das plataformas, atrás do herói). Demonstração no patamar seguro e regras inalteradas.
- Altura progredindo: `shaders/distancia_subida.gdshader` na L2 — pontes e ruínas à esquerda/embaixo distantes (névoa azulada, transparentes), templo e escadaria no alto à direita nítidos com borda quente (a meta perto da saída). Nó `Nuvens` (z −9): banco de nuvens macias (gradiente radial) sob as plataformas do meio, topo pegando luz quente, derivando devagar.
- Nó `Destaques`: quina dourada fina com reflexo correndo em todas as plataformas (topo = colisão), faixa de pouso pulsando logo após a borda de chegada (plataformas 1–3) e halo de lugar seguro no patamar e no topo.
- Trovão ambiente (`ambiente_fase.gd`, modo zeus) agora só no alto do céu, violeta-acinzentado e difuso, com um raio fino e distante, som grave baixo — o raio que fere é azul-elétrico, cai até o chão, tem marca, carga aguda e estalo seco.
- Testes `teste_subida.gd`: área 09 → subida; demo 1 raio, 0 acertos, vida 3; parado −1; desviando sem dano; queda volta à plataforma 2 (vida 3→2, tentativas 3→3); morte tentativas 3→2; chegada à arena. Capturas `Drive/08_validacao/fase5/antes|depois/subida/`, `comparativo_subida.jpg`, clipe `depois/clipe_subida_etapa2.mp4`.

## Fase 5 visual — Etapa 3 (24/11): o confronto final
- `scripts/ambiente_trono_zeus.gd` (criado pela arena em `chefe_zeus`): céu tempestuoso derivando (`ceu_vivo` na L1), relâmpagos distantes só no céu e nas laterais (violeta, sem som), chuva fina, laterais escurecidas; chegada com feixe de luz descendo sobre o trono que assenta num brilho calmo (ponto focal) + título "Trono dos Céus / Diante do trono, o rei dos deuses" (`entrada_pendente` setado pela subida). Faixa de combate mais tranquila: `atenuar` 140,400 → 1140,660, força 0,5.
- Fúria (meia vida): clarão violeta breve, som `zeus_furia`, a tempestade escurece e os relâmpagos do céu ficam 3× mais frequentes; Zeus faz a pose `furia` por 1,2 s assim que volta à guarda (`chefe.gd::_pose_furia`), antes do primeiro raio duplo.
- Vitória: a queda de Zeus apaga a carga do cajado e a marca; a tempestade enfraquece em 2,4 s (violeta some, chuva para, raios de luz dourada abrem o céu); `_vitoria` espera 2,6 s em Zeus (2,0 nas outras) antes do selo; depois "Continuar" → epílogo. O herói não fica mais congelado no pisca da invulnerabilidade na vitória.
- Teste `testes/teste_zeus_final.gd <romper|entregar> [pasta]`: chegada, fúria (pose), vitória, `jornada_concluida` salva no arquivo, epílogo → escolha → créditos no menu → "Rever o final" reabre o epílogo. Capturas `Drive/08_validacao/fase5/depois/final/`, `comparativo_arena_final.jpg`.

## Fase 5 visual — Etapa 4 (24/11): validação
- Subida (`teste_subida.gd`): área 09 → subida, demonstração, esquiva, parado −1, queda com retorno, morte, chegada à arena; `teste_retomada_subida.gd`: menu "Continuar" retoma na subida. Luta (`teste_zeus_ciclo.gd`, com e sem "ficar"): sair da marca, dano dentro dela, esquiva dos dois raios, contra-ataque na recuperação. Final (`teste_zeus_final.gd romper|entregar`): jornada concluída salva, epílogo, as duas escolhas até os créditos, "Rever o final". Regressão: vitória de Ares, ciclo de Poseidon. Robô `bot_chefe.gd` 8 s contra Zeus sem dano (leitura com o personagem em movimento). Log `Drive/08_validacao/fase5/testes_log.txt`.
- Entregas: `Drive/08_validacao/fase5/` — `antes/` e `depois/`, `comparativo_raios_zeus.jpg`, `comparativo_subida.jpg`, `comparativo_arena_final.jpg`, clipes `depois/clipe_subida_final.mp4` e `depois/clipe_luta_zeus_final.mp4`.
- Executável re-exportado (24/11): `Entrega/AscensaoAoOlimpo_Windows/` e `Entrega/AscensaoAoOlimpo_Windows_v4.zip` (LEIA-ME com notas da versão 4: Poseidon e Zeus).
- Arena de Zeus (24/11, pedido do Pedro): sem a plataforma `piso.png`; o chão é o mármore pintado do fundo (`y_chao = 578`, borda da frente do piso em y ≈ 582). Testes do ciclo OK; exe e zip v4 refeitos.
- Arena de Poseidon (24/11, pedido do Pedro): sem a plataforma `piso.png`; o chão é o anel de pedra pintado na frente da piscina (`y_chao = 614`, fundo sem paralaxe), cáustica agora sobre a piscina pintada, respingos da borda seguem `y_chao`. Ciclo e vitória OK; exe e zip v4 refeitos.

## Rodada de polimento — cópia isolada (24/11)
- Trabalho no worktree `../ascensao-polimento` (branch `polimento`, criado a partir de `main` d21c7c8; `.godot` copiado do principal). A integração ao `main` depende da aprovação do Pedro.

### Prioridade 1 — ataque de espada do protagonista (arena de Ares)
- **Problema medido:** o clipe "atacar" (18 quadros) era esticado por velocidade sobre preparo+golpe+recuperação (0,57 s); na janela de acerto (0,10–0,22 s) apareciam os quadros 2–5 (lâmina erguida para trás). A pose de contato (lâmina à frente, quadros 8–10) só aparecia depois que a janela fechava.
- **`scripts/visual_personagem.gd`:** durante o ataque o quadro é escolhido pela fase (não por velocidade): preparo → quadros 2–7, golpe (janela de acerto) → 8–10, recuperação → 11–17. Funciona igual virado para os dois lados (o Visual já espelha com `scale.x = lado`).
- **`scripts/ataque_jogador.gd`:** som de corte no início da janela (não mais no aperto do botão); `resultado` = vazio / bloqueio / acerto (bloqueio detectado pela mudança de `bloqueios_total` do alvo); rastro curto da ponta da lâmina (6 amostras, arco do ombro, cor muda com o resultado); efeitos por resultado — vazio: só um fio claro que some; bloqueio: estrela e faíscas laranja em leque voltando para o herói (+ as faíscas e o `escudo_bloqueio` que o Ares já tinha); acerto: corte diagonal branco + anel quente abrindo no ponto de contato (+ o clarão vermelho do inimigo). `z_index = 2` (efeitos por cima do alvo). Dano, alcance (zona 134×134 a 80 px) e tempos (0,10 / 0,12 / 0,35 s) inalterados.
- **Teste `testes/teste_espada.gd [pasta]`:** 6 casos (vazio, bloqueio, acerto × direita/esquerda), mesmo enquadramento. Resultado: os 6 detectados certo; na janela de acerto aparecem os quadros 8–9 (o 1º valor lido, 6, é o quadro anterior à atualização do sprite); vida de Ares 12→12 (vazio, bloqueio) e 12→11 (acerto). Antes (mesmo teste no `main`): quadros 2–5 na janela, mesmo dano.
- Entregas `Drive/08_validacao/polimento/p1_espada/`: `antes/`, `depois/`, `comparativo_espada.jpg`, `clipe_espada_tres_resultados.mp4`, `clipe_espada_antes.mp4`, `clipe_espada_zoom_lento_sem_audio.mp4` (recorte ampliado, metade da velocidade, sem áudio — para conferir a leitura só pela imagem).
- **Arena de Ares sem a plataforma** (pedido do Pedro, 24/11): `chefe_ares.tscn` sem `piso_arena.png`; o chão é o pátio pintado (`y_chao = 598`, borda da frente da pintura em y ≈ 605–615; L2 sem paralaxe para o chão não escorregar). Testes: `teste_ares_ciclo` (estocada evitada, contra-ataque 12→11, golpe pela frente bloqueado), `teste_ares_vitoria` (→ área 05), `teste_espada` (6 casos iguais). Captura `Drive/08_validacao/polimento/p1_espada/sem_piso/`.

### Prioridade 2 — onda de Poseidon integrada à pintura
- **`scripts/onda.gd` (só desenho):** paleta pintada (`AZUL_FUNDO` 0.07,0.30,0.46 · `AZUL_MEIO` 0.20,0.52,0.70 · `AZUL_LUZ` 0.62,0.86,0.94, perto da piscina da cúpula e do mar da Travessia) em camadas translúcidas (78 / 75 / 70% de opacidade), tubo translúcido; contorno escuro reduzido (6 px a 80% → 3 px a 32%) e só na base e na traseira — a crista branca dispensa contorno; espuma irregular (bolhas de tamanhos variados ao longo do topo, ruído estável `_ruido`) e respingos variados; frente branca na borda da área ativa com sombra fina; lençol de espuma atrás com menos contraste (16% / 20% → antes 28%).
- Área de dano, velocidade, empurrão da Travessia (dano 0) e dano da arena inalterados.
- Testes: `teste_poseidon_ciclo` (saltar a crista sem dano e pousar na espuma residual 3→3; tocar a parte ativa 3→2; contra-ataques OK); `teste_travessia` parado/andando/seguro/queda iguais aos anteriores; `bot_travessia` atento 0 empurrões, ingênuo 8 empurrões e 4 quedas (empurrão preservado).
- Entregas `Drive/08_validacao/polimento/p2_onda/`: `antes/` (rodado no `main`) e `depois/` no mesmo enquadramento, `comparativo_onda_zoom.jpg`, `comparativo_onda_quadro_inteiro.jpg`, `clipe_onda_arena_travessia.mp4`.

### Prioridade 3 — menos sobreposição na interface (caso principal: Zeus)
- **`scripts/hud_jogo.gd`:** prioridade do aviso — enquanto há golpe anunciado (inimigo em preparo/golpe ou `raio_marcado` no grupo `raios_marcados`), a faixa de dica e o painel de objetivo recuam para 12% (self_modulate no nó e nos filhos) e dicas novas entram numa fila, mostradas 0,35 s depois que o golpe passa. `dica(..., fixa = true)` para a dica que explica o próprio aviso (raio de demonstração da Subida). Objetivo: texto completo na 1ª vez da sessão; nas seguintes (reinício/nova tentativa) só a 1ª frase, por ≤ 2,5 s; a pausa sempre mostra o completo.
- **`scripts/arena_chefe.gd`:** dicas de ação mais curtas ("Marca no chão = onde o golpe cai. Saia dela.", "Guarda aberta: ataque agora!", "Zeus furioso: agora são dois raios.").
- **`scripts/chefe.gd` (Zeus):** na fúria, rótulo "1º DE 2 RAIOS" / "2º RAIO!" e a contagem ◆◇/◆◆ acima da cabeça do herói (atrás dele na ordem de desenho, nunca por cima); contagem ◆◇/◆◆ também sobre Zeus até o 2º impacto (a guarda só abre depois). A marca continua sendo a área real.
- **`scripts/raio_marcado.gd`:** entra/sai do grupo `raios_marcados`. **`scripts/subida_olimpo.gd`:** dica da demonstração com `fixa`. **`testes/visuais/captura.gd`:** ação `esc` também dispara a ação `pausa` (tecla configurável).
- Testes: `teste_zeus_ciclo` (com e sem "ficar"), `teste_zeus_final`, `teste_subida` (demo, desvia, chegada), `teste_poseidon_ciclo`, `teste_espada` (6), `teste_entrada_ares` — todos iguais aos anteriores. Capturas antes (`main`) e depois em 1280×720 e na janela padrão 1152×648, e a pausa nas duas: `Drive/08_validacao/polimento/p3_interface/` (`comparativo_interface_zeus.jpg`, `janela_padrao.jpg`).

### Prioridade 4 — rota lateral do Estige integrada à arquitetura
- **`scripts/rota_lateral.gd`:** `_desenhar_apoios()` — pilar de pedra (fiadas, aresta iluminada, capitel) sob a margem de pedras até o chão; mísulas cravadas na parede e correntes presas ao alto na base do templo e no topo da escadaria (+ pilar curto); duas colunas sob o terraço do templo do meio descendo até a água. Os pilares somem na névoa embaixo (alfa decrescente) para não virarem blocos. Lajes no tom frio das pedras pintadas (`modulate` 0.78,0.84,0.82). Bordas caminháveis viraram um fio frio e discreto (sem o verde forte nem as bolinhas); o verde vivo ficou só na alavanca, na faixa de pouso do salto (nova, no começo do terraço, depois que a levadiça baixa) e na porta da saída; as setas na levadiça e o arco tracejado do salto continuam mostrando o próximo passo.
- **`shaders/verde_contido.gdshader`** (novo) na camada da frente (portões das bordas, força 0,95) e **`shaders/agua_estige.gdshader`** com `verde_menos` 0,8 no fundo, poupando o retângulo da porta da saída: o verde forte da pintura vira um cinza-esverdeado frio. Aplicado em `scripts/ambiente_estige.gd`. Topo das lajes = colisão (inalterado).
- Testes `teste_estige.gd`: lateral (sai em 4,3–4,5 s com as 3 almas vivas), lateral sem alavanca (não chega), ponte (2,8 s, 0 almas), reinício (alavanca fecha, tentativas 2). Comparativos no mesmo enquadramento (antes no `main`): `Drive/08_validacao/polimento/p4_estige/comparativo_estige.jpg` (antes da alavanca e com a levadiça baixada) e `comparativo_estige_zoom.jpg`.
- **Estige — alavanca do outro lado (ideia do Pedro, 24/11):** a alavanca foi para a direita (x 1010), depois da ponte; só funciona com todas as almas derrotadas (`rota_lateral.liberada()`; travada = runa e cristal vermelhos, texto "Derrote as almas", som de trava e dica). Derrotar as almas não abre mais o portal da direita (`arena_chefe`: exports novos `portal_ao_vencer = false` e `objetivo_ao_vencer` na área 05); a saída é o portal na porta do templo, no fim da trilha. No lugar antigo da alavanca ficou um bloco de pedra (degrau até as pedras). Corrente do mecanismo sobe da alavanca e corre pelo alto da caverna até a coluna da levadiça. Objetivo: "Derrote as almas do Estige. Depois, puxe a alavanca à direita e suba pela trilha até a porta do templo."
- Testes `teste_estige.gd` (casos novos/ajustados): trancada (almas vivas → não abre), lateral (almas derrotadas → alavanca → volta e sobe → portal do templo em ~8,8 s), lateral_sem_alavanca (não sai), ponte (com as almas derrotadas, a direita não é saída), reinicio (fecha de novo, tentativas 2). Captura `Drive/08_validacao/polimento/p4_estige/comparativo_alavanca_direita.jpg`.
- Rodada de polimento integrada ao `main` (24/11, aprovada pelo Pedro; fast-forward do branch `polimento`). Executável v5: `Entrega/AscensaoAoOlimpo_Windows/` e `Entrega/AscensaoAoOlimpo_Windows_v5.zip` (LEIA-ME com notas da versão 5).

## Portais temáticos — 1ª entrega: portal para Ares (24/11, cópia isolada)
- Branch `portais` no worktree `../ascensao-polimento` (a partir de `main` e49a42b). Integração ao `main` só com aprovação.
- **Como era:** depois de vencer Afrodite no Santuário, o painel "Continuar" trocava direto de cena para a área 03; não havia objeto no cenário. A retomada pelo menu depois da vitória voltava para a própria arena.
- **Cena reutilizável:** `scripts/portal_tematico.gd` (Node2D; `destino` = afrodite|ares|hades|poseidon|zeus, `altura`, `tempo_abrir`, `vao_uv`). Arte em `assets/portais/<destino>/` (moldura com a passagem transparente, folha_esq/folha_dir, emblema). Estados FECHADO (portas fechadas, emblema grande nas portas e menor no lintel, brasa respirando nas juntas), ABRINDO (as folhas correm para trás dos batentes e o emblema das portas se parte ao meio — shader de metades —, fagulhas caindo da junta, som `portal_abre` + metal) e LIBERADO (passagem com profundidade: brilho no fundo na cor do destino, sombra interna do batente, raios e brasas subindo; luz no chão saindo da passagem; emblema do lintel aceso). Sinais `liberou` e `entrou`; a lógica de desbloqueio/troca de cena fica com a cena que usa o portal. Luzes e partículas são quentes e sem contorno/pulso (diferentes dos avisos de combate).
- **`scripts/arena_chefe.gd`:** exports `portal_destino` e `portal_x`; o portal entra fechado no cenário (atrás do herói) desde o começo da luta. Vitória: selo → salvar com `cena_atual = proxima_cena` (retomar pelo menu já vai ao destino) → painel "Continuar" → o painel fecha, o portal abre, o herói volta a andar → ao entrar: caminha ao centro, some na luz do destino, fade na cor do destino → próxima cena com `entrada_pendente` (área 03 abre com "Portões da Fortaleza / O portão de Ares se fechou atrás de você"). `chefe_afrodite.tscn`: `portal_destino = "ares"`.
- **`scripts/chefe.gd`:** ao morrer, o chefe redesenha (antes o último aviso — ex.: "PULE!" de Afrodite — ficava congelado na tela).
- **Arte (ComfyUI, Flux 3 Klein, ver docs/PROMPTS.md):** escolhidos moldura s47 (batente de ferro e pedra com brasas e um encaixe redondo no lintel, onde vai o emblema), folhas s31 (cortada na junta central, x 358 de 768: duas metades de 358 px) e emblema s31 (escudo de bronze atravessado pela lança; o selo antigo de Ares é elmo com lanças cruzadas). Recorte `recortar_magenta.py --cor verde --corte_vazio`. Passagem medida na moldura: `vao_uv` (0.30, 0.33, 0.40, 0.67). Brutos/recortes/prévia em `Drive/03_cenarios/portais/v001_ares/`.
- **Testes:** `testes/teste_portal.gd <cena> <entrar|menu> [pasta]` — entrar: portal fechado no início (estado 0), vitória salva `cena_atual = area03_ares`, abre, herói entra → `area03_ares.tscn`; menu: depois da vitória, "Continuar" do menu → `area03_ares.tscn`. Regressão: vitória de Ares → área 05; Estige lateral. Entregas `Drive/08_validacao/portais/ares/`: `comparativo_portal_ares.jpg`, `estados_zoom.jpg`, `clipe_portal_ares.mp4`.
- **Ajuste pedido por Pedro (24/11): o portal cai quando o deus morre.** Durante a luta o portal fica fora de cena (`escondido`), para não poluir a arena nem competir com os avisos de golpe. 0,7 s depois da morte do chefe, `portal.cair()`: o portão desce do alto acelerando (rastro quente), crava no chão com tremor de câmera, poeira de pedra dos dois lados, brasas, um leve achatamento e uma marca de brasa no chão (som: aterrissar + impacto + metal); sinal `pousou`. Depois segue igual: selo → salvar → "Continuar" → abre → entrar. `teste_portal.gd` agora confere que o portal está fora de cena na luta e que pousa no chão (y 574) antes do painel; capturas `Drive/08_validacao/portais/ares/queda/` (01_luta … 09_destino) e `clipe_portal_ares_queda.mp4`.

## Portais temáticos — demais destinos (24/11, cópia isolada, branch `portais`; Pedro aprovou Ares + queda: "Pode continuar assim")
- **Onde ficam:** Hades → cai na arena de Ares quando Ares morre (`chefe_ares.tscn: portal_destino = "hades"`); Poseidon → arena de Hades (`chefe_hades`); Zeus → arena de Poseidon (`chefe_poseidon`); Afrodite → Jardim dos Espelhos (substitui o visual do `portal_jardim.gd`). Depois de Zeus a entrada no epílogo continua como era (sem portal de Cronos: não acrescentava à história).
- **`portal_tematico.gd`:** tabela `MEDIDAS` por destino (passagem e encaixe do lintel medidos na arte; `vao_uv` no inspetor ainda sobrepõe). Estilo por destino — impacto da queda: Ares poeira+brasas; Hades poeira e névoa verde fria na base, que recua quando abre (som de correntes); Poseidon respingos com gravidade (som de onda) e as "folhas" são uma cortina d'água que escorre sem parar (shader) e se parte ao meio; Zeus um raio desce junto com o portão e eletricidade corre pela moldura, mais forte ao abrir. Novo `desperto`/`despertar()` (símbolo apagado → aceso) e `encaixe()`.
- **`portal_jardim.gd` (Afrodite):** mantém a API do Jardim (`definir_estado(0|1|2)`, `encaixe()`), agora montando o portal temático: 0 portões fechados e símbolo apagado; 1 o feixe do espelho chega ao receptor e o símbolo acende (luz rosa correndo pelo arco); 2 Espinheiro vencido → os portões de filigrana se abrem. `ALTURA = 213` para o encaixe ficar exatamente onde o feixe a −60° chega (com 250 o puzzle deixava de resolver: o teste pegou). O receptor (disco) continua no mesmo lugar.
- **`arena_chefe.gd`:** chegada por portal mostra a entrada falando do portão que ficou para trás (Hades: "As correntes se fecharam atrás de você"; Poseidon: cortina d'água; Zeus: portão do Olimpo).
- **Arte (ComfyUI, Flux 3 Klein, `ferramentas/cenarios/prompts/portais_v002_demais.json`):** escolhidos Hades moldura s47 / folhas s31 (junta x 382) / emblema s31 (elo partido); Poseidon moldura s47 / folhas s31 (água, junta x 384) / emblema s47 (tridente no medalhão de conchas); Zeus moldura s47 / folhas s31 (junta x 382) / emblema s31 (raio dourado); Afrodite moldura s31 / folhas s31 (junta x 388) / emblema s31 (rosa no crescente). Brutos, recortes, prévias e `debug_medidas.jpg` em `Drive/03_cenarios/portais/v002_demais/`.
- **Testes:** `teste_portal.gd` (agora tira o escudo frontal antes do golpe final, senão Ares bloqueia) — Ares→área 05 (Hades), Hades→área 07 (Poseidon), Poseidon→área 09 (Zeus): portal fora de cena na luta, cai e pousa no chão da arena, vitória salva o destino, abre, herói entra. `teste_fase1.gd jardim [pasta]` com save novo (`saves/save_jardim.json`): receptor acende → portal desperto (1) → Espinheiro vencido → liberado (2) → Santuário. Regressão: Estige lateral, final de Zeus (jornada concluída, epílogo, "Rever o final"). Entregas em `Drive/08_validacao/portais/` (`estados_*.jpg`, `clipe_portais_hades_poseidon_zeus.mp4`).

## Morte dos deuses: o corpo se desfaz no próprio elemento (24/11, pedido de Pedro; branch `portais`)
- **Como era:** ao morrer, o chefe ficava na pose de derrota, parado (parecia flutuar) até a troca de cena.
- **Agora:** `chefe.gd` — `desintegracao` (a arena define com o `fase_id`), `_iniciar_desfazer()`: depois de um instante na pose de derrota (Zeus: 0,8 s, para a queda dele aparecer), o sprite se desfaz por um corte de ruído com borda brilhante na cor do elemento (uniforms `desfazer`, `cor_desfazer`, `sentido` no `shaders/essencia.gdshader`, que já era o material de todos os personagens; com 0 nada muda) e solta partículas na frente que avança: Afrodite corações e pétalas subindo (dos pés para a cabeça); Ares brasas e cinzas (da cabeça para os pés); Hades névoa verde subindo e se espalhando; Poseidon água que despenca, bate no chão e espirra; Zeus faíscas e arcos curtos atravessando o corpo (espalhado). Um som por elemento. Ao fim o sprite some.
- **`arena_chefe.gd`:** a espera antes do selo passou de 2,0 s para 2,4 s (Zeus 2,6 → 2,9 s) e o portal cai 1,3 s depois da morte (antes 0,7 s), para o deus se desfazer primeiro e o portão chegar em seguida, sem se atropelarem.
- **Teste:** `testes/teste_desintegrar.gd <cena_do_chefe> [pasta]` — mata o chefe, captura 5 quadros e confere `desfaz = 1`, corpo invisível e partículas (os 5 chefes passam). Regressão: portal (retomada pelo menu), final de Zeus (epílogo, "Rever o final"). Entregas: `Drive/08_validacao/desintegracao/` (`desintegracao_5.jpg`, `clipe_desintegracao.mp4`).
- Portais temáticos + desintegração integrados ao `main` (24/11, aprovado pelo Pedro; fast-forward do branch `portais`). Executável v6: `Entrega/AscensaoAoOlimpo_Windows/` e `Entrega/AscensaoAoOlimpo_Windows_v6.zip` (LEIA-ME com notas da versão 6). Dois .uid soltos no main (idênticos aos do branch) foram movidos para `Projeto - CG/_reserva_uid/` para o merge passar.
- Arena de Hades (24/11, pedido do Pedro): sem a plataforma `piso.png`; a luta acontece no piso pintado do salão do trono (`y_chao` 574, padrão: os pés ficam logo antes da borda escura da frente, y ≈ 585). Vitória e ciclo de Hades OK. (Obs.: `teste_hades_vitoria` agora relata a própria arena como 'cena depois' porque a troca só acontece quando o herói entra no portal; o fluxo completo é coberto por `teste_portal`.)

## Estige refeito: ruínas que emergem (24/11, pedido do Pedro — "fase muito feia"; branch `estige`)
- **Saiu:** pilares desenhados por código, mísulas, correntes de elos ("O") pela caverna, ponte levadiça, lajes `lateral_plat_*`, bloco da alavanca antiga e o caminho pela esquerda.
- **Agora (`scripts/rota_lateral.gd`):** a alavanca (à direita, só com as almas derrotadas) manda uma onda de luz verde pela água até a esquerda e as ruínas emergem uma a uma, com respingos/lascas e tremor: toco de coluna que rompe a calçada (x 380–460, topo 545), coluna (490–570, 445), coluna (600–680, 350) e pórtico de duas colunas diante da porta do templo (700–830, 305) → porta = saída. Antes de puxar, anéis verdes fracos marcam onde cada ruína dorme. A base de cada ruína acompanha a linha d'água pintada em perspectiva (540/500/425); colisão só depois de emergir.
- **Arte (ComfyUI, `ferramentas/cenarios/prompts/estige_poseidon_v004.json`):** `assets/cenario/hades/ruina_coluna_a.png` (coluna_a s47), `ruina_coluna_b.png` (coluna_b s47), `ruina_capitel.png` (capitel_largo s47); recorte verde + limpeza extra do verde residual (pixels com G > max(R,B)+18).
- **Teste:** `teste_estige.gd` lateral reescrito (puxa, espera emergir, sobe toco → colunas → pórtico → porta): sai para a arena de Hades em 11,8 s; lateral_sem_alavanca não chega; trancada não abre; reinício volta tudo submerso. Capturas em `Drive/08_validacao/estige_ruinas/`.

## Sem plataformas "voando" em Poseidon e Zeus (24/11, pedido do Pedro; branch `estige`)
- **Área 07 (Ruínas Alagadas) → praia:** fundo novo `assets/cenario/poseidon/area07_praia.png` (praia v004 s6104, 1536×864 → 1280×720) no lugar das camadas antigas; sem `piso`, sem primeiro plano e sem `atenuar`; a luta acontece na calçada de pedra pintada (`y_chao = 600`). `ambiente_ruinas_poseidon.gd`: pontos de arrebentação movidos para as rochas/ondas da nova pintura. Mesmos inimigos e regras; objetivo "Vença os afogados na praia das ruínas."
- **Área 09 (entrada de Zeus) → ponte em primeiro plano:** `assets/cenario/zeus/ponte_frente.png` (ponte v004 s47: tampo de mármore com friso dourado e arcos até a borda de baixo), cobrindo a tela toda. `arena_chefe.gd` ganhou `piso_faixa` (x inicial/final do piso; padrão 190–1120, as outras arenas não mudam) e `piso_afundar` (px da textura: o pé no meio do tampo visto de cima). Área 09: faixa −10…1290, afundar 30. Recorte próprio (alfa pela distância ao verde, reflexo verde trocado por min(G, max(R,B))) — o recorte padrão deixava a ponte rosada.
- **Testes:** `teste_poseidon_fluxo` (área 07 → portal → travessia → arena) e `teste_retomada_subida` OK. `testes/visuais/captura_area.gd` (captura de conferência). Prompts em `ferramentas/cenarios/prompts/estige_poseidon_v004.json` e `zeus_v004_ponte_frente.json`; brutos em `Drive/03_cenarios/v004_estige_poseidon_zeus/`.
- Estige refeito, praia de Poseidon e ponte de Zeus integrados ao `main` (24/11, aprovado pelo Pedro; fast-forward do branch `estige`). Executável v7: `Entrega/AscensaoAoOlimpo_Windows/` e `Entrega/AscensaoAoOlimpo_Windows_v7.zip` (LEIA-ME com notas da versão 7).

## Ajustes pedidos pelo Pedro (24/11, branch `ajustes`)
- **Estige — pé em cima das ruínas:** o topo de cada arte foi medido de novo no alfa depois da limpeza do verde (a coluna_a tinha perdido o topo do capitel: o herói ficava ~45 px acima). `rota_lateral.gd` `ARTE` = coluna_a [114, 396, 119], coluna_b [13, 428, 30], capitel [78, 938, 55]. Conferência: `testes/visuais/captura_estige_ruinas.gd` (pé = topo nas 4 ruínas).
- **Travessia — fonte das ondas:** o tridente cinza desenhado por código virou arte: `assets/cenario/poseidon/fonte_ondas.png` (altar v005 s73: tridente de bronze numa concha de pedra sobre rochas). `travessia.gd` `_altar()` (altura 185 px, borda da concha 0,684 da arte, eixo 0,51); a espiral de água, a esfera sobre o tridente, o transbordar e o jorro continuam por cima.
- **Subida ao Olimpo — escadaria:** as 4 plataformas soltas viraram uma escadaria de mármore (`assets/cenario/zeus/escadaria.png`, v005 s59) que sobe das nuvens até o patamar diante do palácio. Colisão = caminho medido no contorno da arte (pé no meio dos degraus): rampa (250, 737)→(918, 314) e patamar até 1270 (`CAMINHO`, `_y_caminho(x)`). Trechos: pé da escada (seguro, raio de demonstração), degraus (raio marca onde o herói está), patamar (seguro, portal). Sem vãos: não há queda (o código de queda ficou só por segurança).
- **Painel de objetivo menor:** 320 px de largura (antes 400), fonte 15, altura acompanha o texto; depois de alguns segundos vira uma linha curta "▸ 1ª frase" sob o quadro de vida (recua junto durante os avisos); o objetivo completo continua na pausa.
- **Testes organizados:** `Projeto/testes/` = automáticos; `testes/visuais/` = capturas; `testes/bots/` = robôs; `testes/saves/` = saves de início de fase; `testes/LEIA-ME.md`. Novo `ferramentas/rodar_testes.py --godot <exe> [filtro]`: roda 46 testes com o save certo, mostra PASSOU/FALHOU e devolve o save do jogador (Windows/Linux/mac). Testes de vitória (Afrodite, Ares, Hades, Poseidon) atualizados para entrar no portal; `teste_subida` com cenários da escadaria (demo, desvia, parado, subir, morte, chegada). Resultado: 46/46 passaram.

## Dificuldade (24/11, pedido do Pedro; branch `ajustes`)
- **Escolha só no Novo jogo** (Pedro): painel "Escolha a dificuldade" no menu (depois da confirmação de apagar o progresso, se houver) com Fácil, Médio e Difícil e uma linha explicando cada um; fica salva no progresso (`"dificuldade"` 0/1/2; saves antigos = Fácil) e aparece no menu ("· Difícil") e na pausa ("Dificuldade: …").
- **Fácil:** o jogo como era.
- **Médio:** sem dicas — `hud.dica()` e a dica de controles não aparecem; no chefe somem "ATAQUE!" (janela de contra-ataque), "PULE!", "RECUE", "2º RAIO!" e as setas; somem os destaques de caminho (travessia, subida, quinas e anéis das ruínas do Estige, "SAÍDA"). Continuam: as marcas/áreas no chão de onde cada golpe cai (são a regra do jogo), o objetivo, os prompts de interação (alavanca, espelho) e os sons.
- **Difícil** (Pedro: "Rápido e dano dobrado"): Médio + `chefe.aplicar_dificil()` só nos 5 deuses (arena de chefe): preparação ×0,7 (aviso ~30% mais curto), 2º raio ×0,75, recuperação ×0,85, intervalo ×0,75, velocidade ×1,15 e `dano = 2` (corpo, projétil, onda, raio). Inimigos comuns não mudam; tentativas continuam 3. Robô `bot_chefe` (reação 0,2–0,3 s): Poseidon vence, Ares perde (2 erros = sem vida), Hades/Zeus ficam no tempo-limite — é difícil de verdade.
- **Teste:** `testes/teste_dificuldade.gd <facil|medio|dificil|menu>` + 4 entradas no `rodar_testes.py` (50/50 passaram). Captura do painel: `testes/visuais/captura_dificuldade.gd`.
- Ajustes (ruínas, altar, escadaria, painel, testes) e dificuldade integrados ao `main` (24/11, aprovado pelo Pedro; fast-forward do branch `ajustes`). Executável v8: `Entrega/AscensaoAoOlimpo_Windows/` e `Entrega/AscensaoAoOlimpo_Windows_v8.zip` (LEIA-ME com a escolha de dificuldade e notas da versão 8).

## Poderes roubados — 1ª entrega: sistema + Escudo de Ares (25/11, pedido do Pedro; branch `poderes`)
- **Regra (Pedro):** o herói carrega só o poder do ÚLTIMO deus vencido, durante a fase seguinte; na próxima vitória ele se apaga e entra o novo. `EstadoTeste.poder_atual()` sai de `fase_essencia` (1 Afrodite → fase de Ares, 2 Ares → Hades, 3 Hades → Poseidon, 4 Poseidon → Zeus, 5 Zeus → epílogo); nada novo no save, retomar/recomeçar devolve o certo. `tem_bencao()` agora = poder "afrodite" (a Bênção vale só na fase de Ares). `NOMES_PODER`, `USO_PODER`.
- **Tecla K** para todos (ação "magia", agora "Poder do deus" na tela de controles).
- **Escudo de Ares** (`scripts/escudo_ares.gd`, filho do herói): segurar K ergue o escudo (arte = emblema do portal de Ares) por até 0,9 s; nesse tempo qualquer golpe é bloqueado (faíscas, metal, leve recuo, 0,25 s de proteção) — inclusive o dano 2 do Difícil. Soltar/esgotar → recarga 1,6 s. Escudo erguido: anda a 35% e não ataca. `jogador_referencia.gd` chama `tentar_bloquear()` antes de tirar vida.
- **HUD:** o ícone ao lado da vida mostra o poder atual (emblema do deus dentro do selo, cor do deus, arco de recarga/tempo restante, tecla).
- **Troca:** o painel de vitória anuncia "Novo poder até o fim da próxima fase: … (K)" e o que se apagou; no Fácil, ao entrar em cada cena da fase, uma dica lembra a tecla e o uso.
- **Testes:** `testes/teste_poderes.gd <regra|escudo|vitoria_ares>` (+3 no `rodar_testes.py`); `bênção save antigo` agora espera `tem_bencao=false` (essência 2 = Escudo). `rodar_testes.py` também guarda e devolve as teclas do jogador (`opcoes.cfg`) — o teste de controles troca teclas. Visuais: `testes/visuais/captura_poder.gd`, `clipe_escudo.gd`. Entregas `Drive/08_validacao/poderes/` (`escudo.jpg`, `hud.jpg`, `clipe_escudo_ares.mp4`).
- **Escudo nas costas (Pedro):** fora do uso, o escudo fica pendurado nas costas do herói (atrás dele, inclinado, um pouco menor) durante toda a fase de Hades, mostrando que ele carrega o poder; ao segurar K ele passa por cima do ombro para a frente. Captura: `Drive/08_validacao/poderes/escudo_costas.jpg`.
- **2ª entrega — Passo das Sombras (poder de Hades, fase de Poseidon):** `scripts/passo_sombras.gd` (filho do herói, `top_level` para o rastro ficar no mundo). K: o herói vira névoa verde translúcida e dispara ~200 px (0,2 s a 900 px/s) na direção em que olha, no chão ou no ar, sem gravidade; enquanto é névoa fica invulnerável, atravessa o chefe (tira a camada 4 da máscara e devolve ao sair) e a onda não empurra (`onda.gd`). Recarga 1,4 s. Carregando o poder: uma névoa fria sobe dos pés o tempo todo. `jogador_referencia.gd`: em névoa, velocidade reta e `invulneravel()`. Ícone do HUD com o emblema de Hades. Lembrete do poder agora em `hud.lembrar_poder()` (arena, travessia e subida). Teste `teste_poderes.gd passo` (+1 no `rodar_testes.py`); clipe `Drive/08_validacao/poderes/clipe_passo_sombras.mp4`, sequência `passo.jpg`.
- **3ª entrega — Salto da Maré (poder de Poseidon, fase de Zeus):** `scripts/salto_mare.gd`. No ar, apertar pular de novo (ou K) dá um segundo pulo (92% da força) nascido de um jorro d'água com anel de espuma; um por salto, volta ao tocar o chão. Carregando: gotas giram nos tornozelos. `jogador_referencia.gd` chama `pode_pular()/usar()` no ramo do pulo. Teste `teste_poderes.gd salto` (pulo simples 142 px, com o segundo 232 px). Captura `salto.jpg`.
- **4ª entrega — Raio de Zeus no epílogo (Pedro: "Usar no epílogo"):** `historia.gd`: na escolha final o emblema de Zeus pulsa com arcos elétricos sobre os botões; o botão de romper vira "Romper com o Raio de Zeus" e K também escolhe romper (usar o raio). Romper: um raio cai do céu sobre o emblema (som de raio, tremor) antes da página do vínculo rompido. Entregar: o emblema acinzenta e desce, com faíscas escorrendo e se apagando. `teste_zeus_final` romper/entregar continuam passando. Captura `epilogo.jpg`.
- Poderes roubados integrados ao `main` (25/11, aprovado pelo Pedro; fast-forward do branch `poderes`). Executável v9: `Entrega/AscensaoAoOlimpo_Windows/` e `Entrega/AscensaoAoOlimpo_Windows_v9.zip` (LEIA-ME com a tecla K explicada e notas da versão 9).
- **Créditos removidos (25/11, pedido do Pedro):** saiu o botão "Créditos" do menu e o painel de créditos (com "Fim da jornada") que abria depois do epílogo; o fim do epílogo volta direto ao menu ("Rever o final" continua). `EstadoTeste.abrir_creditos` removido; `teste_zeus_final` confere a volta ao menu sem créditos. A linha de controles do menu/pausa diz "K poder" (antes "bênção").
- **Ícone e versão Linux (25/11, pedido do Pedro):** ícone gerado no ComfyUI (`ferramentas/cenarios/prompts/icone_v001.json`, 6 seeds; escolhido s97: medalhão dourado, raio de Zeus atravessando a coroa de louros e as cinco gemas das essências) → `Projeto/icone.png` (256, ícone da janela/projeto) e `Projeto/icone.ico` (16–256, `config/windows_native_icon` e `application/icon` do preset Windows com `modify_resources=true`: o .exe sai com o ícone embutido — conferido com pefile, 6 tamanhos). Preset "Linux" (antes "Linux (teste)") exporta para `Entrega/AscensaoAoOlimpo_Linux/AscensaoAoOlimpo.x86_64` (PCK embutido) + `icone.png`, `LEIA-ME.txt` (Linux) e `criar_atalho.sh` (atalho .desktop com ícone no menu do usuário). Conferido na VM (Linux): o binário extraído do zip abre e mostra o menu. Executáveis v10: `AscensaoAoOlimpo_Windows_v10.zip` e `AscensaoAoOlimpo_Linux_v10.zip` (zip com permissão de execução).

## Fase 1 revisada: prólogo e tutorial do Jardim até a entrada do Santuário (26/11, pedido do Pedro; branch `fase1-tutorial`)
- **Fonte:** `Drive/_doc_base_/Historia_Completa.pdf` (Prólogo e Área 01). Roteiro e sequência aprovados pelo Pedro antes de implementar; decisões: o Jardim ensina em **qualquer dificuldade** (`EstadoTeste.com_dicas()` devolve true dentro de `teste_afrodite.tscn`; Médio/Difícil tiram as dicas só do Santuário em diante) e arte nova para a folha de bronze e a coluna caída.
- **Prólogo (`scripts/historia.gd`, 6 telas):** oficina com a mãe (gesto das duas batidas na bancada e a folha de bronze, com detalhe em moldura `assets/historia/a1b_folha.jpg`) → sonhos → Zeus tenta arrancar a força, o raio parte as vigas e a casa cai sobre a mãe → à noite, a folha amassada nos escombros (mesmo detalhe, escurecido) → **a voz** (sem nome, texto violeta e sussurro: "Os espelhos de Afrodite mostram o que seus olhos não viram. E podem mostrar o caminho até Zeus.") → **tarefa** ("OBJETIVO · Procure os espelhos no Jardim de Afrodite."). Espaço avança (1º toque completa), Esc pula. Chaves novas por página: `inset`, `inset_tom`, `voz`, `tarefa`.
- **Jardim (`scripts/teste_afrodite.gd`, `_tutorial_exploracao()`):** ao entrar, sempre o objetivo da história ("Encontre o espelho de Afrodite: ele pode mostrar o que aconteceu e o caminho até Zeus.") — vale também para quem pulou; dica "A / D · mover" com as teclas configuradas que **some quando o herói anda** (`hud.esconder_dica()`); perto do espelho o objetivo vira "Gire o espelho (tecla) até a luz tocar o disco sobre o portal"; o disco pulsa com uma onda e o rótulo "LEVE A LUZ ATÉ AQUI" (`espelho_luz.gd`); a cada giro que não acerta conta 1, no 2º aparece "Veja onde a luz bate e continue girando até ela tocar o disco do portal."; ao acertar, luz + som + "A luz despertou o portal! Ainda falta vencer o guardião." e a placa "FALTA: VENCER O ESPINHEIRO"; **coluna de mármore caída** (`assets/cenario/afrodite/coluna_caida.png`, x 535, ~40 px de altura, camada 32: só o herói colide) entre o espelho e o Espinheiro, com "Espaço · pular a coluna" ao chegar perto; combate igual (alerta, chão laranja, "ATAQUE!", dica do erro); portal liberado: placa "SANTUÁRIO DE AFRODITE →", dica "O portal leva ao Santuário de Afrodite." e objetivo "Entre no portal: ele leva ao Santuário de Afrodite, onde estão os espelhos que viram aquela noite."; placas do portal fechado: "FECHADO: ACENDA O DISCO" / "FALTA: ACENDER O DISCO" (`encontro.gd`). Chegada ao Santuário: "Afrodite guarda os espelhos que viram aquela noite" (`arena_chefe.gd`).
- **Ordem real:** mover → espelho → pular → combate → saída (o espelho fica a 115 px do início do piso; a coluna precisou ir depois dele, ainda antes do perigo).
- **Testes:** `testes/teste_fase1_fluxo.gd <completo|pular|morte|remap>` (+4 no `rodar_testes.py`): completo = Novo jogo (Fácil) → 6 páginas (voz e tarefa) → objetivo ao entrar → dica de mover some → 3 giros errados e a dica → placa "FALTA: VENCER O ESPINHEIRO" → dica de pular e coluna vencida → Espinheiro vencido no contra-ataque → placa e objetivo da saída → Santuário com a linha dos espelhos; pular = Esc → objetivo essencial no Jardim; morte = "TENTE NOVAMENTE", volta com 3/3 e sem gastar tentativa; remap = interagir em F: objetivo mostra "(F)", F gira e E não. Com `DIF=1` (Médio) o fluxo completo também passa com todas as dicas do Jardim. Fase 1, portal, dificuldade e Bênção: todos passam.
- **Validação:** só automatizada (não havia jogador de primeira viagem disponível nesta sessão). Roteiro para observar um jogador novo: `docs/roteiro_teste_jogador_fase1.md`. Entregas: `Drive/08_validacao/fase1_tutorial/` (`prologo.jpg`, `jardim.jpg`, `zoom.jpg`, `clipe_fase1_prologo_ao_santuario.mp4`).

## Fase 1 — Galeria dos Espelhos, Santuário e retirada do Ponto Seguro (26/11, branch `fase2-narrativa`, criada da `fase1-tutorial`; EM ANDAMENTO, não integrado)
- **Fluxo:** Jardim dos Espelhos (tutorial, 1 espelho) → **Galeria dos Espelhos** (`cenas/areas/sala_espelhos.tscn`, `scripts/sala_espelhos.gd`) → Santuário (`chefe_afrodite.tscn`) → Portões de Ares. O portal do Jardim agora diz "GALERIA DOS ESPELHOS →".
- **Galeria:** janela → espelho 1 (pedestal) → espelho 2 (coluna) → disco sobre a porta. A posição certa de cada espelho é calculada pela geometria (normal na bissetriz); 6 posições de 30°. Tecla de interagir só junto do espelho alcançado, com contorno de luz (no 2º, linha da base da coluna até ele). Luz no 2º = halo discreto + som baixo; disco carrega 0,7 s, acende, a porta abre (cross-fade fechada→aberta) e a placa vira "SANTUÁRIO DE AFRODITE →". Parado 14 s sem resolver (Fácil): uma dica curta por etapa. Estado salvo em `EstadoTeste.sala_espelhos`.
- **Ilusão** (`scripts/ilusao_espelho.gd`, aprovada pelo Pedro): 2,5 s depois de a luz chegar ao 2º espelho, uma ilusão de Afrodite (sprite translúcido) sai do espelho pintado em x 620, vai até o 1º espelho e avisa ~1 s (linha rosa, anel fechando, "!", espelho tremendo, som). Um golpe (camada 4, grupo inimigos) a desfaz e o espelho fica. Se acertar: só o 1º gira uma posição, o 2º mantém o ângulo, o feixe muda na hora, placa "DESALINHADO" e dica. Uma vez por tentativa. Se o enigma for resolvido antes, ela não age e a porta fica aberta. (Proposta inicial previa 2 golpes; ficou 1 golpe = interromper a tempo, como no pedido.)
- **Espelho 3D:** o Pedro aprovou o mesmo modelo 3D nos dois espelhos, renderizado em SubViewport com câmera ortográfica. **Por enquanto os espelhos da Galeria ainda são os sprites 2D do Jardim (provisório)**; o piloto do Tripo foi gerado mas não pôde ser exportado (ver PROMPTS). Registro 3D × sprites (orientação do professor): previsto = espelhos como modelos 3D na cena; cenário, porta, disco, coluna, mapa e efeitos = sprites 2D; personagens = sprites renderizados a partir de modelos 3D (pipeline Tripo → Blender).
- **Ponto Seguro removido:** pedestal, legenda, brilho e gatilho saíram de `teste_afrodite.tscn`/`encontro.gd`. Morrer no Jardim volta à entrada (tentativas livres mantidas). `checkpoint_ativo` só é lido de saves antigos (gravado sempre false); save antigo com checkpoint e sem cena → `cena_atual` = Jardim. `inimigo_derrotado` (Espinheiro) agora é salvo sozinho. Menu: "Continuar"; pausa salva sempre.
- **Santuário (roteiro aprovado):** `scripts/narrativa_afrodite.gd` + `scripts/dialogo.gd` (caixa de falas; Espaço/Enter/ataque/interagir avançam, Esc pula; voz em violeta, sem nome). Cena A só na 1ª vez (`EstadoTeste.conversa_afrodite`, salvo). Contenção: `chefe.vida_minima = 1` (nenhum golpe passa de 1; `piso_atingido` uma vez), `chefe.contido`; três espelhos com o rosto da mãe (recorte de `a1_oficina.jpg`, shader `reflexo_mae.gdshader`) se desfazendo; golpe final só com novo toque da tecla de ataque depois de soltá-la (0,35 s), voz insiste uma vez aos 9 s. Preço: rosácea partida, cacos, música corta, `zumbido_perda`, folha de bronze com o vermelho da mão, falas; Afrodite só se desfaz depois. Painel ganha "Perdeu: o som da risada da sua mãe.". Continuar → mapa (`mapa_rota.png` + `scripts/mapa_rota.gd`) com a legenda pedida e a voz → portal de Ares cai e abre; objetivo "Siga para a fortaleza de Ares…". Portões: "A fortaleza de Ares guarda a estrada para o Olimpo".
- **Testes até agora** (headless, 30 fps): `testes/teste_galeria.gd interromper` (ilusão ~2–2,5 s depois de acertar o 2º; golpe no aviso → 1º espelho 4→4, luz segue no 2º; porta; Santuário; salvo) · `desalinhar` (aviso 1,0 s; 1º 4→5; 2º preservado; feixe sai do 2º na hora; DESALINHADO; corrigido; porta; Santuário) · `antes` (resolve antes: ilusão não aparece; porta abre) · `remap` (F gira, E não). `testes/teste_jardim_retomada.gd morte_menu` (sem pedestal; derrota "volta à entrada"; x 230, vida 3; menu "Continuar" → Jardim na entrada) · `save_antigo` (checkpoint antigo → Jardim pela entrada, espelho resolvido mantido). `testes/verificar_scripts.gd` (todos os scripts/cenas compilam). **Pendentes:** fluxo completo Jardim → Galeria → Santuário → Portões com a narrativa, atualizar `teste_fase1_fluxo`/`teste_fase1`/`teste_bencao` (o golpe final agora exige a contenção), golpe forte e dois acertos quase simultâneos, Esc/ataque na última fala, essência única, sair pelo menu antes do portal.
- Clipe: `Drive/08_validacao/galeria_espelhos/clipe_galeria_ilusao.mp4` (interromper + desalinhar e corrigir). Capturas em `interromper/` e `desalinhar/`.
- **Atualização 26/11 noite (pedido do Pedro, 20:30):**
  - **Espelho 3D integrado à Galeria** (`scripts/espelho_3d.gd`): o MESMO modelo nos dois espelhos, cada um numa SubViewport 512² própria (own_world_3d, fundo transparente, MSAA 4×) com Camera3D ortográfica (tamanho 1,25 m) olhando quase ao longo do pino (+X) com 28° de lado e 30° de cima, luz direcional quente da janela + ambiente rosado; mostrado como Sprite2D (133 px por metro) com o pivô do modelo exatamente na posição do nó. A moldura gira em X; `theta_para(a)` procura (passo 0,5°) o ângulo em que a linha visível da moldura fica perpendicular à normal `a` usada pelo feixe 2D, escolhendo a solução mais próxima da atual. Vidro dos dois lados = reconhecível nas 12 posições (`Drive/08_validacao/galeria_espelhos/folha_m1_giro.jpg`, `folha_m2_giro.jpg`). 1º espelho apoiado no chão (pivô y 487); 2º sobre a coluna de mármore (sprite sem o garfo). Espelhos com z 3 (na frente do herói). Jardim continua com o espelho 2D.
  - **3D × sprite na cena da Galeria:** modelos 3D = os dois espelhos (base fixa + moldura girando). Sprites 2D = fundo, roseiras, coluna, porta, disco, feixe/efeitos (desenho), ilusão e herói (sprites renderizados a partir de modelos 3D do Tripo).
  - **Ilusão:** agora sai do espelho pintado da parede (x 624): o vidro dele acende em rosa e ela cresce de dentro dele até o chão (1,1 s), depois anda até o 1º espelho. A tecla para desfazê-la aparece sobre ela (Fácil). Sabotagem sinalizada na própria peça: espelho pisca vermelho, anel vermelho e "DESALINHADO" ficam nele até a luz voltar ao 2º; interrompida a tempo → anel verde "NO LUGAR". A dica de correção só aparece se o jogador não corrigir em 8 s (Fácil); sem dicas de HUD no aparecimento nem no golpe.
  - **Testes** (`testes/teste_galeria.gd`, headless 30 fps, com o espelho 3D): interromper (1º 4→4, luz segue no 2º, NO LUGAR na peça, porta, Santuário, salvo) · desalinhar (aviso 1,0 s, 1º 4→5, 2º preservado, feixe sai do 2º na hora, DESALINHADO na peça até corrigir, corrigindo rápido a dica não aparece, porta, Santuário) · demorar (dica de correção aos 8,0 s) · antes (sem ilusão, porta) · remap (F gira, E não) · giro (vitrine: 12 giros). Clipes: `clipe_espelho3d_giro.mp4`, `clipe_galeria_ilusao_3d.mp4`.

### Prévia final da Fase 1 (27/11, a partir de `a6ce795`; aguardando aprovação para o `main`)
- **Acabamento do espelho 3D:** a moldura não atravessa mais o garfo em nenhum ângulo (braços esticados e afastados, haste central achatada, pivô mais alto; folga mínima medida 2,4 cm em 72 ângulos). Pivô continua no eixo dos pinos e o feixe continua seguindo a moldura (`theta_para` inalterado; testes da Galeria passam). Laje de mármore removida: o 2º espelho apoia a base de bronze direto no capitel da coluna (pé do modelo medido na tela em (5,5; 86,7) px do pivô → coluna em x+5,5, topo em y do pivô + 87) e ganhou sombra de contato. Câmera 30° de cima. Detalhes em `docs/PROMPTS.md`. Antes/depois: `Drive/08_validacao/galeria_espelhos/clipe_espelho_antes_depois.mp4`, `coluna_antes_depois.jpg`, `Drive/03_cenarios/fase_01_afrodite/v009_espelho_galeria/tripo/giro_antes_depois.jpg`.
- **Santuário — ajustes vistos no clipe:** os três espelhos da contenção agora mostram o rosto da mãe por cima do vidro (antes o vidro da moldura o escondia); o detalhe da folha de bronze usa um recorte centrado na folha (antes mostrava o lampião).
- **Saída do jogo:** `Audio.sair()` (botão Sair e fechar a janela, com `auto_accept_quit = false`) para e solta música/efeitos e só encerra alguns quadros depois. Diagnóstico do aviso: em execução normal com janela, "4 ObjectDB instances were leaked / 2 resources still in use" vinha de um OGG ainda tocando no encerramento (música do menu ou o clique do botão Sair) — **corrigido** (`testes/teste_saida.gd` com janela: sem aviso). Ainda aparece só (a) nos scripts de teste `-s` que encerram com `quit()` direto e (b) com `--quit-after` (atalho do motor que não passa pelo Sair); no Windows com placa de som real não foi possível testar aqui.
- **Testes novos/atualizados** (todos passam; `ferramentas/rodar_testes.py` com filtros galeria, santuário, jardim, fase1, portal, bênção, poderes, ares):
  - `teste_fase1_fluxo.gd ate_ares` — **Novo jogo → prólogo (6 páginas) → Jardim → Galeria (dois espelhos, ilusão desfeita) → Santuário (falas, golpe de 50 deixa Afrodite com 1, contenção, golpe final por toque novo, preço, painel com "Perdeu: o som da risada da sua mãe", mapa) → Portões** com Bênção, essência 1 e "A fortaleza de Ares guarda a estrada para o Olimpo".
  - `teste_santuario_narrativa.gd forte` (golpe de 50 → vida 1, piso 1×, contenção 1×; falas avançadas com a tecla de ataque; a última fala avançada com ataque e a tecla presa 2 s → 0 golpes; solta → 0 golpes; dica "J · golpe final" aparece; novo toque → 1 golpe; morreu 1×; essência 1 e Bênção; golpe depois da morte não faz nada; painel com o custo; objetivo da fortaleza; Portões) · `simultaneos` (vida 2, dois acertos no mesmo quadro + outro logo depois → 1, piso 1×, contenção 1×) · `esc` (todas as falas puladas com Esc; Esc não golpeia: 0 golpes 2 s depois; painel mantém o custo; objetivo da fortaleza) · `menu` (sai pelo menu com o painel aberto, antes do portal → "Continuar" retoma nos Portões com a Bênção e o ensino dela) · `morte` (morrer depois da conversa → "TENTE NOVAMENTE", a conversa não repete) · `clipe` (gravação).
  - Testes antigos que esperavam vitória imediata sobre Afrodite agora passam pela contenção: `teste_fase1.gd vitoria`, `teste_bencao.gd vitoria_afrodite` e `teste_portal.gd` usam `narrativa_afrodite.vencer_para_teste()` (pula as falas e dá o golpe final pelo caminho do jogo); `teste_fase1.gd contato/pulo` pulam a conversa de abertura; `fase1 jardim` e `fase1 fluxo completo` esperam a Galeria depois do Jardim.
- **Clipes:** `Drive/08_validacao/santuario_narrativa/clipe_contencao_ate_portoes.mp4` (35 s), `galeria_espelhos/clipe_espelho_antes_depois.mp4`.
- **Arquivos alterados nesta rodada:** `scripts/{espelho_3d,sala_espelhos,narrativa_afrodite,audio,menu_inicial}.gd`, `assets/modelos/espelho_galeria.glb`, `ferramentas/cenarios/espelho_v009_blender.py`, `ferramentas/rodar_testes.py`, `testes/{teste_fase1,teste_fase1_fluxo,teste_bencao,teste_portal}.gd`, novos `testes/{teste_santuario_narrativa,teste_saida}.gd`, `testes/visuais/{captura_galeria3d,medir_espelho3d}.gd`.
- **Pendências:** o robô `testes/bots/bot_chefe.gd` contra Afrodite agora para na contenção (precisa do toque final; fora do runner); teste com jogador de primeira viagem (roteiro em `docs/roteiro_teste_jogador_fase1.md`); o espelho do Jardim continua 2D; executáveis v11 só depois da integração.

## Ares — Portões, Antecâmara e chegada à arena (27/11, branch `fase3-ares` criada de `fase2-narrativa` em `9dea7d0`; NÃO integrado, aguardando aprovação)
- **Fluxo:** Portões (`area03_ares.tscn`) → **Antecâmara** (`cenas/areas/antecamara_ares.tscn`, `scripts/antecamara_ares.gd`, nova) → Arena de Ares (`chefe_ares.tscn`). `area03_ares.proxima_cena` aponta para a antecâmara.
- **Portões (1º uso da Bênção):** o ensino é pela situação. Objetivo: "O vigia atrás do fogo mantém a barreira. A Bênção de Afrodite atravessa as chamas." O lembrete genérico do poder (`hud.lembrar_poder`) não aparece mais nos Portões; a dica com a tecla configurada ("K · Bênção de Afrodite: lance através do fogo") só vem se o vigia continuar intacto 5 s com o herói junto ao fogo (9 s longe dele), uma vez, só no Fácil. `fogo_barreira.gd` reage quando a magia cruza: chamas clareiam, anel e fresta luminosa na altura da magia, som `raio_dissipar`.
- **Antecâmara (protótipo com assets atuais):** fundo dos Portões escurecido + primeiro plano; grade em x 1100 desenhada em código (barras sobem em 1,3 s), corrente da grade até o **mecanismo** (`scripts/mecanismo_grade.gd`: engrenagem de bronze na seteira em (1018, 479), alvo rosa pulsando, camada 4, aciona uma vez: gira, faíscas, som). **Guarda de elite** em x 860 (`inimigo_ares`, estocada, `escudo_frontal`, `imune`: a guarda não cede nunca, só faíscas; `deixa_passar_magia`: na RECUPERAÇÃO, inclinado, a Bênção passa por cima dele e acerta o mecanismo). Preparação 1,25 s, golpe 0,3 s, recuperação 1,8 s, intervalo 1,1 s; a 1ª estocada atrasa 2 s para dar tempo de observar; volta ao posto entre os ciclos (previsível). Dicas: "Estocada! Saia da faixa." na 1ª preparação, "Guarda aberta!" na recuperação; no Fácil, depois de 2 bloqueios ou 14 s, dica com a tecla da magia. Ao abrir: grade sobe, sons `correntes_irromper` + `portal_abre`, o guarda fica contido, recua pela grade e some; objetivo "A grade subiu. Siga até Ares: o escudo dele bloqueia pela frente como o do guarda." Morte → "TENTE NOVAMENTE" e a própria sala recomeça (gasta 1 tentativa; sem tentativas → volta aos Portões). Retomada pelo menu volta à antecâmara.
- **Arena:** objetivo reprisa a lição ("Como o guarda da antecâmara: o escudo bloqueia pela frente. Saia da faixa da estocada e ataque na recuperação."); o aviso RECUE e a faixa da estocada são os mesmos.
- **Código de apoio:** `chefe.gd` (`imune`, `deixa_passar_magia`), `projetil_magico.gd` (sinais `passou_por`, `bloqueado`), `arena_chefe.gd` (dica do vigia por tempo, sem lembrete na entrada dos Portões).
- **Testes** (todos passam no runner; filtros "portões ares", "percurso ares", "antecâmara", "bênção", "ares ", "portal", "poderes", "até os portões"):
  - `testes/teste_ares_percurso.gd` (novo, medido em segundos; vale a 30 e 60 FPS): `desde_santuario` (Bênção pelo fluxo normal: contenção + golpe final → portal → Portões: nenhuma dica antes de esperar, dica da tecla aos 5,0 s, magia atravessou o fogo 2×, vigia caiu 2,0 s após o 1º tiro → Antecâmara: 1ª tentativa falha (magia bloqueada de frente, 1 de dano na estocada), 2ª do posto abre a grade em 2,8 s com 1 estocada e a magia passando por cima → arena com o objetivo reprisado) · `remap` (magia em L: K não dispara, L abre a grade) · `morte` (TENTE NOVAMENTE, tentativas 3 → 2, recomeça na antecâmara com vida 3 e grade fechada) · `menu` (save em antecamara_ares.tscn, Continuar volta para lá, bênção mantida) · `clipe` (gravação a partir dos Portões).
  - `testes/teste_entrada_ares.gd` passou a contar o tempo (relógio em quadros de 30 FPS) e roda a 60 FPS: partida normal dos Portões com combate real contra o espartano da estocada, 0 de dano, segundo espartano dentro da arena, portal → antecâmara. (A falha "espartano não caiu" vista fora do runner vinha do save do Pedro em outra dificuldade; com o save `ares.json` passa a 30 e 60.)
- **Clipe:** `Drive/08_validacao/ares_antecamara/clipe_portoes_antecamara_arena.mp4` (33 s, 30 FPS): Portões (fogo, dica tardia, 2 Bênçãos, vigia cai) → antecâmara (1ª tentativa falha, 2ª resolve) → arena. Nos Portões os dois espartanos são derrubados pelo roteiro do teste (atalho de gravação); o combate real com eles é coberto por `teste_entrada_ares.gd`. Capturas em `capturas/` e `mosaico.jpg`.
- **Pendências / propostas aguardando o Pedro:** roteiro da absorção do Escudo de Ares e função do Escudo na chegada a Hades (proposta enviada no chat, nada implementado); arte própria da antecâmara (ComfyUI) e mecanismo 3D (Tripo, ~30 créditos por geração) — referências e custo a mostrar antes de gerar. Integração ao `main` só com aprovação; ZIP adiado.

### Reforma visual dos Portões e da antecâmara (27/11 madrugada, `fase3-ares` a partir de `b6d5424`; AGUARDANDO aprovação visual)
- **Portão 3D da saída** (`scripts/portao_ares_3d.gd`, modelo `assets/modelos/portao_ares.glb` gerado por `ferramentas/cenarios/portao_ares_blender.py`, procedural, sem Tripo): peças separadas Estrutura (pilares em fiadas, lintel, arco de aduelas com o emblema de Ares — elmo coríntio e lança — em relevo de bronze, ameias, trilhos de ferro), Grade (barras com pontas, faixas de bronze rebitadas, olhais), Trava_E/D (ferrolhos), Tambor_E/D (guinchos), Interior/Fresta (túnel e luz da sala de trás). Correntes montadas na Godot (elos em MultiMesh ao longo de uma curva: frouxa → esticada; os elos andam quando enrolam). SubViewport com câmera ortográfica 16° à esquerda (vê a lateral dos pilares: encaixe na muralha). `abrir()`: destrava (0,5 s) → corrente estica (0,6 s, elástico) → sobe 2,2 m em 2,3 s (cúbica) com a luz da antecâmara crescendo atrás das barras → passa um pouco, desce e assenta (poeira, tremor, som). Sinal `passagem_livre` só quando a altura visível da grade passa de 122 px (herói ≈ 110 px). A SubViewport só redesenha animando (1×/s parada).
- **Portões (`area03_ares.tscn`, `portao_3d_x = 1150`):** o portal de luz vermelho saiu; vencer abre a grade; a saída (x > 1070) só vale com a passagem livre; o herói entra andando e some na luz (`arena_chefe._entrar_portao`). A grade central do fundo perdeu o destaque (`ferramentas/cenarios/portoes_v010_fundo.py`: vãos com fumaça escura, grade escurecida); correntes e braseiro da direita saíram da camada da frente; as chamas pintadas dos braseiros foram apagadas.
- **Muralha de fogo 3D** (`scripts/muralha_fogo_3d.gd`, `shaders/chama_3d.gdshader`, `brasas_3d.gdshader`, `fumaca_3d.gdshader`): 13 línguas de alturas diferentes ao longo do sulco (que recua para o fundo do pátio), bordas transparentes, fumaça leve e fagulhas. Estados: loop · `furo_em(pos)` (as chamas se abrem em volta do projétil e fecham ~0,4 s depois) · `apagar()` (2,2 s até restarem brasas pulsando + fumaça). `fogo_barreira.gd` mantém colisão e API; halo aditivo de luz nas pedras pulsando (Light2D custava ~600 ms/quadro no renderizador por software dos testes); sem setas/mira permanentes — o guia aparece só com a dica tardia (`mostrar_guia`).
- **Braseiros:** mesma forma e paleta da muralha em `shaders/chama_2d.gdshader` (2D por custo), mais fracos, com halo pulsando.
- **Antecâmara:** fundo próprio (`antecamara_fundo.png`, ComfyUI s29, com a engrenagem pintada coberta) + parede 3D (`antecamara_parede.glb`): seteira com engrenagem de bronze (lança no cubo), polias, trilhos, grade; o alvo rosa fica sobre a engrenagem, atrás do guarda. Acerto: engrenagem gira → corrente estica → grade sobe; a parede de colisão some e o guarda recua só com a passagem livre.
- **Correção encontrada:** `arena_chefe._ambiente()` criava duas vezes os ambientes do Estige, do trono de Hades e dos Portões (blocos duplicados); ficou uma vez só.
- **Testes já rodados (regressão):** portões ares 60/30, percurso ares (santuário, remap), antecâmara (morte, menu), bênção — todos passam. Validação completa (colisão, remap, transição 30/60) depois da aprovação visual.
- **Clipes para aprovação:** `Drive/08_validacao/ares_portao_fogo/clipe_portao.mp4` (25 s) e `clipe_fogo.mp4` (16 s), com capturas por etapa.

### Portões no cenário final s41 (27/11, `fase3-ares` a partir de `62e3e3a`; AGUARDANDO aprovação visual)
- **Cenário:** a pintura `portao_cena_s41` escolhida pelo Pedro (original 1536×864 do ComfyUI → 1280×720, mesmo enquadramento, arco, elmo e luz). `ferramentas/cenarios/portoes_s41_camadas.py` gera: `entrada_s41_fundo.png` (o vão reconstruído com o corredor da edição ComfyUI `ares_v011_s41_limpo_s29`, só dentro do contorno do vão; chamas pintadas dos braseiros escurecidas), `entrada_s41_frente.png` (recorte x 800–1280: arco, batentes e muralha por cima da grade, vão transparente, sem as duas correntes curtas), `entrada_s41_luz.png` (brilho da sala de trás) e `corrente_s41.png` (um período de 37 px da corrente longa pintada). O portão 3D anterior e as camadas antigas (`entrada_ceu/meio/frente`) saíram de `area03_ares.tscn` (ficam no repositório).
- **Grade:** `assets/modelos/grade_s41.glb` (Blender, `portao_ares_blender.py → grade_s41()`): 10 barras redondas com colar e ponta cônica, 3 faixas de bronze nas alturas da pintura com rebites abaulados entre as barras, travessas de cima, ferrolho de bronze a meia altura. `scripts/portao_s41.gd` renderiza a grade de frente numa SubViewport e a projeta no vão por homografia (`shaders/homografia.gdshader`; cantos medidos nas faixas e pontas pintadas: (873,582) (1108,636) (1108,94) (873,162), lado direito 1,29× mais perto). Camadas: fundo limpo → luz → grade → arco (frente) → correntes. `abrir()`: ferrolho entra no batente (0,55 s) → correntes curtas (ColorRect com a textura pintada, `corrente_rolando.gdshader`) saem da folga e esticam (0,6 s) → grade sobe 2,85 m em 2,6 s por trás do arco, elos recolhendo → passa, desce e assenta (poeira, tremor). `passagem_livre` quando a folga visível no lado da entrada (u = 0,12) passa de 122 px (no teste: 2,44 s após abrir, 135 px). A saída (x > 910) só vale com a passagem livre; o herói entra andando e a antecâmara carrega.
- **Arena dos Portões:** `y_chao = 612` (piso da pintura diante do portão), `paredes = (200, 1000)`, `portao_3d_x = 990`, `portao_script = portao_s41.gd`, sem paralaxe nem primeiro plano. `arena_chefe.gd`: `portao_script` exportado; fogo em `y_chao`; parâmetros do sulco por `fogo_elev/z_perto/z_longe/giro/linguas` no vigia.
- **Fogo:** `muralha_fogo_3d.gd` ganhou `elev`, `z_perto`, `z_longe`, `giro`, `n_linguas`. Nos Portões: 15 línguas num sulco diagonal (giro −40°, elevação 24°, z 0,9 → −3,1): do pé do herói até perto do vigia — lê-se como barreira atravessando o pátio. Abertura em volta da Bênção e extinção em brasas mantidas (teste: 2 travessias, apagou).
- **Braseiros/estandartes:** posições e retângulos da pintura s41 em `ambiente_entrada_ares.gd`.
- **Testes:** `teste_entrada_ares.gd` ajustado (espera a grade subir antes de checar a cena); portões ares 30/60, percurso ares (santuário e tecla remapeada), bênção e portal passam. Capturas `testes/visuais/teste_visual_s41.gd`; clipe `teste_visual_ares_clipes.gd -- entrada`.
- **Entregas:** `Drive/08_validacao/ares_portoes_s41/captura_portao_fechado.png`, `captura_portao_aberto.png`, `clipe_grade_entrada.mp4` (9,6 s). Pendente após aprovação: validação completa (colisão, tecla remapeada, 30/60 até a arena) e documentação final; Tripo não usado.

### Validação dos Portões e prévia da vitória de Ares (27/11, `fase3-ares` a partir de `8013fd9`)
- **Aprovado pelo Pedro (02:37):** visual dos Portões no cenário s41, grade 3D do Blender, fogo diagonal.
- **Partida normal (`testes/teste_partida_ares.gd`, novo):** tudo pelas teclas (A/D, J, K ou L), inimigos visíveis, nada de teletransporte ou dano direto. Portões: anda 3 s contra o fogo (x máximo 585, fogo em 640) → 2 Bênçãos atravessam e o vigia cai → os dois espartanos caem pelo ciclo aviso → recuo → abertura (vida 3/3) → anda contra a grade enquanto ela sobe (x máximo 965, parede em 1000) → a passagem libera aos 2,40 s com 125 px de folga (exige 122) e o herói sai logo depois → antecâmara (atrai a estocada, sai da faixa, Bênção na recuperação, engrenagem → grade) → arena de Ares. Modo `remap` (magia em L): K não dispara, L atravessa o fogo. Passa a 30 e 60 FPS nos dois modos (4 entradas novas no `rodar_testes.py`: "partida ares …"). `GRAVAR_DE/GRAVAR_ATE` desliga o desenho fora do trecho (lógica igual) para gravar em pedaços — o renderizador por software da máquina de testes leva ~0,35 s por quadro com o fogo 3D aceso.
- **Clipe:** `Drive/08_validacao/ares_partida_normal/partida_portoes_ate_arena.mp4` (60,6 s, 30 FPS, áudio), 5 trechos da MESMA partida determinística emendados (cortes em 13,2 / 29,3 / 40,2→40,3 / 51,2→51,37 s; dois saltos de 0,1–0,17 s para tirar quadros pretos do reinício do desenho).
- **Roteiro da vitória de Ares → Escudo → fortaleza → Estige (prévia, nada produzido):** doc "Ares — vitória, Escudo e chegada ao Estige" (artifact Docs). Base: `Drive/_doc_base_/Historia_Completa.pdf` (Áreas 03 e 04) + Santuário aprovado. Poder = Escudo atual (0,9 s, recarga 1,6 s); preço = o medo que o fazia recuar (fala "Antes eu recuava." / voz "Antes você tinha medo.", bloco da estátua cai e ele não recua; proposta: o bloqueio deixa de empurrar); consequência = soldados em cinza, estátua racha, estrada elevada desaba, brecha para os arquivos; arquivos = estandarte da folha de bronze, linhagem, cópias na Cidade dos Condenados, mapa do Submundo, a mãe; Estige = corrente do rio em ciclo de 3,5 s (aviso 1,1 s com anel, 3 bloqueios partem a corrente, zona segura atrás da coluna). Storyboard ComfyUI `Drive/03_cenarios/fase_02_ares/v012_storyboard/` (`ferramentas/cenarios/prompts/ares_v012_storyboard.json`, refs `ascensao_sb_arena_ref.png` e `ascensao_sb_estige_ref.png` = cenários com o herói e Ares colados).
- **Pendências:** aprovação do roteiro antes de produzir as cenas; integração ao `main`; ZIP; Tripo não usado.

### Vitória de Ares, Arquivos Militares e primeiro desafio do Estige (27/11, `fase3-ares` a partir de `b71a7f3`; NÃO integrado, aguardando aprovação)
Pedido do Pedro (16:41): Portões validados; implementar o roteiro aprovado (storyboard `Drive/03_cenarios/fase_02_ares/v012_storyboard/`) com `Drive/_doc_base_/Historia_Completa.pdf` como base dos Arquivos.
- **Rendição e golpe final (`scripts/narrativa_ares.gd`, novo; ligado em `arena_chefe.gd` quando `fase_id == "ares"`):** `chefe.vida_minima = 1` → com 1 de vida Ares para (`piso_atingido`), ajoelha, os soldados do fundo congelam, fala "Vá. Não vou te seguir." (novo falante `ares` em `dialogo.gd`). O golpe final só sai com um toque NOVO na tecla de ataque configurada depois de 0,35 s com a tecla solta — vale também se a fala foi avançada ou pulada com a própria tecla de ataque ou com `Esc`; a dica "<tecla> · golpe final" aparece. O pensamento "Só para ele não me seguir" foi retirado.
- **Absorção (`preco()`):** 8 fragmentos de bronze do escudo de Ares voam em curva até o braço do herói (faíscas e som a cada chegada), clarão, fissuras vermelhas crescem no herói; depois o deus se desfaz. Painel: "Novo poder até o fim da próxima fase: Escudo de Ares (K)." + "Perdeu: o medo que o fazia recuar." + "A Bênção de Afrodite se apagou." O poder é concedido uma vez (uma segunda chamada de `_vitoria` não repete painel nem essência — teste `unica`).
- **A fortaleza cede (`fortaleza()`, depois do botão do painel):** tremor, um bloco da estátua cai ~92 px à frente do herói e ele NÃO recua (checado); falas "Antes eu recuava." / voz "— Antes você tinha medo."; poeira cobre a troca para `arena_ruinas.png` (mesma câmera do fundo da arena), dois soldados viram cinza e o terceiro baixa a lança; objetivo: "A fortaleza caiu e a estrada para o Olimpo com ela. Desça pela brecha na muralha, à direita." (brecha brilha em ~(1050, 500); saída em x > 1010). O jogo já salva `cena_atual = sala_arquivos` no momento do preço (retomar pelo menu cai nos Arquivos).
- **Arquivos Militares (`cenas/areas/sala_arquivos.tscn` + `scripts/sala_arquivos.gd`, novos):** sala curta jogável. Estandarte (x 150, quadro com a folha de bronze: "A folha de bronze… o mesmo desenho que ela me pediu para copiar." / "Quem carregava isto?") e registro (x 400: cópias enviadas à Cidade dos Condenados, no reino de Hades; "E ela? Está lá embaixo?" / voz "— Talvez os registros saibam onde procurar. Desça."). O objetivo muda a cada exame mesmo pulando as falas: "Examine o estandarte, à esquerda, e o registro sobre a mesa (E)." → "Falta examinar o …" → "Desça pela escada à direita até as Margens do Estige: o registro da família foi para a Cidade dos Condenados." A parede da escada só sai depois dos dois. `chefe_ares.tscn`: `proxima_cena` = Arquivos (o portal direto para o Estige saiu).
- **Corrente do Estige (`scripts/corrente_estige.gd`, novo; `@export desafio_corrente` em `arena_chefe.gd`, ligado em `area05_hades.tscn`):** ciclo de 3,7 s; anel que fecha na água por 1,1 s antes do golpe; coluna alta à esquerda (x 255) como lugar protegido — o golpe só alcança a faixa x 360–760. Bloqueio com o escudo erguido = `tentar_bloquear(true)`: o herói firma os pés (velocidade zerada, sem empurrão; o recuo nos combates continua igual). Três bloqueios partem a corrente; os acertos não se perdem com erros. Erro: Fácil sem perder vida (só impacto e som), Médio/Difícil −1; empurra de volta para trás da coluna. Depois de 2 erros a dica "<tecla magia> · segure o Escudo quando o anel fechar" aparece em QUALQUER dificuldade (`hud.dica(..., sempre = true)`, parâmetro novo). As almas e a alavanca só entram quando a corrente parte; `EstadoTeste.corrente_estige` é salvo (voltar à área não repete o desafio). Subtítulo de entrada "A escada dos arquivos terminou na água escura".
- **Correção de bug antigo:** `shaders/agua_estige.gdshader` declarava `dentro` duas vezes (erro de compilação no Estige) → a segunda virou `poupado`.
- **Testes novos (registrados no `rodar_testes.py`; 91 entradas, todas PASSAM):**
  - `testes/teste_ares_narrativa.gd` modos `forte` (30 e 60 FPS), `simultaneos`, `esc`, `unica`, `menu`, `clipe`: golpe de 50 e dois acertos no mesmo quadro → Ares fica com 1, rendição 1×; tecla de ataque PRESA 2 s ao avançar a fala não golpeia (0), soltar não golpeia (0), um toque novo golpeia (1); `Esc` pula tudo e só um toque depois golpeia; painel 1× com o custo; essência 2 e poder `ares` mesmo com a vitória chamada de novo; dano depois da morte ignorado; bloco cai e o herói não recua; objetivos claros na fortaleza e nos Arquivos (também pulando falas); menu → Continuar volta nos Arquivos; chegada ao Estige com a corrente.
  - `testes/teste_corrente_estige.gd` (normal/remap × dificuldade 0/1/2 × 30/60 FPS, mais `salvo`): roteiro bloqueio · erro · erro · bloqueio no ÚLTIMO instante (escudo sobe 1 quadro antes do golpe e fica erguido até esgotar) → corrente parte com acertos=3 erros=2; Δx=0 nos bloqueios, ~−200 nos erros; vida 3→3 no Fácil, 3→1 no Médio/Difícil; dica com K (ou L remapeado) depois do 2º erro; com remap K não ergue o escudo; Escudo pronto em todos os avisos (inclusive o seguinte ao bloqueio no último instante: 0,9 s + 1,6 s de recarga < 2,6 s até o próximo aviso); inimigos 0 → 3 só depois; salvo → sem corrente.
  - Ajustados à parada com 1 de vida: `teste_ares_vitoria.gd`, `teste_poderes.gd vitoria_ares`, `teste_desintegrar.gd` (este também espera a conversa de abertura de Afrodite — falhava desde o Santuário). `testes/saves/hades.json` ganhou `corrente_estige: true` (os testes do Estige posteriores começam depois do desafio). `rodar_testes.py` ganhou `--de/--ate` para rodar em lotes.
- **Clipe:** `Drive/08_validacao/ares_vitoria_estige/ares_rendicao_ate_corrente.mp4` (77,5 s, 30 FPS, áudio): da rendição (5,9 s de jogo) até 3 s depois da corrente partir, com 1 tentativa que falha no Estige. 3 trechos da mesma partida (`GRAVAR_DE/GRAVAR_ATE` no teste) emendados em 30 e 55 s (diferença média nas emendas < 1 nível de cinza). Capturas em `.../capturas/`.
- **Arte (ComfyUI, fila local, 0 créditos; Tripo não usado):** v013 — ruínas (descartadas: feitas sobre a referência antiga da arena e não batiam com o fundo), bloco s29, Arquivos s23, estandarte s11, registro s13, coluna (descartada: toco baixo demais para abrigo). v014 — ruínas s19 sobre a composição real L1+L2 da arena; coluna alta s17. Brutos em `Drive/03_cenarios/fase_02_ares/v013_vitoria_arquivos_estige/brutos/`.
- **Pendências:** aprovação do Pedro; integração ao `main`; ZIP. Observação: a estátua nas ruínas fica mais iluminada que a da arena (a troca acontece sob a poeira).

### Da quebra da corrente até a chegada ao trono de Hades (27/11 noite, `fase3-ares` a partir de `e17fe11`; NÃO integrado, aguardando aprovação)
Pedido do Pedro (19:24): aprovou rendição, absorção, Arquivos e o desafio inicial do Estige; esta rodada vai da corrente partida até a chegada ao trono (a vitória sobre Hades fica para uma rodada própria).
- **Acabamento da transição:**
  - Estátua com a mesma luz na arena e nas ruínas: a arena escurece a estátua com a máscara `atenuar` (Rect2(730, 90, 250, 360)) dentro do nó dos fundos; as ruínas entravam por cima dela. Agora `narrativa_ares.gd` põe as ruínas dentro de `arena._cen`, logo abaixo da máscara. Média RGB da região da estátua: antes 66/45/39, depois 65/46/40.
  - Poste de amarração de pedra no cais (`corrente_estige.gd → _poste`): sapata, fuste afunilado, topo chanfrado, cinta e argola de ferro onde a corrente prende, umidade no pé e sombra de contato. Depois que a corrente parte, o poste fica com três elos pendurados — e continua lá ao retomar (o nó da corrente é criado já `quebrada`, sem parede nem ciclo, junto com a coluna).
  - O aviso do golpe (anel, faixa, chicote) não mudou. O contador "INIMIGOS" fica vazio durante a corrente e só aparece quando a 1ª alma surge.
- **Almas que põem o Escudo em prática (`arena_chefe.gd`, `@export almas_em_etapas`, ligado em `area05_hades.tscn`):**
  - A 1ª alma surge sozinha da névoa no meio do cais (x 700), com aviso mais longo (1,15 s), abertura larga (1,7 s) e 2,2 s antes do primeiro aviso. Objetivo: "Quando ela erguer a corrente, segure K para bloquear com o Escudo ou recue para fora do alcance; ataque quando ela baixar a guarda." Na primeira abertura aparece "Guarda aberta: contra-ataque agora!" em qualquer dificuldade.
  - As outras duas só entram depois que a 1ª cai, uma de cada vez (1,4 s e mais 2,6 s), pela direita. Com `_vez_do_comum` do chefe, nunca há dois avisos ao mesmo tempo (medido: 0 em todas as partidas de teste).
  - Recuo e recarga do Escudo nos combates seguem iguais (bloqueio normal empurra ~35 px; recarga de 1,6 s depois de soltar). Só a corrente do rio usa o bloqueio firme.
- **Caminho até Hades (`rota_lateral.gd`):**
  - A alavanca só destrava quando as almas desta área caíram (`arena.almas_vencidas()`); antes ela aparecia "livre" enquanto as almas ainda não tinham surgido.
  - Quando a última alma cai, a alavanca reage: feixe de luz subindo, anel que se abre, som, faíscas. A luz corre pela água até onde as ruínas dormem e as pontas delas espiam acima da água, mostrando o que a alavanca vai erguer. Objetivo: "A alavanca acendeu. Puxe-a (E): as ruínas que espiam da água vão subir até a porta do templo."
  - Plataformas apoiadas: as ruínas que saem da água ganham reflexo espelhado da base, linha d'água clara rente à pedra e ondas finas no lugar do disco claro que parecia um prato flutuando; o toco na calçada mantém a poeira.
  - Luz forte só no próximo ponto de passagem, em todas as dificuldades: alavanca → toco → coluna → coluna → pórtico, e a porta do templo acende de vez quando é o próximo passo (`proximo()`, `alcancou[]`).
- **Chegada ao trono (`scripts/chegada_hades.gd`, novo):**
  - A rota grava `entrada_pendente = "trono"`. No trono, o subtítulo é "A porta do templo levou ao salão onde a Cidade dos Condenados presta contas".
  - Hades fica parado durante a conversa. Ao pé do trono, à direita, há um atril de pedra com os registros amarrados e a folha de bronze no selo, que acende.
  - Falas (novo falante `hades` em `dialogo.gd`): "Os registros da minha família foram mandados para a Cidade dos Condenados." / "E a cidade responde a este trono." / Hades: "Responde. O que ela guarda não se entrega a quem chega carregando essências roubadas." / voz: "— A folha dela está ali, aos pés dele. Ele não vai devolver."
  - Objetivo: "Os registros da família estão com Hades, ao pé do trono. Ele marca uma faixa do chão e golpeia com atraso: saia da faixa e avance na abertura." `Esc` pula a conversa e o objetivo aparece igual. Nessa entrada a dica do Escudo não cobre a conversa.
- **Testes:**
  - Novo `testes/teste_estige_trono.gd`, só por teclas, com 8 entradas no `rodar_testes.py` ("estige→trono …"):
    - `completo` a 30 e 60 FPS: 3 bloqueios partem a corrente; 1ª alma vencida com bloqueio + contra-ataque na abertura; as outras uma de cada vez; alavanca, rota, trono.
    - `retomada` a 60 FPS (corrente já partida no save).
    - `esquiva`: a 1ª alma é vencida recuando do aviso, sem escudo.
    - `remap` a 30 e 60 FPS: magia em L, interagir em F; K e E não fazem nada.
    - `morte`: no Médio, com 1 de vida, a alma acerta; "TENTE NOVAMENTE" → a área volta sem o desafio, com a corrente salva como partida.
    - `menu`: depois da corrente partir, sair pelo menu e "Continuar" → Estige sem o desafio.
    - `clipe`: para gravar.
    - Checado em todos os modos: contador vazio antes das almas; com a 1ª alma viva, no máximo 1 alma em cena; 0 avisos sobrepostos; recarga depois do bloqueio; contra-ataque na abertura; a alavanca reage e as ruínas espiam antes de puxar; sequência de pontos de passagem [0, 1, 2, 3]; trono com subtítulo, Hades parado na conversa, 4 falas e o objetivo dos registros.
  - Ajustados à entrada em etapas: `teste_corrente_estige.gd` (espera a 1ª alma; o modo `salvo` checa poste e coluna sem desafio) e `teste_estige.gd` (as almas caem quando surgem; a alavanca só é puxada liberada).
  - Bateria completa: 99 entradas, todas passam.
- **Clipe:** `Drive/08_validacao/estige_ate_trono/estige_corrente_ate_trono.mp4` (62 s, 30 FPS, áudio): da corrente partindo até a conversa no trono, com bloqueio e contra-ataque na 1ª alma. 2 trechos da mesma partida (`GRAVAR_DE/GRAVAR_ATE` no teste) emendados em 34 s (diferença média 0,6 nível de cinza). Capturas em `.../capturas/`.
- **Arte:** nada novo do ComfyUI nem do Tripo nesta rodada (0 créditos). Poste, atril e luzes são desenhados em código.
- **Pendências:** aprovação do Pedro; integração ao `main`; ZIP; vitória sobre Hades (próxima rodada).

### Hades — luta (28/11, `fase3-ares` a partir de `6efa619`; desfecho aguardando aprovação do roteiro)
Pedido do Pedro (15:23): luta e vitória de Hades, revelação dos registros e chegada às Ruínas Alagadas. Proposta do desfecho (para aprovação antes de implementar): doc "Hades — vitória, registros e Ruínas Alagadas" (https://claude.ai/artifact/61FLrXrGVdnfFHJTMgvWbN).
- **Dois avisos que não se confundem (`chefe.gd`, estilo "hades"):**
  - **Correntes (de longe):** faixa verde no chão, como antes, mais o anel do Estige fechando no chão sobre ela.
  - **Machado (de perto):** azul-frio (`COR_MACHADO`), na altura do tronco e sem marca no chão (`_aviso_machado`). Um arco tracejado mostra o alcance e acende de trás para a frente, a lâmina erguida brilha e um traço marca o fim do alcance. O som novo `machado_erguer.ogg` é uma nota grave subindo com raspado de lâmina (numpy + ffmpeg, semente 20261128).
  - O golpe do machado também ficou azul.
  - **Bug corrigido:** olhando para a esquerda, o arco do golpe passava por baixo do corpo; agora passa por cima.
- **Dicas no Fácil (uma vez cada):** "Correntes no chão: saia da faixa verde quando o anel fechar — ou erga o Escudo (K)." e "Machado erguido: recue do arco azul — ou erga o Escudo (K)." (tecla configurada).
- **Teste novo `testes/teste_hades_luta.gd`** (4 entradas "hades luta …" no `rodar_testes.py`), só por teclas:
  - `escudo`: nunca sai do lugar; ergue o Escudo no fim de cada aviso e contra-ataca na abertura.
  - `esquiva`: nunca usa o Escudo; sai da faixa e recua do arco.
  - Os dois vencem com 0 golpes sofridos, a 30 e 60 FPS, no Fácil e no Difícil (21,8–47,3 s). As correntes vêm em média a 390–580 px de Hades e o machado a 88–110 px.

### Hades — rendição, registros, preço e primeiro uso do Passo (28/11, `fase3-ares` a partir de `b6d2e8c`; NÃO integrado, aguardando aprovação)
Pedido do Pedro (15:58): aprovou a luta; implementar o desfecho com as 5 decisões do doc "Hades — vitória, registros e Ruínas Alagadas" (https://claude.ai/artifact/61FLrXrGVdnfFHJTMgvWbN). Base: `Historia_Completa.pdf`, Áreas 05–07.
- **1 · Rendição e golpe final (`scripts/narrativa_hades.gd`, novo; criado em `arena_chefe.gd` quando `fase_id == "hades"` na arena do chefe):**
  - `vida_minima = 1`. Com 1 de vida, Hades para, sai do caminho até x 770 e fica atravessável (`collision_layer = 0`).
  - Fala (novo falante `hades` em `dialogo.gd`): "Os registros são autênticos. Leia o que veio buscar."
  - O jogador caminha até o atril (x 1040, agora dentro da arena; antes ficava em 1118, fora do alcance) e examina com a tecla de interagir configurada. Aparece um aviso com a tecla sobre o atril, que fica com a luz forte.
  - Atacar antes do exame não faz nada. Depois do exame, o golpe final exige um toque novo na tecla de ataque, com a mesma regra de Ares (0,35 s com a tecla solta para armar); isso vale mesmo com a tecla presa ou com as falas puladas.
- **2 · Registros (três quadros em tela cheia, um toque cada):**
  - Os quadros: (1) a folha de bronze em close, com sombra, borda escura, face polida, reflexo e nervuras; (2) o registro da Cidade dos Condenados, com "Nome:", "Linhagem: da folha de bronze", "Chegada: antes da interrupção do rio" e "Destino: TRAVESSIA CONCLUÍDA" em vermelho; (3) os cinco selos em volta da prisão: Afrodite e Ares riscados, Hades piscando, **Poseidon em destaque** e a rota tracejada animada do trono até as **Ruínas Alagadas**.
  - O nome da mãe aparece como assinatura manuscrita ilegível, porque nem o jogo nem a História dão um nome a ela. A fala do herói diz "O nome dela.".
  - `Esc` não pula os quadros: passa um por vez, e as falas seguintes são puladas.
  - O objetivo das Ruínas aparece assim que o exame termina, mesmo pulando tudo: "Os selos mostram o caminho: sob o trono, a rota desce até as Ruínas Alagadas, onde Poseidon guarda a última passagem ao Olimpo. Termine com Hades."
  - Falas depois do exame: herói "O nome dela. Chegada… travessia concluída. Nem as últimas palavras." / voz "— Quem decidiu a morte dela ainda está no Olimpo." / Hades "Matar os guardiões não a devolve. Abre as portas para quem não tem destino." / herói "Não devolve. Mas cobra."
- **3 · Preço (`preco()`):**
  - Fios frios saem de Hades e entram pelas mãos. Marcas frias verde-água sobem pelos dois braços, com brilho e ramos, e ficam mais fracas depois.
  - O herói leva o punho ao peito e aperta o pingente por ~1,2 s: o bronze aquece entre os dedos e o corpo se contrai.
  - Hades se desfaz em seguida. Painel: "Novo poder até o fim da próxima fase: Passo das Sombras (K)." · "Perdeu: o calor das próprias mãos." · "O Escudo de Ares se apagou."
  - O poder é concedido uma vez (teste `unica`). `cena_atual` passa a ser a área 07, então retomar pelo menu leva às Ruínas com o Passo.
  - Saiu o `portal_destino = "poseidon"` de `chefe_hades.tscn`: a saída agora é pela passagem atrás do trono.
- **4 · Consequência no salão (`salao()`, depois do botão do painel):**
  - Os quatro braseiros apagam em sequência, da borda para o trono (`ambiente_trono_hades.gd → apagar(i)`): a chama em shader some, a luz dela vai junto e uma sombra cobre a chama que está pintada no fundo, com fumaça fria e uma brasa.
  - As almas vêm pelo chão dos dois lados, sobem pelo pé do trono e somem atrás dele. A passagem abre uma fresta de luz fria e recebe a luz forte. Objetivo: "Os braseiros se apagaram e as almas seguem pela passagem atrás do trono. Siga-as: o caminho desce até as Ruínas Alagadas."
  - Chegar a x 640 escurece a tela e leva às Ruínas com o subtítulo "O caminho sob o trono terminou na costa alagada".
  - **Bug corrigido:** a criação da chegada ao trono tinha quebrado a cadeia `if/elif` das entradas, e a praia mostrava dois subtítulos sobrepostos.
- **5 · Primeiro uso do Passo (`scripts/onda_praia.gd`, novo; `@export desafio_onda` em `arena_chefe.gd`, ligado em `area07_poseidon.tscn`; `EstadoTeste.onda_praia` salvo):**
  - **Passagem:** entre dois blocos de pedra na praia, x 560–860 (300 px).
  - **Ciclo de 3,2 s:**
    - aviso de 1,0 s: a água recua para o mar, deixa a areia molhada e a crista curva cresce atrás do bloco da direita;
    - quebra de 0,5 s: a crista varre a passagem da direita para a esquerda;
    - água alta: a passagem fica cheia e não deixa entrar.
  - **Ser pego:** quem a crista cruza fora da névoa volta para trás do bloco (x ~400). Sem dano no Fácil, −1 de vida no Médio e no Difícil.
  - **Por que exige o Passo:** partindo parado, o herói anda ~230 px no aviso; andando + Passo (180 px) passa com folga. A duração (0,2 s) e a recarga (1,4 s) do Passo não mudaram. Atrás do bloco da esquerda dá para assistir a uma onda inteira.
  - **Ajuda:** depois de 2 erros aparece "<tecla magia> · vire névoa quando a crista quebrar", em qualquer dificuldade. O contador de inimigos fica vazio até a travessia, quando os afogados se erguem e o objetivo da praia começa. A rodada termina aqui.
  - **Bug corrigido:** ao juntar os dois desafios numa mesma condição, a praia também criava a corrente do Estige, com a parede dela em x 766.
- **Luta:** os testes de luta (`teste_hades_luta.gd`) agora contam como vitória o momento em que Hades se rende com 1 de vida. Os dois robôs continuam com 0 golpes sofridos.
- **Testes novos (registrados no `rodar_testes.py`; 117 entradas, todas PASSAM):**
  - `testes/teste_hades_narrativa.gd`, 9 entradas "hades desfecho …", passando por todos os modos abaixo:
    - `forte` a 30 e 60 FPS;
    - `simultaneos`;
    - `esc`: golpe só depois de um toque novo; o objetivo aparece;
    - `presa`: tecla de ataque presa da rendição até depois de armar = 0 golpes, soltar = 0, toque novo = 1;
    - `remap`: interagir em F; E perto do atril não examina; o objetivo mostra F;
    - `antes`: ataque perto de Hades antes do exame = 0 golpes;
    - `unica`: essência continua 3;
    - `menu`: "Continuar" vai às Ruínas com o Passo e a onda ativa;
    - `clipe`.
    - Checado: os 3 quadros vistos, painel 1×, essência 3 e poder `hades`, dano depois ignorado, 4 braseiros apagados, almas na passagem, subtítulo da costa e onda ativa ao chegar.
  - `testes/teste_onda_praia.gd`, 5 entradas "onda praia …": tecla padrão e remapeada (magia em L, e K não vira névoa), a 30 e 60 FPS, no Fácil, Médio e Difícil, mais o modo já atravessado.
    - Roteiro: duas tentativas falham (empurrão para trás do bloco; dano conforme a dificuldade); a dica com a tecla configurada só aparece depois do 2º erro; a 3ª atravessa em névoa.
    - Checado: Passo 0,2/1,4 s, pronto em todos os avisos, inimigos 0 → 3 depois, travessia salva.
  - `teste_hades_vitoria.gd` foi refeito para o novo fluxo (atalho pelos métodos, saída pela passagem).
- **Clipe:** `Drive/08_validacao/hades_ate_ruinas/hades_rendicao_ate_passo.mp4` (63 s, 30 FPS, áudio). Vai da rendição até a primeira travessia com o Passo: fala, atril, três quadros, falas, golpe final, marcas e pingente, painel, braseiros e almas, a costa, uma tentativa que falha na onda e a travessia. São 3 trechos da mesma partida emendados em 24 e 46 s (diferença média 0,2 nível de cinza). Capturas em `.../capturas/`.
- **Arte:** tudo desenhado em código (atril, quadros, marcas, almas, onda, blocos). 0 créditos; Tripo não usado. O Tripo CLI foi instalado e depois removido a pedido do Pedro (o saldo da API é separado do Studio).
- **Pendências:** aprovação; integração ao `main`; ZIP.


## Poseidon v017 — Ruínas Alagadas até o Abismo de Atlântida (28/11, branch `fase3-ares`, sobre `b86c38f`)
- **Registro de Hades:** a mãe continua sem nome. No close do registro, o rabisco do campo "Nome" virou tinta gasta: manchas desbotadas e traços partidos, com a linha do formulário inteira (`_tinta_gasta` em `narrativa_hades.gd`). A fala "É o registro dela. A folha de bronze…" usa a folha de bronze como pista.
- **Afogados ensinam o Passo** (`arena_chefe.gd`, `area07` com `almas_em_etapas = true`):
  - O 1º afogado surge sozinho em x 620, 1,2 s depois da onda, com espaço dos dois lados. Objetivo: recuar para fora do alcance ou atravessá-lo com o Passo e contra-atacar pelas costas.
  - Na praia, o próximo só se ergue quando o anterior cai, em lados alternados (1040 / 300 / 1000), e por isso nunca há dois avisos ao mesmo tempo. Faíscas azuis.
  - Alcance real do golpe do afogado: ~265 px do centro (zona 20 + 220 + meia largura do herói). O robô recua para alcance + 120.
- **Travessia** (`travessia.gd`, `onda.gd`), com as plataformas, o altar e os pontos de espera existentes:
  - Durante o anúncio, a água acumula numa cúpula sobre a concha do altar e transborda pelos lados.
  - A crista branca tem a mesma altura do hitbox; a faixa clara no chão tem exatamente a largura atingida (altura 52, hitbox 46).
  - Atrás da onda fica um rastro de espuma que baixa em 1,4 s.
  - "ou <tecla> · Passo" aparece ao lado de PULE! só quando o Passo cabe na geometria: pronto, virado para a direita, pouso dentro da plataforma longa, ou seja, x < ~710; depois disso o pouso seria no altar. A dica do anúncio cita o Passo quando o poder atual é o de Hades.
  - A onda continua 2D, desenhada em código; não houve protótipo 3D.
- **Testes:**
  - Novo `testes/teste_ruinas_travessia.gd`, com 7 entradas "ruínas …":
    - normal 30/60;
    - Passo na onda 30/60;
    - remap L;
    - recuar do aviso;
    - queda.
  - Checado:
    - 1 afogado vivo com o 1º;
    - 0 avisos juntos;
    - 1º atravessado com o Passo e golpe pelas costas;
    - 0 golpes sofridos;
    - portal;
    - 1 falha (empurrão) e depois sucesso na Travessia;
    - Passo oferecido;
    - tentativas 3→3;
    - chegada com "ABISMO DE ATLÂNTIDA".
  - Ajustados:
    - `teste_onda_praia.gd`: espera 2,4 s; inimigos 0 → 1, e 1 em cena quando já atravessada;
    - `teste_poseidon_fluxo.gd`: derruba cada afogado assim que surge, até o portal abrir.
  - Regressão completa: **124 entradas, todas PASSAM**, em lotes de 10 a 14.
- **Arte 3D:** 11 peças com vistas limpas no ComfyUI (v017, ver PROMPTS.md). A proposta do Tripo aguarda aprovação: nenhum crédito gasto, saldo 2 275 na conta pedro.luccas (Browser 1).
- **Pendências:**
  - aprovar a lista do Tripo;
  - gerar e comparar antes/depois na câmera do jogo;
  - clipe final do 1º afogado até a arena;
  - aprovação; `main`; ZIP.

- **Tripo v017 (28/11):** 9 peças geradas, 270 créditos (detalhes em PROMPTS.md).
  - Provisórias, só com `TRIPO_V017=1` (`scripts/tripo_provisorio.gd`):
    - travessia: plataformas curtas, laje da longa sobre a base pintada, altar e portal de Atlântida atrás do redemoinho;
    - praia: blocos da onda com a espiral, casco, destroços, coluna em pé e coluna caída, fora da passagem da onda e do portal.
  - Sem a variável, o jogo fica idêntico.
  - Capturas: `testes/captura_tripo_v017.gd`, `testes/captura_tripo_praia_v017.gd`.
  - Aguarda aprovação para virar arte final.

- **Integração das peças 3D aprovadas (28/11, a partir de `5d5e9e4`):**
  - **Aprovadas por Pedro:** altar, plataformas curtas, portal de Atlântida, blocos da praia, coluna em pé, coluna caída, casco e destroços com ânforas.
  - **Plataforma longa:** continua pintada. A laje do Tripo (GLB e render com tom) está guardada em `Drive/03_cenarios/fase_04_poseidon/tripo_v017/reservado/` para outro uso.
  - O Afogado e a onda 2D não mudaram. A reserva de créditos não foi usada.
  - **Arte definitiva, sem variável de ambiente:**
    - As 8 PNGs estão em `Projeto/assets/cenario/poseidon/modelos3d/`, importadas pela Godot (`.png.import`, CompressedTexture2D sem perda, como as outras artes) e carregadas com `load`/`preload` por `scripts/modelos_poseidon.gd`.
    - Usos: travessia (altar, plataformas curtas, portal), `onda_praia.gd` (blocos), `arena_chefe._pecas_praia` (casco, destroços, colunas).
    - O protótipo com `.gdignore` e `Image.load_from_file` (`tripo_provisorio.gd` e a pasta `tripo_v017/`) saiu do projeto e foi para `Drive/.../tripo_v017/provisorio_jogo/`.
  - **Topo das plataformas curtas:** clareado em 22% (+10), da borda de trás até a quina frontal, com 5 px de transição. A quina continua na linha 43,3 do PNG, a 4 px da colisão; o alinhamento não mudou.
  - **Exportação local:**
    - Comando: `--export-pack "Linux"` (filtro `testes/*` excluído).
    - O `.pck` contém as 8 `modelos3d/*.png` (`.import` + `.ctex`) e `modelos_poseidon.gdc`.
    - Rodando o pacote com `--main-pack` fora da pasta do projeto (`ferramentas/verifica_pck_poseidon.gd`):
      - as 8 texturas carregam nos tamanhos certos;
      - a travessia monta 3 plataformas 3D, o portal e o altar;
      - a praia monta casco, destroços e as duas colunas, com a onda.
  - **Clipe final:** `Drive/08_validacao/poseidon_v017_tripo/praia_ate_arena_poseidon.mp4` (60,7 s, 30 FPS, áudio).
    - Parte do save real tirado logo após Hades (`testes/dados/save_pos_hades.json`: essência 3, onda da praia pendente, cena área 07), pelo menu → Continuar.
    - Sequência:
      1. Na chegada à praia, o ícone do Passo das Sombras já está no HUD (0,1 s depois de chegar).
      2. A onda da praia é atravessada com o Passo.
      3. Na luta, o 1º afogado é atravessado em névoa e golpeado pelas costas; os outros vêm um de cada vez.
      4. O portal abre.
      5. Na Travessia, a onda empurra o herói (falha), ele se recupera e atravessa.
      6. Mergulho pelo portal de Atlântida e título "ABISMO DE ATLÂNTIDA".
    - Gravado em 2 trechos da mesma partida (determinística), emendados em 30,9 s com filtro concat. Na emenda, quadros consecutivos diferem 0,5–0,8 nível de cinza, como no resto do clipe.
  - **Testes:** novo modo `final` em `teste_ruinas_travessia.gd`, entrada "ruínas final: save após Hades → arena". Checa save, HUD com `hades` visível, onda com 0 erros, 0 golpes, falha na Travessia, tentativas 3→3 e título.
  - **Rodados de novo, todos PASSAM:**
    - praia: onda praia ×5, ruínas ×8;
    - Travessia: travessia ×6;
    - Poseidon: fluxo, ciclo, vitória, desintegração;
    - Hades: vitória e desfecho pelo menu.
  - **Pendências:** aprovação; `main`; ZIP.


## Reforma visual — Abismo de Atlântida como cena de referência (29/11, branch `reforma-visual-atlantida` a partir de `b0c0bc6`)

### Referências (ComfyUI, sem créditos)
- Base: capturas atuais da arena (`_revisao/reforma/antes/`, `teste_poseidon_ciclo.gd`) e a folha de evolução do protagonista (7 estágios). Estágio 0 = forma mortal; estágio 3 = forma de Hades, usada ao chegar a Atlântida.
- Saída: `Drive/01_referencias/reforma_v001/`.
  - Direção de Atlântida: mesma arquitetura e enquadramento, borda do piso mais legível.
  - Herói mortal e de Hades de frente (A-pose, sem arma).
  - Espadas mortal e de Hades.
  - Ombreira-caveira e braçadeira de Hades, separadas.
  - Poseidon (sem tridente) e tridente separado.
  - Respiradouro de água e pilar de Atlântida.
  - Mockups e comparação.
- Mockup na câmera real (`ferramentas/cenarios/mockup_reforma_v001.py`):
  - captura do jogo a 1280×720 com HUD, crista e aviso, sem os sprites (`OCULTAR_PERSONAGENS=1` em `teste_poseidon_reacoes.gd`, posições num JSON);
  - as referências recortadas e coladas na escala real (herói 150 px, Poseidon 228 px), com sombra de contato e luz da cena.
- Os mockups pintados direto pelo ComfyUI (`mockup_jogo_s7/s29`) saíram com outro Poseidon e fora de escala: não servem de referência.

### Ataques do Abismo (protótipo, em código)
- **Onda:**
  - Na preparação, faixas de espuma correm pelo piso até o ponto do impacto: o tridente puxa a água.
  - A crista continua com a altura da área de dano (`onda.gd`).
  - Atrás dela fica um rastro de espuma que baixa em 1,4 s (`espuma_rastro.gd`, `rastro_espuma` só no estilo Poseidon).
- **Estocada do tridente:**
  - Aviso próprio (`_aviso_tridente`): faixa = área de dano, tridente-fantasma com as três pontas no fim do alcance, linha do fim e "RECUE ou PASSO" (só "RECUE" sem o poder de Hades).
  - `alcance_corpo` caiu de 190 para 165: a área termina em 185 px, onde ficam as pontas do tridente na pose da estocada (`PONTAS_ESTOCADA`).
- **Integração:** novo uniform `luz_ambiente` no `essencia.gdshader`. A arena tem `luz_personagens` (azul da cúpula, 0,55) e `realce_chefe`. O HUD já recua durante os ataques, e o objetivo completo fica na pausa; o texto do objetivo agora cita o pulo, o recuo e o Passo.
- **Testes:** novo `testes/teste_poseidon_reacoes.gd`, só com teclas, forma de Hades. Quatro entradas "abismo reações", todas PASSAM:
  - `pulo` (pula a onda, recua da estocada) a 30 e 60 FPS;
  - `passo` (atravessa os dois em névoa) a 30 e 60 FPS;
  - checa 0 golpes sofridos e a área terminando nas pontas (185 = 185 px).
  - Poseidon fluxo, ciclo, vitória e desintegração continuam passando.

### O que é 3D e o que é sprite (hoje)
- **Sprites renderizados de modelos 3D** (Tripo → rig Mixamo → Blender → `ferramentas/sprites`):
  - protagonista e espada (`protagonista.glb`, ações idle/walk/run/jump/chop/hit/defeat);
  - Poseidon e tridente (`poseidon.glb`, poses próprias em `poses_poseidon.py`);
  - afogados;
  - as 8 peças das Ruínas e da Travessia (`assets/cenario/poseidon/modelos3d/`).
- **Modelos 3D dentro da Godot:** nenhum no Abismo. O portão de Ares e os braseiros usam 3D em outras fases.
- Pendente: aprovação do lote do Tripo (nenhum crédito gasto nesta rodada).

- **Lote 1 do Tripo (29/11):** ombreira, braçadeira, espada de Hades e tridente; 120 créditos (PROMPTS.md).
  - **Prévia:** só com `REFORMA_V001=1`.
    - `visual_personagem.gd` troca o herói com poder de Hades para `protagonista_hades`.
    - `chefe.gd` troca Poseidon para `poseidon_reforma`.
    - `REFORMA_BRILHO` reduz o brilho da essência para checar a silhueta.
    - Sem a variável, o jogo não muda.
  - **Lado das peças:** o sprite é espelhado quando o herói vira.
    - Opção A, ombro esquerdo como na referência: a peça fica do lado longe da câmera e some quando ele olha à direita.
    - Opção B, usada na prévia: as peças ficam do lado da câmera e aparecem nos dois sentidos, mas trocam de ombro anatômico ao virar.
    - As duas orientações estão em `orientacoes_ombreira.jpg`.
  - **Tridente:** a mão fecha no cabo em todos os quadros da preparação da onda, do impacto e da estocada (`empunhadura_tridente.jpg`).
    - Ponta na estocada: 420 px no quadro de 448, 1 px além do tridente anterior.
    - A área de dano continua terminando nas pontas (185 = 185 px), conferido no jogo com o modelo novo.
  - **Testes:** "abismo reações" ×4 passam também com `REFORMA_V001=1`. Poseidon fluxo, ciclo, vitória e desintegração continuam passando.
  - **Entrega:** `Drive/08_validacao/reforma_v001/`.
    - `antes_depois_heroi(_2x).jpg`: antes, depois, depois com brilho a 30% e a forma mortal, andando e atacando para os dois lados e pulando.
    - `abismo_reforma_previa.mp4` (35 s): forma mortal e forma de Hades em movimento; luta com onda pulada, estocada evitada recuando e contra-ataque; onda e estocada atravessadas com o Passo e contra-ataque.
  - **O que é 3D e o que é sprite:** continua tudo como sprite renderizado de modelo 3D (herói, espada, ombreira, braçadeira, Poseidon, tridente). Nenhum modelo 3D roda dentro da Godot no Abismo.

- **Forma de Hades definitiva (29/11, aprovada: orientação B, ombreira +30%, braçadeira, espada serrilhada):**
  - `visual_personagem.gd` usa `protagonista_hades` sempre que o poder atual é o de Hades (essência 3, fase de Poseidon: Ruínas, Travessia e Abismo), sem variável de ambiente. O brilho da essência fica em 30%, como na prévia aprovada.
  - Conferido:
    - save pós-Hades → menu → Continuar: "ruínas final" checa `forma=protagonista_hades`;
    - forma mortal (essência 0) continua com `protagonista`;
    - nas outras fases o herói segue com os sprites de antes.
  - Regressão completa em lotes: todas as entradas PASSAM.
- **Tridente v002 (prévia, aguardando aprovação), reaproveitando o GLB v001, sem créditos:**
  - `ferramentas/sprites/tridente_afinar.py`: dentes afinados a 55% em torno do centro de cada dente (fatias ao longo do cabo, k-médias em 3 grupos) e cristal ciano da textura a 70% → `reforma_tridente_v002.glb`.
  - `poses_poseidon.py` com `DENTES_FRENTE=1`: depois de apontar a arma, gira a mão em torno do cabo até o plano dos três dentes ficar de frente para a câmera. Os dentes aparecem com o tridente erguido, cravado e na estocada; a mão continua fechada no cabo.
  - Sprites em `assets/characters/poseidon_reforma2/`, prévia com `REFORMA_TRIDENTE=2` (`=1` mostra o v001).
  - Ponta na estocada: 420 px de 448 nos três (original, v001, v002). A área de dano continua terminando nas pontas (185 = 185 px).
  - Comparativo na câmera do jogo: `Drive/08_validacao/reforma_v001/comparativo_tridente_jogo.jpg`.

- **Tridente v002 como padrão (29/11, commit `2926663`, a partir de `57402e0`):**
  - `chefe.gd` usa `poseidon_reforma2` para Poseidon sem nenhuma variável. `REFORMA_TRIDENTE=0` (original) e `=1` (v001) ficaram só para comparação até a publicação (01/12), quando as duas pastas e a variável saíram.
  - Preservados:
    - empunhadura (mesmos quadros aprovados);
    - alcance da estocada (área até 185 px = pontas em 185 px);
    - forma de Hades (`protagonista_hades`, brilho 30%).
  - `teste_poseidon_reacoes.gd` agora imprime os sprites usados, e as entradas "abismo reações" exigem `herói=protagonista_hades chefe=poseidon_reforma2`.
  - **Resultado na configuração padrão, sem variáveis de prévia:**

    | Modo | FPS | Golpes sofridos (onda / tridente) | Contra-ataques | Passos | Alcance |
    |---|---|---|---|---|---|
    | pulo/recuo | 30 | 0 / 0 | 22 | — | 185 = 185 px |
    | pulo/recuo | 60 | 0 / 0 | 20 | — | 185 = 185 px |
    | Passo | 30 | 0 / 0 | 19 | 7 | 185 = 185 px |
    | Passo | 60 | 0 / 0 | 19 | 7 | 185 = 185 px |

    - Nas quatro, a onda que faltou na contagem de evitadas é a que estava no ar quando Poseidon caiu.
  - Também PASSAM: poseidon fluxo, ciclo, vitória, desintegração e "ruínas final" (save após Hades → arena, com a forma de Hades).
  - Pendentes: `main`, ZIP e reserva de créditos.

## Desfecho de Poseidon e Fundações do Olimpo (29/11, a partir de `841a7f3`)

Roteiro aprovado pelo Pedro, com o preço "Perdeu: o próprio fôlego" (História Completa, Área 08).

- **Arena (`scripts/narrativa_poseidon.gd`, criado por `arena_chefe.gd` só em `chefe_poseidon.tscn`):**
  - Com 1 de vida (`vida_minima=1`), Poseidon para (quadro 12 de `derrota`, afundado 16 px e inclinado) e diz: "Basta. Deixe a essência num guardião vivo. Ainda há tempo de recuar." O herói responde.
  - Golpe final: o mesmo mecanismo de Hades/Ares. Só arma depois da fala e só com um toque NOVO na tecla de ataque configurada. A tecla presa (inclusive a que avançou ou pulou a fala com Esc) não conta. Objetivo e dica mostram a tecla (`Controles.tecla("atacar")`).
  - Absorção: fios d'água entram pelo peito, tremor, `fase_essencia=4`, a forma é trocada na hora (`visual_personagem.atualizar_forma()`).
    - Preço: `scripts/folego_curto.gd` (nó "Folego" no herói). A cada ~1,6 s, duas inspirações curtas: o peito sobe 2% e duas baforadas saem da boca. Só visual: física, teclas e velocidades não mudam.
    - O nó entra também em `jogador_referencia.gd` sempre que `fase_essencia >= 4`: o fôlego curto acompanha o herói daqui em diante.
  - Painel: "Novo poder até o fim da próxima fase: Salto da Maré (K). | Perdeu: o próprio fôlego. | O Passo das Sombras se apagou."
  - Depois do painel (`salao()`):
    - rachaduras correm pela cúpula e jatos d'água caem das fendas;
    - a coluna de luz do pilar se parte (fenda e degradê, sem caixa escura);
    - a água sobe pelas bordas em direção ao centro;
    - a concha na base do pilar (x = 820, igual ao fundo `area08_L1_fundo`) abre e mostra a corrente;
    - as bolhas do piso correm até a corrente e sobem por ela; anel e seta marcam a entrada.
    - Objetivo: "A cúpula cede. A concha se abriu atrás do pilar: entre na corrente do elevador." A corrente só leva depois de 1,2 s, para o olhar acompanhar as bolhas.
  - Subida: a tela fica azul (camada 25, abaixo da caixa de diálogo). Fala "VOZ" (nova chave `voz_rotulo` em `dialogo.gd`, mesma cor e som da voz): "A passagem é nossa." O herói: "Cale-se." Cronos continua guardado para o epílogo.
  - `chefe_poseidon.tscn`: `proxima_cena = fundacoes_olimpo.tscn` e sem `portal_destino` (o portal de Zeus saiu desta arena). `EstadoTeste.cena_atual` vira as Fundações já na absorção: retomar pelo menu leva para lá com o Salto.
  - Forma: até os sprites da forma de Poseidon existirem, a essência 4 usa a forma de Hades. `atualizar_forma()` já escolhe `protagonista_poseidon` quando `assets/characters/protagonista_poseidon/personagem.tres` existir.
- **Fundações do Olimpo (`cenas/areas/fundacoes_olimpo.tscn` + `scripts/fundacoes_olimpo.gd`, fase "zeus"):**
  - Cenário: céu `area09_L1_ceu`, o Olimpo ao fundo (`area09_L2_meio` a 62%), mar de nuvens e plataformas `subida_plat_0` e `subida_plat_3` (colisão a 40 px do topo da arte).
  - Plataforma do elevador (x 60–420, y 560): halo calmo e a corrente que trouxe o herói (ele sobe de dentro dela). Entrada: "Fundações do Olimpo — A corrente o deixou sob as pontes do Olimpo".
  - **Vão de 330 px e chegada 60 px mais alta (os valores de partida ficaram).** Borda de chegada dourada sempre visível, pulsando até o pouso. Medido com `teste_fundacoes.gd varredura`, igual a 30 e 60 FPS:
    - pulo simples, saindo a 0, 25 ou 60 px da quina: cai sempre;
    - segundo pulo (quina −20 px, soltando a tecla 2 quadros antes): pousa quando apertado de 0,25 s a 0,75 s depois do primeiro (11 de 15 tempos, janela de 0,5 s). Folga sobre a borda de ≈5 px (0,25 s) até 101 px (0,60–0,70 s);
    - saindo 100 px antes da quina não alcança (o vão pede ir até a borda).
  - Dica "No ar, aperte <PULAR> de novo — Salto da Maré" (`Controles.tecla("pular")`): no Fácil, no primeiro contato com o vão (a 70 px da quina, no chão); no Médio e no Difícil, só depois de 2 quedas. A dica só aparece uma vez por visita. A cena não chama `hud.lembrar_poder()`: a concessão do Salto é anunciada uma vez, no painel.
  - Cair: clarão branco e volta para a plataforma do elevador (150 px antes da quina), sem perder vida nem tentativa.
  - Saída: depois do pouso, à direita (x > 1185) → `area09_zeus.tscn`, com `entrada_pendente="fundacoes"` ("As fundações ficaram para trás: as pontes levam ao Olimpo").
- **Testes (todos PASSAM; regressão completa em lotes também):**
  - `teste_poseidon_narrativa.gd`, modos:
    - forte 30/60: rendição 1×, golpe final por toque novo, dica, painel, concha 1.00, VOZ, chegada às Fundações com Salto pronto, fase zeus, 3 tentativas;
    - esc: Esc pula a fala e a tecla presa não golpeia;
    - presa (60): presa 0, solta 0, toque novo 1;
    - remap: ataque em U; J não golpeia; objetivo e dica mostram U;
    - unica: 2ª vitória mantém a essência 4 e o painel 1×;
    - menu: Continuar → Fundações com o Salto.
  - `teste_fundacoes.gd`:
    - varredura 30/60;
    - padrao, remap (D→L, PULAR→I), medio, medio_remap a 30 e 60: dica certa, quedas sem custo (vida 3→3, tentativas 3→3), 1 salto duplo, chegada à area09.
  - `teste_poseidon_vitoria.gd` reescrito para o fluxo novo (rendição → Fundações, sem portal).
- **Clipe:** `_revisao/reforma/poseidon_desfecho_fundacoes.mp4` (44 s, da rendição ao primeiro pouso, 30 FPS, gravado em 3 trechos). As capturas estão em `_revisao/reforma/clipe_poseidon/caps`.
- **Forma de Poseidon (ComfyUI v002, pronta para o Tripo, aguardando os 60 créditos):** vistas em `_revisao/reforma/forma_mare_comfy_v002.jpg` e silhuetas no tamanho do jogo em `forma_mare_tamanho_jogo.png`.
- Pendentes: forma de Poseidon (Tripo), Zeus, `main` e ZIP.

## Forma de Poseidon: Tripo v002 (prévia, aguardando aprovação; 29/11, a partir de `1da31f3`)

- **Gasto real:** 2 × 30 = **60 créditos** (saldo 1 885 → 1 825; preço conferido na tela antes de gerar). Reserva não usada.
- **Referências:**
  - caneleira: seed 29 do ComfyUI, sem edição;
  - espada: seed 7, editada antes do Tripo (`_revisao/reforma/tripo_v002/espada_mare_s7_dorso.png`). A crista saiu da ponta e foi para o dorso, logo atrás dela; a ponta virou uma ponta de lâmina e as chamas soltas de baixo foram retiradas. Comprimento preservado: topo em y 51 (antes 47) e base em 959 de 1024.
- **Modelos:** `Drive/02_personagens/00_principal/tripo/reforma_v002/` (`reforma_caneleira_mare_v002.glb`, `reforma_espada_mare_v002.glb`, mais cópias da ombreira, da braçadeira e da espada v001 para a forma ser cumulativa).
- **Montagem (`ferramentas/sprites/acessorios_poseidon.py` e `personagens.sh protagonista_poseidon`; também `protagonista_hades`, para reproduzir):**
  - roda `acessorios_hades.py` (ombreira e braçadeira, lado Right);
  - caneleira na canela do lado da câmera (osso Leg). A bota da referência é cortada abaixo de 12% da altura (`CANELEIRA_CORTE`): a sandália atual fica.
  - O disco do náutilo vai no joelho (`CANELEIRA_JOELHO` 0,55). A barbatana acima do joelho é achatada a 50% (`CANELEIRA_FIN`): é a parte principal da silhueta e sobe até a barra da roupa sem cobrir o quadril.
  - Giro 0 (comparados 0/90/180/270 em `_revisao/reforma/tripo_v002/giros.png`): o náutilo e as marcas azuis ficam para a câmera e a barbatana sobe pela frente do joelho.
  - Conferido em pular e correr (`fin_jump_run.png`): a peça não atravessa o pé nem a roupa no salto (o segundo salto usa a mesma animação).
  - Espada da maré: mesmo tamanho e altura de empunhadura da de Hades. Mesma proporção na malha: guarda em 25–30% e ponta em 100%. Cabo em `--pivo 0.394,0.5,0.1` (centro do cabo em x).
- **Alcance:** a ponta de metal no quadro de impacto fica igual à da espada de Hades (quadros 9, 12 e 15: 74,9/82,7/90,5 px no jogo contra 74,1/82,7/90,5). A crista azul passa até 5 px da ponta, ainda dentro da zona do golpe (até 147 px). Prancha: `impacto_hades_x_poseidon.png`.
- **Sprites:**
  - `Projeto/assets/characters/protagonista_poseidon/` (também em `Drive/06_prontos_para_o_jogo/personagens/protagonista_poseidon/v002`), com as mesmas 7 animações e quadros da forma de Hades.
  - **Só com `REFORMA_FORMA_MARE=1`**: sem a variável, a essência 4 continua com a forma de Hades. Com ela, a forma troca na absorção (`atualizar_forma()`) e também ao retomar nas Fundações pelo menu. Conferido em `teste_poseidon_narrativa` menu/forte: "preço=protagonista_poseidon", "Fundações: … forma=protagonista_poseidon"; sem a variável, protagonista_hades.
- **Prévias em `_revisao/reforma/tripo_v002/`:**
  - `forma_mare_transformacao.mp4` (golpe final → absorção → painel);
  - `fundacoes_hades_x_poseidon.mp4` (a mesma travessia nas duas formas, com o segundo salto e o pouso);
  - `formas_hades_x_poseidon_escala_real.png` (andar, atacar, subida/segundo salto/descida, nos dois sentidos, escala 0,78 sobre o céu das Fundações).
- Pendentes: aprovação para tirar a variável (tornar definitiva), reserva, `main` e ZIP.

- **Forma de Poseidon como padrão (29/11, commit `4aec08b`, a partir de `96dfbb3`):**
  - `visual_personagem.atualizar_forma()` usa `protagonista_poseidon` para a essência 4 sem nenhuma variável (`REFORMA_FORMA_MARE` saiu). A essência 3 continua com `protagonista_hades`.
  - Os sprites, as dimensões da caneleira e da espada e o pivô são os de `96dfbb3`. A ponta de metal no impacto continua no mesmo alcance da espada de Hades.
  - `rodar_testes.py` agora exige a forma certa:
    - desfecho de Poseidon (forte 30/60, Esc, ataque preso, remapeado): "forma luta=protagonista_hades preço=protagonista_poseidon" (troca na absorção) e "Fundações: … forma=protagonista_poseidon";
    - sair pelo menu: Continuar → Fundações com a forma de Poseidon e o Salto pronto;
    - Fundações padrão/remap/Médio/Médio remap a 30 e 60 FPS: segundo salto (1 salto, pouso na borda) com forma=protagonista_poseidon; janela do salto 30/60 igual (0,25–0,75 s);
    - essência 3 com a forma de Hades: "abismo reações" (herói=protagonista_hades) e "ruínas final" (forma=protagonista_hades).
  - **Regressão completa sem variável de prévia: as 146 entradas PASSAM** (lotes 0–14, 14–22, 22–30, 30–42, 42–55, 55–66, 66–78, 78–88, 88–96, 96–104, 104–112, 112–119, 119–129 e 129–146).
  - Pendentes: `main`, ZIP e reserva de créditos.

## Pontes da Área 09 até a luta contra Zeus (29/11, a partir de `4cf9d6d`; vitória e epílogo ficam para a próxima rodada)

- **Subida ao Olimpo: aplicação do Salto da Maré (`scripts/subida_olimpo.gd`, `shaders/escada_quebrada.gdshader`).**
  - O lance de cima da escadaria desabou. A arte é recortada por um shader que entende a escada em 3/4: cada degrau sai da linha dos pés na direção (0,959; 0,283) por 255 px, com 40 px de espelho por baixo. O trecho entre x 715 e 885 some, com bordas irregulares escurecidas. Restos de degrau ficam pendurados nas duas bordas, pedrinhas caem e o patamar continua inteiro.
  - Colisão: a rampa vai até a quebra (x 715). Depois vem o patamar (y 313,6), com uma face vertical na borda para o herói escorregar se bater nela.
  - **Onde pisar e esperar (visível em qualquer dificuldade):**
    - halo calmo no pé da escada, no degrau quebrado (x 640–715, sem raios) e no patamar;
    - a quina do degrau quebrado tem brilho frio (de onde se pula);
    - a borda do patamar fica acesa em dourado e pulsa até a chegada.
  - Os raios só miram nos degraus de baixo (x 500–640). O raio de demonstração cai em x 580.
  - **Medidas** (vão de 203 px, patamar 128 px acima; varredura igual a 30 e 60 FPS):
    - o pulo simples cai sempre, saindo a 0, 25 ou 60 px da quina;
    - o segundo pulo pousa quando apertado de 0,15 a 0,70 s depois do primeiro (12 de 15 tempos), com folga de 16 px (0,70 s) a ~200 px sobre a borda.
  - Cair no vão: clarão e volta ao degrau quebrado, sem perder vida nem tentativa.
  - Dica "No ar, aperte <PULAR> de novo — Salto da Maré": no Fácil, no primeiro contato com a quina; no Médio e no Difícil, depois de 2 quedas.
  - Objetivo novo: "Suba até o portal do palácio. O lance de cima desabou: do degrau quebrado, alcance a borda dourada do patamar."
- **Zeus: alvo legível e aviso próprio do 2º raio (`scripts/marca_raio.gd`, usada por `chefe.gd` e `raio_marcado.gd`).**
  - **Base comum:**
    - sombra escura larga sob a marca (contraste com o piso dourado e com os feixes de luz);
    - contorno preto sob cada linha clara;
    - bordas da área real (±45 px) e coluna fraca de onde o raio desce;
    - nos últimos 12% a marca inteira pisca em branco ("agora").
  - **1º raio:** alvo REDONDO azul, em ritmo contínuo. O preenchimento cresce do centro até a borda (cheio = cai), um anel branco se fecha até a borda e a mira tem tiques.
  - **2º raio (segunda metade):** LOSANGO violeta, em ritmo de 3 batidas.
    - O preenchimento sobe em degraus e dois colchetes saltam para dentro a cada batida, com um tique seco (`raio_aviso`) mais forte a cada uma.
    - Três pontos acima da marca contam as batidas, e um zigue-zague atravessa o losango.
    - O som do aviso (`raio_aviso2`), a contagem ◆◇/◆◆ e o "2º RAIO!" continuam.
  - **Janela:** a recuperação depois da sequência continua 1,4 s ("Guarda aberta: ataque agora!" + marcador de ATAQUE). Não há abertura entre os dois raios.
  - Prancha: `_revisao/zeus_v005/zeus_marcas_zoom.jpg` (1º e 2º raio a 25/60/92% do aviso).
- **Portal físico do Olimpo (proposta; nada integrado ao jogo):**
  - ComfyUI `ferramentas/cenarios/prompts/zeus_v005_portal_olimpo.json`, com referências `ascensao_ref_subida_patamar.png` (o patamar no jogo) e `ascensao_portoes_s41.png` (Portões de Ares). Gerei 4 propostas:
    - templo com portas de bronze e raio, s31/s47;
    - arco de mármore com grade dourada e águia no fecho, s31/s47.
  - Recortes em `Drive/03_cenarios/portais/v005_olimpo/`. Prévia na câmera do jogo, no patamar da Subida (base y 326, 300 px de altura): `_revisao/zeus_v005/portal_olimpo_na_camera.jpg`.
  - Recomendo o **arco s31**: a grade dourada pode subir para dentro do arco como a grade dos Portões de Ares (mesma linguagem de integração).
  - A grade pode ser modelada no Blender, como a `grade_s41` (sem créditos). O Tripo só seria útil para a águia do fecho (estimativa 30 créditos). Nenhum crédito gasto.
- **Testes novos (todos PASSAM):**
  - `teste_subida_salto.gd`:
    - varredura 30/60;
    - padrao, remap (direita L, PULAR I), medio e medio_remap a 30 e 60: dica certa, quedas sem custo (vida 3→3, tentativas 3→3), 1 salto duplo, arena de Zeus, forma de Poseidon.
  - `teste_zeus_duplo.gd`, só por teclas:
    - padrao e remap (direita L, ataque U) a 30/60: raio simples → esquiva → contra-ataque acerta; fúria; esquiva das duas marcas da sequência dupla (0 golpes sofridos); sem abertura entre os dois; contra-ataque depois do 2º acerta. Para chegar à fúria rápido, o teste leva Zeus a meia vida + 1 antes do golpe que a dispara.
    - menu a 30/60: entra na arena, sai pelo menu, Continuar → `chefe_zeus.tscn` com a forma de Poseidon e o Salto.
  - `teste_subida.gd`: parado/desvia agora em x 590 (fora do degrau quebrado). "subir" virou "só andando cai no vão" (vida 3, tentativas 3, não chega ao patamar).
  - Também: `captura_cena.gd` (capturas de qualquer cena, herói em x,y) e `captura_zeus_marcas.gd`.
  - **Regressão completa: as 162 entradas PASSAM.**
- **Clipe:** `_revisao/zeus_v005/pontes_ate_zeus_segunda_metade.mp4` (31 s, 30 FPS, `testes/clipe_pontes_zeus.gd`, gravado em 3 trechos). Mostra:
  - pontes; os três guardiões são derrubados pelo script aos 2,5 s, para o clipe focar na travessia;
  - Subida: esquiva do raio de demonstração, espera no degrau quebrado com a dica, Salto da Maré até a borda dourada;
  - Zeus: 1º raio esquivado e contra-ataque; fúria (levada pelo script a meia vida); sequência dupla com esquiva das duas marcas; contra-ataque na abertura.
- Pendentes: aprovação desta rodada, escolha do portal, `main`, push e ZIP.

## Portal do Olimpo: arco s31 com grade dourada (29/11, commit `7987562`, a partir de `f820e3e`; aprovado por Pedro: arco s31)

- **Arte (`ferramentas/cenarios/portal_olimpo_camadas.py`):**
  - Parte da arte aprovada `zeus_v005_portal_olimpo_arco_s31`. Recorta o fundo verde ligado às bordas por busca em largura; o interior do vão não é tocado (o recorte por cor antigo deixava a peça translúcida e rosada).
  - Tira o reflexo verde das bordas e abre o vão do arco (retângulo + meia elipse medidos na arte): a grade pintada sai.
  - A águia do fecho, as colunas, o arco e os degraus ficam da arte aprovada.
  - Saídas: `assets/cenario/zeus/portal_olimpo_frente.png` (695×915) e `portal_olimpo_vao.png` (máscara branca, alfa = vão). Cópias em `Drive/03_cenarios/portais/v005_olimpo/`.
  - Vão na arte recortada: x 249–477, topo do arco 289, soleira 807.
- **Grade 3D (`ferramentas/cenarios/portao_olimpo_blender.py` → `assets/modelos/grade_olimpo.glb`, 38 KB), 2,28 × 5,18 m (1 m = 100 px da arte):**
  - 8 barras redondas de ouro, cada uma com garfo de raio embaixo (ponta em losango + dois dentes abertos);
  - duas faixas de raios em zigue-zague (z 2,06 e 3,66), com ponta de seta sobre cada barra;
  - travessas de base e de cima.
  - Os materiais têm só nome ("Ouro", "OuroEscuro"); a Godot aplica a cor e o brilho.
  - Nenhum crédito do Tripo gasto.
- **Cena (`scripts/portao_olimpo.gd`, usada pela Subida):**
  - A grade é renderizada de frente numa SubViewport (luz do dia pela esquerda e contraluz quente do palácio).
  - Grade e luz do palácio ficam dentro de um Sprite2D com a máscara do vão e `clip_children`: ao subir, a grade some por trás do arco, como nos Portões de Ares.
  - O arco/frente fica por cima. Escala 0,36, com a soleira do vão na linha dos pés do patamar (1140, 313,6); os degraus da base assentam no mármore do patamar.
  - O círculo amarelo antigo (`_draw`) saiu.
  - **Abertura:** ao pisar no patamar, o portal abre 0,5 s depois (estalo dourado com faíscas → a grade sobe 2,2 s → pequeno quique). Enquanto isso a luz do palácio passa de penumbra dourada a luz plena.
  - **Passagem:** uma parede de colisão fica no vão até a **folga visível** embaixo da grade passar de 152 px (o herói tem 146 px de colisão). Só então `passagem_livre` tira a parede. Medido: 1,73 s depois do início da abertura, com folga de 155–157 px.
  - **Travessia:** o herói anda até a soleira e some na luz do palácio (clarão e leve encolhida); a arena de Zeus abre com "trono_zeus".
- **Testes (todos PASSAM):**
  - `teste_portal_olimpo.gd passagem` 30/60: fechado no início; a parede segura o herói em x 1074 (vão em 1099); abre ao chegar; passagem livre com folga 155–157 px; atravessa → `chefe_zeus.tscn`.
  - `teste_portal_olimpo.gd menu` 30/60: sai pelo menu no meio da abertura; Continuar → Subida com o portal fechado (estado 0, folga 0); a parede segura de novo; abre e atravessa.
  - **Regressão completa: as 166 entradas PASSAM.**
- **Capturas na câmera do jogo** (`_revisao/zeus_v006/`): `01_fechado`, `02_abrindo`, `03_abrindo_b`, `04_livre`, `05_atravessando` e a prancha `portal_estados.jpg`.
- **Clipe final:** `_revisao/zeus_v006/pontes_portal_zeus_furia.mp4` (52,7 s, 30 FPS, `testes/clipe_pontes_zeus.gd`, gravado em 5 trechos), sem nenhum atalho:
  - **Pontes, luta normal:** o robô lê as áreas de golpe dos guardiões (só na frente deles). Sai da faixa quando dá tempo, passa por trás quando está encurralado e, sem tempo, usa pulo + Salto da Maré por cima do golpe. Pula a esfera do Sentinela e ataca quem está parado ou se recuperando. Os três caem em 12 s; o herói leva 1 golpe (esfera).
  - **Subida:** esquiva do raio, espera no degrau quebrado com a dica, Salto da Maré até a borda dourada. No patamar o portal abre e a grade sobe por trás do arco; o herói atravessa quando a passagem libera.
  - **Zeus:** esquiva e contra-ataques nas aberturas; a fúria vem pelo dano do jogador (Zeus 8/16 aos 42,7 s). Na sequência dupla o herói esquiva das duas marcas e contra-ataca na abertura.
- Pendentes: aprovação; vitória de Zeus, epílogo, `main`, push e ZIP.

## Desfecho de Zeus, prisão de Cronos e escolha final (30/11, a partir de `62a769e`; aguardando aprovação antes do `main`)
Roteiro aprovado por Pedro em 29/11 (22:58), com as decisões dele: preço "o próprio silêncio"; a queda leva direto à prisão; romper exige um toque novo na magia e uma carga de ~2 s; entregar exige confirmação explícita; "Rever o final" reproduz a escolha registrada.
- **Arena (`scripts/narrativa_zeus.gd`, ligada em `arena_chefe.gd` para `chefe_zeus.tscn`):**
  - **Rendição:** Zeus fica com 1 de vida (`vida_minima`), cambaleia para fora do círculo de contenção e cai de joelhos (`derrota` quadro 12). O círculo apaga e a dica da luta some.
  - **Folha:** o herói põe a folha de bronze no degrau do trono. Ela é desenhada no degrau e mostrada numa moldura no alto à direita (`assets/historia/z_folha_degrau.jpg`) enquanto dura a fala.
  - **Falas:** VOCÊ → ZEUS ×2 (sem dizer o nome de Cronos) → VOCÊ → VOZ "Um último golpe." O orador "zeus" entrou em `dialogo.gd`, junto com "cronos".
  - **Golpe final:** objetivo "Termine o confronto (tecla)". O golpe só sai com um toque **novo** em ATAQUE, inclusive depois de pular com Esc. O herói recolhe a folha antes de golpear.
  - **Absorção:** fios dourados entram no peito e as cinco marcas (rosa, laranja, verde, azul, ouro) giram em volta do herói. A arena mostra "Cinco marcas. Nenhuma voltou aos guardiões."
  - **Painel:** "Quinta marca: o Raio de Zeus, guardado para o fim. / Perdeu: o próprio silêncio. / O Salto da Maré se apagou."
  - **Salvamento:** a 5ª essência é concedida e salva **uma vez** (`concessoes`). `cena_atual` = arena de Zeus; a jornada **não** termina aqui (`concluir_jornada` só roda sem narrativa).
  - **Silêncio perdido (`scripts/voz_interrompe.gd`, camada 22):** da absorção até a escolha, a VOZ interrompe com frases curtas no alto à direita. Cada frase fica 2,4 s e o intervalo varia entre 4 e 6,5 s. Não cobre objetivo, dicas, vida, barra do chefe, painel nem a caixa de fala.
  - **O salão cede:** o círculo racha em raios, os quatro pilares de luz apagam um a um e o piso abre um poço de borda irregular (correntes, brilho vermelho, dois olhos, nenhum nome). O objetivo pede "Desça pela fenda no círculo". O herói cai, `cena_atual` passa a ser o epílogo e a cena troca com `entrada_pendente = "queda"`.
  - **Retomada antes da queda:** com 5 essências e sem escolha salva, a arena abre **já quebrada**: sem Zeus, sem luta e sem nova concessão. A voz continua e a fenda está aberta.
- **Epílogo (`scripts/historia.gd`):**
  - **Páginas:**
    - queda no poço (`e6_poco.jpg`, com as marcas);
    - o gigante;
    - "Cronos. Era a voz desde o jardim.";
    - CRONOS "— Filho. Você chegou." / VOCÊ "— Você não é meu pai.";
    - por que ele guiou o herói (alguém do seu sangue para trazer as cinco chaves; as essências invertem os selos);
    - a folha e o sinal dos antepassados que fugiram (`e7_folha_sinal.jpg`);
    - VOCÊ "— Ela guardou o sinal de quem disse não.";
    - CRONOS "— Fique imóvel. Há um lugar para você na nova era." (escolha).
  - **Voz:** antes do nome, a voz interrompe no alto à esquerda ("Mais fundo.", "Olhe para mim."). Depois da revelação, o rótulo passa a ser **CRONOS**, inclusive se Esc pular a revelação.
  - **Escolha:** dois botões, cada um com a prévia do que acontece.
    - **Romper:** selecionado com o botão ou com a tecla de magia. A tecla que selecionou não conta: é preciso soltar e pressionar de novo. Segurando, carrega em 2 s, com anel em volta do emblema, barra e "Carregando o Raio N%".
      - A voz escala: "Pare." "Você vai morrer." "Fique imóvel!"
      - Soltar cedo ou Esc volta à escolha.
      - Completo: a escolha é salva, a música e a voz cortam, o raio cai e as cinco marcas apagam uma a uma (viram cicatrizes).
      - Seguem `e3_romper`, a viga (`e4_reconstruir`), um breve silêncio (tela escurece, música zero, 2,6 s) e a cartela "Poderes: nenhum · Marcas: cinco cicatrizes · Voz: silêncio".
    - **Entregar:** abre a confirmação "Entregar as cinco essências a Cronos? Não há como desfazer." (foco em Voltar; Esc volta). Antes dela nada muda (sem espera, sem salvar).
      - Confirmado: salva a escolha. Só então começa a espera: as marcas escorrem para as correntes e CRONOS diz "Isso. Fique imóvel."
      - Seguem `e5_entregar` ×2 e a cartela "Poderes: a serviço de Cronos · Voz: nunca mais em silêncio".
  - **Retomada no epílogo antes da decisão:** abre direto na escolha, com o Raio disponível.
- **Save (`estado_teste.gd`):**
  - `ramo_final` agora é salvo.
  - Saves novos só marcam a jornada concluída na escolha (`concluir_jornada(ramo)`).
  - Saves antigos sem a chave continuam como antes (5 essências = jornada concluída; "Rever o final" volta à escolha).
- **Menu:** depois do final, o fundo é a folha do desfecho: `menu_romper.jpg` (bancada consertada) ou `menu_entregar.jpg` (entre correntes). "Rever o final" reproduz o ramo salvo sem perguntar: Esc leva à escolha registrada, e Espaço a executa sem salvar de novo.
- **Ilustrações (ComfyUI, `final_v001`, seeds 11/37; escolhidas):**
  - `folha_degrau_s11` → `z_folha_degrau.jpg`;
  - `poco_prisao_s37` → `e6_poco.jpg`;
  - `folha_sinal_s37` → `e7_folha_sinal.jpg`;
  - `menu_romper_s11` → `menu_romper.jpg`;
  - `menu_entregar_s37` → `menu_entregar.jpg`.
  - Prévias: `_revisao/zeus_final_v001/comfy_v001_a.jpg` e `_b.jpg`. A fila foi reenviada uma vez porque o ComfyUI reiniciou e perdeu 4 pedidos.
- **Testes (`testes/teste_zeus_narrativa.gd`, só por eventos de tecla; 10 entradas novas no runner):**
  - **romper 30/60 e entregar 30/60:**
    - rendição 1×, golpe só com toque novo, painel com "Perdeu: o próprio silêncio.", essência 5 concedida 1×, salvo 5/false/chefe_zeus;
    - pilares apagados, fenda, epílogo;
    - vozes `VOZ: Mais fundo.`, `VOZ: Olhe para mim.` e depois `CRONOS: …`;
    - **romper:** K ainda preso não carrega (carga 0,00); carga de 2,0–2,1 s; decisão salva no arquivo;
    - **entregar:** antes da confirmação, ramo vazio, jornada false e marcas ainda em órbita;
    - cartela, menu com fundo do ramo, recarga do save, "Rever o final" reproduz o ramo.
  - **cancela:** solta aos 0,42 → volta; Esc na carga → volta; confirmação desfeita com Esc. Cancelamentos=2 e depois rompe.
  - **remap:** magia em O. K na escolha não faz nada; prévia e dica mostram O; O carrega e rompe.
  - **esc:** Esc pula as falas da arena; no epílogo leva à escolha (rótulo CRONOS); Esc na escolha não decide.
  - **salao:** sai pelo menu depois do painel → Continuar abre o salão quebrado (Zeus invisível, concessões=0, poço 1,0) → fenda → epílogo do começo.
  - **escolha:** sai no meio do epílogo → Continuar abre na escolha (índice 8).
  - **unica:** chamar a vitória de novo mantém essência 5 e concessões=1.
  - **Regressão completa: as 175 entradas PASSAM.** A entrada antiga "zeus final" (`teste_zeus_final.gd`) foi substituída. O arquivo ficou sem uso; não foi apagado porque apagar ainda depende de permissão.
- **Revisão (`_revisao/zeus_final_v001/`):**
  - capturas `caps2/` e as pranchas `contato_2.jpg` e `videos_quadros.jpg`;
  - **vídeos:** `zeus_rendicao_ate_romper.mp4` (110 s: rendição → golpe → painel → salão cede → queda → epílogo → carga → raio → viga → cartela → menu) e `zeus_escolha_entregar.mp4` (34,6 s: escolha → confirmação → espera → cartela → menu).
  - Os trechos foram gravados com `GRAVAR_DE/GRAVAR_ATE`. O epílogo foi gravado com `INICIO=epilogo`; o primeiro quadro de cada trecho foi descartado (vem preto).
- Pendentes: aprovação de Pedro; `main`, push e ZIP ficam para a entrega.

## Integração ao `main` e build de revisão (30/11; aguardando aprovação da build antes do push e do ZIP)
- **`main` = `bf590ff8fe3e7e238b3923dc2687858032857637`**, por fast-forward a partir de `b0c0bc6` (histórico linear, sem merge commit).
  - O primeiro `git merge --ff-only` parou no meio porque o git não podia apagar o `index.lock` na pasta montada.
  - Com a exclusão liberada, removi o lock que tinha sobrado e concluí o mesmo avanço com `update-ref` + `reset --hard bf590ff`.
  - Árvore limpa no fim.
- **Build de revisão do `main`** (exportada pelos presets do projeto, sem `testes/`), em `Entrega/revisao_bf590ff/`. A entrega v10 não foi tocada.
  - `Windows/AscensaoAoOlimpo.exe` (291 989 824 bytes, PCK embutido; sha256 `c1f1bd54…62e8ea`).
  - `Linux/AscensaoAoOlimpo.x86_64` (256 211 568 bytes; sha256 `ae63b7e4…50f2c8`).
  - A exportação direto na pasta montada passa de 3 min. Por isso exporto no disco da VM (`~/build`) e copio depois; as cópias foram conferidas byte a byte.
- **Como foi validada (fora da pasta do projeto, em `~/build/run`):**
  - O binário Linux de release abre e roda 25 s sem erro. Só aparece o aviso de ALSA: a VM não tem placa de som.
  - O template de release ignora `-s`. Por isso a campanha roda o **pacote exportado** pela Godot 4.7.2 (`--main-pack`) com `ferramentas/campanha.gd`, a partir de um save vazio.
  - Rodei a campanha contra o PCK do `.exe` do Windows e contra o binário Linux.
- **Campanha contínua, do Novo Jogo até um final** (`ferramentas/campanha.gd`):
  - Menu → Novo jogo → Fácil, só com Enter, com o foco certo em cada botão.
  - Sequência sem interrupção: Prólogo → Jardim → Galeria → Santuário → Portões → Antecâmara → Ares → Arquivos → Estige → Hades → Ruínas Alagadas → Travessia → Poseidon → Fundações → Pontes → Subida → Zeus → epílogo.
  - Final **Romper**: K seleciona, K de novo, carga de 2,0 s, cartela.
  - Em seguida, Menu → **Rever o final** reproduz Romper.
  - **26 cenas num único processo, 279 s de jogo**, tanto com o PCK do `.exe` quanto com o binário Linux.
  - Log: `_revisao/build_bf590ff/campanha_windows_pck.log` e `campanha_linux.log`.
- **O outro final pelo save anterior à escolha:**
  - O save foi copiado no momento em que o epílogo chegou à escolha: cena = epílogo, ramo vazio, jornada false.
  - Depois de Romper, esse save foi recolocado e recarregado → Continuar → o epílogo abriu **direto na escolha** (página 8), com o Raio disponível.
  - Entregar → confirmação (ramo ainda vazio) → Entregar → cartela.
  - Menu com o fundo do desfecho → **Rever o final reproduz Entregar**.
  - Save final no disco: `ramo_final=entregar`, `jornada_concluida=true`, `fase_essencia=5`.
- **Artes:** a mesma campanha rodou com tela (xvfb, 1280×720) em 3 execuções. Cada execução encerra no começo de uma cena e a seguinte retoma pelo menu → Continuar.
  - Todas as cenas aparecem com as artes certas. Nenhum sprite visível ficou sem textura em nenhuma cena.
  - Prancha: `_revisao/build_bf590ff/campanha_capturas.jpg`.
  - De bônus, uma execução foi interrompida depois do painel de Zeus e retomou **no salão já quebrado** (sem nova concessão), caiu pela fenda e seguiu.
- **Áudio:**
  - Em todas as cenas a música certa foi pedida e carregou do pacote (`stream=true`): menu, afrodite, ares, hades, poseidon, zeus, batalha_zeus, encerramento.
  - Gravação da mistura pela build (menu → Santuário, `audio_menu_ate_santuario.mp4`): som contínuo, média de −26 a −14 dB.
- **Saves:** gravados e relidos pela build a cada cena (Continuar em 3 pontos diferentes); ramo e jornada conferidos no arquivo; as opções do Pedro foram restauradas no fim.
- **Assistência da campanha:**
  - O herói fica invulnerável.
  - Inimigos comuns e o mecanismo da antecâmara caem por dano direto, e os chefes recebem um golpe de 50 que leva à rendição.
  - A corrente do Estige parte e a onda da praia é atravessada por chamada direta; os espelhos da Galeria giram por chamada direta.
  - Todo o resto vai por teclas: andar, pulos, Salto da Maré, Bênção no vigia, examinar, falas, golpe final por toque novo, alavanca, ruínas, fenda, escolha, confirmação e menu.
  - Cada mecânica assistida já passa no runner só por teclas.
- **Problemas que ainda afetam a entrega:**
  1. **O `.exe` não pôde ser aberto nesta VM** (não há Windows nem Wine). O conteúdo do PCK embutido foi validado; falta abrir o `.exe` no Windows: janela, som real, controle e pasta de save do Windows.
  2. **Portal do Santuário (pequeno):** o portal de Ares cai em x≈1035. Se o herói estiver parado ali, perto da parede direita (x≈1074, onde ele termina a luta), entrar não dispara: a área só reage a quem **entra** nela. É preciso dar um passo para fora e voltar. Correção sugerida: disparar também se o herói já estiver dentro quando o portal libera. Não corrigi sem aprovação.
  3. **Áudio:** na luta do Santuário o pico da mistura chega a 0 dBFS (há risco de estourar quando vários efeitos tocam juntos). Não é audível como erro na gravação, mas vale um limitador no barramento Master.
  4. A Godot avisa sobre recursos e objetos ainda em memória ao sair. Isso acontece só porque o roteiro de teste encerra o jogo no meio de uma cena.
- Pendentes: aprovação da build pelo Pedro; push e ZIP depois disso.

## Portal do Santuário, mixagem da luta de Afrodite e nova build (30/11, commit `243a050`; aguardando aprovação antes do push e do ZIP)
- **Portal (`scripts/portal_tematico.gd`):**
  - Ao fim da abertura (`_liberar`), o portal confere quem já está dentro do vão (`get_overlapping_bodies`). Se o herói estiver lá, ele atravessa sem precisar sair e entrar de novo.
  - A travessia passa por `_entrar()`, que conta `entradas` e só emite `entrou` uma vez, venha do sinal de entrada ou do herói que já esperava.
  - A arena continua com a sua guarda (`resultado = "saindo"`).
  - Vale para todos os portais temáticos.
- **Teste `testes/teste_portal_santuario.gd`** (só por teclas depois do golpe de 50; 6 entradas novas no runner, 30 e 60 FPS):
  - **dentro:** o herói vai ao vão antes de abrir e espera parado. No fim da abertura está no vão (x 1030–1038, portal em 1035) e atravessa.
  - **depois:** o herói espera longe (x 695) até abrir por completo +1 s e então entra.
  - **sai:** está no vão quando a abertura começa, sai antes do fim e volta depois.
  - Nos três casos: `entrou` 1×, uma saída pela arena e Portões de Ares carregados **1×** (2 s depois a cena não recarrega).
  - Antes da correção, no `main` `bf590ff`, o caso **dentro** ficava parado no Santuário até o tempo esgotar.
- **Mixagem (`scripts/audio.gd`), medida com `testes/medir_audio_afrodite.gd`:**
  - A medição grava a mistura pelo movie writer, com as opções de volume padrão.
  - Trechos medidos: conversa com música, luta real, 6 efeitos de combate no mesmo quadro (3×), rendição, golpe final, espelhos partindo e painel.
  - **Antes:** a luta comum já saturava: pico 0 dBFS, 82 amostras cortadas e RMS −15 dB. No pior caso: 2 640 amostras cortadas e RMS −9,5 dB. A conversa com música ficava em −23,5 dB RMS (pico −7,5). Os golpes ficavam ~8 dB acima das falas e da música, sem margem.
  - **Ajuste:** efeitos −3 dB em `tocar()` (`EFEITOS_DB`; a relação entre os efeitos não muda) e limitador no Master com teto de −1 dBFS (`AudioEffectHardLimiter`).
  - Um compressor no barramento de efeitos foi testado e descartado: abafava em 11–14 dB os eventos isolados (vitória, golpe final).
  - **Depois:** nenhuma amostra cortada em nenhum trecho. Picos: luta −1,0, pior caso −1,0 (o limitador segura), espelhos −2,3, painel −3,6. RMS da luta −17 dB, cerca de 6 dB acima da conversa com música (que não mudou: −23,5 / pico −7,5). Os avisos continuam acima da música.
  - Os sons das falas (`ui_navegar`, sussurro da voz) também descem 3 dB. Continuam claros sobre a música, que não mudou.
- **Regressão completa:** as **181 entradas PASSAM**.
- **Nova build** (commit `243a050`), em `Entrega/revisao_243a050/Windows/AscensaoAoOlimpo.exe`:
  - 291 990 384 bytes;
  - **sha256 `3c1dd14803f222da6c0617c74927682765a3340da9d5fc8616d6edcb25e17b1c`**;
  - cópia conferida byte a byte.
  - Exportada no disco da VM e copiada (exportar direto na pasta montada passa de 3 min).
  - O `main` continua em `bf590ff`; o avanço para `243a050` fica junto com o push.
- **Conferência no `.exe` do Windows:** a VM não roda `.exe`. Rodei o **pacote embutido no próprio `.exe`** (`--main-pack AscensaoAoOlimpo.exe`) fora da pasta do projeto:
  - `teste_portal_santuario` dentro/depois/sai a 30 e 60 FPS: os mesmos resultados acima (entradas 1, saída 1, Portões 1×).
  - Gravação com tela e som da vitória de Afrodite até os Portões, caso **dentro** (`_revisao/build_243a050/exe_vitoria_afrodite_portoes.mp4`, 40,9 s; quadros em `exe_quadros.jpg`). Mostra luta, rendição, espelhos partindo, painel, mapa, portal caindo no herói, travessia sem andar e chegada aos Portões.
  - Áudio dessa gravação: pico −1,8 dBFS, 0 amostras cortadas.
  - Campanha completa contra o mesmo `.exe`: 26 cenas, os dois finais e "Rever o final" de cada um (`campanha_exe.log`).
  - **Falta só abrir o `.exe` no Windows** (janela, dispositivo de som real, controle, pasta de save do Windows). Não usei a tela do Pedro.
- Pendentes: aprovação; avanço do `main` para `243a050`; push e ZIP.

## Entrega v11 (30/11; build Windows de `243a050` aprovada por Pedro)
- **`main` = `404ad5bda9362378e07138939bd57621de382506`** por fast-forward a partir de `bf590ff` (inclui a correção do portal, a mixagem e os registros). Ainda sem push.
- **`Entrega/AscensaoAoOlimpo_Windows_v11.zip`** (218 078 530 bytes, sha256 `a5129459e9f5036b656afa3e2bffb9d8a90888f4ab10afb49bbd5f6b48c7d5bd`):
  - `AscensaoAoOlimpo_Windows/AscensaoAoOlimpo.exe`: o executável validado de `243a050`, sha256 `3c1dd14803f222da6c0617c74927682765a3340da9d5fc8616d6edcb25e17b1c`. Entre `243a050` e `404ad5b` só o README muda.
  - `LEIA-ME.txt`: o da v10 com a seção "VERSÃO 11" e a linha de interagir atualizada (CRLF, para o Bloco de Notas).
- **`Entrega/AscensaoAoOlimpo_Linux_v11.zip`** (208 419 721 bytes, sha256 `d43ec64f61a08112313a4b0d78a15235e0757a471c747b58eb737576fef3ab34`):
  - Exportado de `404ad5b` (o código corrigido). `AscensaoAoOlimpo.x86_64` sha256 `fbd62c0c88616c1ee957f9aaaf521e8f3b7179a74327e71a2386d99967d9c712`, executável.
  - Também traz `criar_atalho.sh`, `icone.png` (iguais aos da v10) e `LEIA-ME.txt` com a seção da versão 11.
  - Validado antes de empacotar: o binário de release abre e roda; a campanha completa contra ele passa (26 cenas, os dois finais e "Rever o final" de cada um); o portal do Santuário passa nos casos dentro/depois/sai (entradas 1, Portões 1×).
- **Conferência depois de extrair**, em outra pasta, a partir dos ZIPs já copiados para `Entrega`:
  - O SHA-256 do `.exe` extraído é igual ao validado; o do Linux é igual ao exportado.
  - O Linux extraído abre direto no menu, com música (média −26,8 dB, pico −7,5).
  - O `.exe` extraído abre o mesmo menu e a mesma música pelo pacote embutido. A VM não executa `.exe`: falta abrir no Windows.
  - Prancha: `_revisao/entrega_v11/abertura_v11.jpg`.
- **v10 preservada:** os ZIPs v10 e as pastas `AscensaoAoOlimpo_Windows/` e `AscensaoAoOlimpo_Linux/` não foram tocados; os SHA-256 dos ZIPs v10 conferem.
- Pendentes: push do `main` (remoto por SSH, `git@github.com:PedroBrassi/ascensao-ao-olimpo.git`) com a confirmação do Pedro; abrir o `.exe` no Windows.

## Correções visuais v12 (30/11, branch `correcoes-visuais-v12` a partir de `d580666`; aguardando aprovação)
Pedidos do Pedro com 5 capturas da build v11.
1. **Espelhos da contenção (Santuário):**
   - O rosto da mãe vinha de uma `AtlasTexture`. Com ela, o UV do shader `reflexo_mae` era o da ilustração inteira: o oval não fechava e o ruído do "sumir" virava quadrados.
   - Agora o recorte é uma textura própria (`Image.get_region`), na proporção do vidro oval da moldura (medido: x 19–93, y 27–131 de 113×160), e preenche o vidro.
2. **Folha de bronze (preço de Afrodite):**
   - A imagem vazava da moldura porque o `TextureRect` recebia o tamanho antes do `expand_mode`, e o tamanho mínimo ficava o da textura.
   - Corrigido aqui, no mapa e no quadro dos Arquivos (mesmo erro).
   - O risco vermelho (`Line2D` "sangue") saiu.
3. **Mapa da rota:**
   - Com o mesmo erro de tamanho, a imagem aparecia em 1324×716 enquanto as marcas usavam a escala de 940×508. Por isso o anel não marcava nada e a legenda caía sobre a pintura.
   - Corrigido o tamanho e refeitas as marcas em `mapa_rota.gd`:
     - anel no castelo pintado;
     - rota em tinta vermelha com halo claro, do templo até o portão do castelo, e pontilhado até o Olimpo;
     - rótulos em faixas de pergaminho com borda (FORTALEZA DE ARES e PRÓXIMO DESTINO abaixo da rota);
     - legenda numa cártula na parte livre do pergaminho, em Cinzel: "A estrada para o Olimpo passa pela fortaleza de Ares."
4. **Antecâmara:**
   - A parede 3D (`portao_ares_3d`, modelo "antecamara") ficava colada sobre o corredor pintado, com outra textura e outra luz.
   - Agora tudo é pintura (ComfyUI `v12_cenarios.json`):
     - fundo `antecamara_fundo_v12.png` (s23: o mesmo corredor, com o vão aberto e iluminado e a seteira vazia; um buraco escuro no pé da parede foi coberto com pedras vizinhas);
     - grade `antecamara_grade_v12.png` (s61, chave verde);
     - engrenagem `antecamara_engrenagem_v12.png` (s23, chave verde).
   - Camadas em `ferramentas/cenarios/antecamara_v12_camadas.py`.
   - `scripts/grade_antecamara.gd`, com a mesma interface (`abrir`, `estado`, `passagem_livre`, `aberto`):
     - a grade sobe recortada pelo vão (x 1062–1242, y 265–592);
     - a engrenagem gira dentro da seteira;
     - a sala de trás acende.
   - `GRADE_X` 1056, `GRADE_CENTRO` 1152, `MEC` (902, 448). A Bênção sai a pés − 95 = 479: o alvo foi ajustado para essa altura (no primeiro ajuste, em 420, o robô de teste não acertava).
5. **Arquivos:**
   - A mesa pintada tinha a altura do herói.
   - Fundo `arquivos_fundo_v12.png` (s61, a mesma sala sem a mesa) e mesa `arquivos_mesa_v12.png` (s61, chave verde), postas pela `sala_arquivos.gd` com o tampo a 86 px do chão (herói ~150 px), centrada no registro.
   - O brilho do registro fica sobre o livro.
   - Camadas em `ferramentas/cenarios/arquivos_v12_camadas.py`.
- **ComfyUI:** 10 pedidos (seeds 23/61). Escolhidos:
  - antecâmara aberta s23 (s61 mudou a porta);
  - grade s61;
  - engrenagem s23 (6 raios, como a original);
  - Arquivos sem mesa s61 (s23 manteve a mesa);
  - mesa s61 (com a treliça da original).
- **Capturas na câmera do jogo:** `testes/captura_santuario.gd` e `testes/captura_antecamara.gd`. Prancha antes/depois em `_revisao/v12/v12_antes_depois.jpg`.
- **Regressão completa:** as 181 entradas PASSAM, inclusive partida/percurso de Ares por teclas (a Bênção na recuperação aciona a engrenagem na 1ª tentativa) e as narrativas de Afrodite e Ares.
- Pendentes: aprovação do Pedro; depois `main`, build e ZIP v12.

## v13: enquadramentos e atril de Hades (30/11, branch `correcoes-visuais-v12`; aguardando aprovação)
- **Varredura de enquadramentos** (`testes/captura_enquadramentos.gd`, saída em `_revisao/v13_enquadramentos/antes|depois`): prólogo (moldura, páginas 0 e 3), Arquivos (estandarte e registro), menu de dificuldade, controles, os 5 painéis de vitória, pausa e epílogo (escolha, confirmação, carga, cartela). Só o destaque dos Arquivos estourava: o painel passou para moldura 4:3 (raiz 480×446 em (760,30), imagem 464×348 com `expand_mode` definido antes de `size`, legenda 448×76). Estandarte inteiro e legenda dentro da moldura. Os quadros 1–2 do exame de Hades e as legendas cabem.
- **Atril de Hades**: o desenho procedural virou sprite `assets/cenario/hades/atril_v13.png` (ComfyUI `v13b_atril_verde`, recorte por `ferramentas/cenarios/atril_v13_camadas.py`): base de basalto apoiada no piso, ferragens de bronze, tampo inclinado com o registro aberto e a folha de bronze deitada sobre o papel. Altura 118 px (herói ≈150), em `ATRIL_X` com sombra de contato elíptica.
  - Na luta fica frio e apagado (`modulate` 0.55/0.6/0.68) para não disputar com os avisos do machado e das correntes; na rendição sobe ao normal em 0,8 s e a folha ganha brilho pulsante sobre o registro (`FOLHA_PX`). O aviso da tecla configurada aparece acima do atril ao se aproximar.
  - Quadro 0 do exame: close `atril_close_folha.jpg` (ComfyUI `v13_close_folha_s43`) com a folha sobre o registro; quadros 1 (registro da mãe, sem nome) e 2 (cinco selos) mantidos.
- **Testes**: `hades desfecho` (9 casos, incluindo exame remapeado → prompt "(F)" e E não examina; ataque antes do exame → 0 golpes; golpe exige novo toque) passaram; lote ruínas/abismo idem.
- **Revisão**: `_revisao/v13_atril/antes_depois_v13.jpg`, `zoom_*`, `clip_rendicao_atril_registros.mp4` (11,4 s: rendição → atril em destaque → abertura dos registros).
- **Tripo**: vistas isoladas prontas (`v13b_atril_34/frente/lado`); nenhuma geração feita — aguardando aprovação do custo.

## v14: entrada do herói, confirmação do epílogo, Margens do Estige e fala de Cronos (01/12, branch `revisao-v14` a partir de `4bd89d3`; aguardando aprovação)
### 1. Entrada e retorno do herói
- **Causa:** as cenas punham a origem do herói (base da colisão) 52 px acima do piso (`y_chao − 54`; o piso de colisão fica em `y_chao − 2`) e deixavam a gravidade baixar. No 1º diálogo do Santuário a física fica desligada, então ele ficava suspenso e com o quadro de salto (`is_on_floor()` falso) até o controle voltar.
- **Correção** (`jogador_referencia.gd`): `assentar()` desce o herói até o piso com `test_move` da própria colisão (até 160 px, só em superfície com normal para cima). Depois faz um `move_and_slide` de 1 px para `is_on_floor()` valer mesmo com a física desligada.
  - Roda no `_ready` e de novo adiado, antes do 1º quadro, para cenas que montam o piso ou movem o herói depois do `add_child`. Leva junto o ponto de retorno se ele era o ponto de entrada. Também roda em `reaparecer()`.
  - Referência: a linha dos pés do sprite fica 1,9 px abaixo da base da colisão (medida no alfa dos quadros parado/andar das três formas). A sola encosta no piso.
  - Em rampa (escadaria do Olimpo), `_pes_no_piso` baixa o `Visual` até a superfície sob o centro (a caixa apoia numa quina e o centro ficava 15,9 px acima).
- **Retornos por cena:** Subida (queda e vão), Travessia (água) e Fundações (queda) chamam `assentar()` depois de reposicionar.
- **Subida intencional preservada:** nas Fundações, a entrada pela corrente (`entrada_pendente == "elevador"`) desliga o assentamento e o herói sobe da água como antes.
- **Auditoria** (`testes/auditoria_entradas.gd`, 16 cenas × entrada pela transição / Continuar / retorno por queda):
  - **Antes:** queda inicial de 52 px em 14 cenas (62 px no Jardim). No Santuário, 54 px parado com a física desligada. Na Subida, 22 px de queda e 15,9 px de folga em rampa. Somando a linha dos pés do sprite, os mesmos 54–64 px da auditoria do Pedro.
  - **Depois:** 0,0 px nas 48 combinações. A exceção é a subida das Fundações, que fica como antes (sai de baixo da plataforma).
- **Regressão:** `testes/teste_pes_santuario.gd` mede, do 1º quadro ao fim da conversa inicial e com a física pausada (378 quadros), a base da colisão (0,1 px) e a linha dos pés do sprite (−1,9 px) contra o piso.
  - Mais 4 casos da auditoria entraram no runner.
- **Comparativo:** `_revisao/v14/comparativo_pes_afrodite.jpg`.
- **Ajuste de teste:** `teste_travessia.gd` teletransportava o herói em x contando com a queda inicial. Agora põe acima da plataforma e assenta. Os tempos do aviso PULE! ficaram iguais aos de antes (andando 1,20 s / 0,57 s).
### 2. Confirmação do epílogo
- **Painel** (`historia.gd`): 640×260, em (320,236), acima do nome de quem fala. O texto e os botões ficam dentro da área útil da moldura (`painel.png`: 48 px nas laterais, 44 em cima e embaixo). Texto em (64,60) 512×72, centralizado; botões 216×54 em y 150.
- **Foco:** ← e → alternam só entre Entregar e Voltar; ↑ e ↓ não saem do painel. O botão sem foco escurece. O foco inicial continua em Voltar.
- **Conferido só por teclado** em 1280×720 e 1024×768 (4:3, com faixas) com `testes/captura_conf_epilogo.gd`: Enter abre, ← Entregar, → Voltar, Esc volta à escolha. Comparativo em `_revisao/v14/comparativo_confirmacao_epilogo.jpg`.
### 3. Margens do Estige
- **ComfyUI** (`prompts/v14_estige.json`, `v14_estige_pecas.json`, `v14_estige_pecas2.json`):
  - conceitos do poste e da alavanca (três estados);
  - mockup na câmera do jogo (ref. `ascensao_estige_cais.png` = cenário limpo da captura);
  - peças em chave verde (`ferramentas/cenarios/estige_v14_camadas.py`);
  - vistas para o Tripo.
- **Poste** (`corrente_estige.gd`): sprite `estige_poste_v14.png` com sapata de pedra assentada no cais (canto da frente 4 px abaixo da linha), cinta de ferro rebitada e argola.
  - A argola fica em `(POSTE_X − 22, y_chao − 95)`, a altura em que a corrente prende. O poste tem ~153 px de altura (herói ~150) e sombra de contato.
  - A corrente intacta agora é de ferro escuro, com veio verde por dentro e elos ovais alternados. Ela passa por cima da argola.
  - Depois da ruptura, `estige_poste_elos_v14.png` mostra a argola com os elos restantes pendurados.
- **Alavanca** (`rota_lateral.gd`): pedestal `estige_alavanca_base_v14.png` (74 px) e haste `estige_alavanca_haste_v14.png` (70 px), que gira no olho do pé, encaixada no cubo de bronze. `estado_alavanca()`:
  - **bloqueada:** barra de ferro rebitada atravessada no cubo, glifo vermelho, cristal apagado;
  - **disponível:** glifo e cristal verdes pulsando;
  - **acionada:** glifo frio, luz escorrendo pelas rachaduras do cais.
- **Sincronia:** `puxar()` desce a haste em 4 dentes de catraca, um por ruína. A cada dente: estalo, a luz corre da base até a ruína e ela começa a subir. A haste só chega ao fim quando a última ruína emerge. `catraca` registra o ângulo em cada emersão.
- **Ritmo, prévia** (`corrente_estige.gd`, `variacao`, **desligada até a aprovação**; só Médio e Difícil): o 1º bloqueio continua sendo o ensino.
  - Depois do 1º acerto, o aviso vem retido: anel âmbar com anel-alvo parado. Ele fecha até a metade, segura 0,7 s e fecha de novo. Um 2º sinal sonoro marca a retomada, 0,55 s antes do golpe.
  - O sinal aparece 1,8 s antes do golpe (o normal é 1,1 s). O escudo dura 0,9 s, então quem ergue no tempo de sempre fica sem cobertura no golpe atrasado.
  - Dica depois de 2 erros, própria para o retido.
  - `testes/teste_ritmo_estige.gd`: quem lê o âmbar faz 3/3 sem erro (Médio e Difícil, escudo sempre pronto no aviso seguinte); quem segue o hábito faz 1 acerto e 6 erros.
- **Revisão:**
  - `_revisao/v14/estige_antes/`, `estige_depois/`, `estige_zoom_antes_depois.jpg`
  - `clip_corrente_ate_ruinas.mp4` (3º bloqueio → ruptura → alavanca → ruínas; corte no meio enquanto as almas caem)
  - `clip_ritmo_variado_previa.mp4`, `ritmo/retido_segura.png`
  - `tripo_vistas_estige.jpg`
- **Tripo:** nenhuma geração. As vistas estão prontas e aguardam aprovação do custo (~30 créditos por modelo, a confirmar na tela antes de clicar).
### 4. Fala de Cronos
- `historia.gd`: "— Eu precisava de alguém que carregasse o fragmento que deixei nos seus antepassados. Alguém capaz de trazer as cinco chaves até aqui. Separadas, as essências me prendem; reunidas em você, invertem os selos." São 3 linhas e cabem na caixa.
- Pista nos registros de Hades (quadro 1 do exame), em tinta mais clara: `À margem: "herança antiga — um fragmento que não é deles."`. O nome de Cronos continua só no epílogo. Captura: `_revisao/v14/cronos_pista_e_fala.jpg`.
### Validação
- **Regressão completa:** 188 casos (181 + 7 novos), todos passando.
  - O único tropeço foi `travessia aviso andando`, um artefato do próprio teste (ajustado acima).
  - Os lotes do Estige foram repetidos depois da troca das artes.
- **Partida sem assistência nos trechos alterados**, só por teclas e sem invulnerabilidade:
  - Estige completo (3 bloqueios, almas com escudo e contra-ataque, alavanca, rota até o trono) no Médio e no Difícil (`DIF=1|2 teste_estige_trono.gd completo`): vida 3→3;
  - conversa inicial do Santuário;
  - exame dos registros com a tecla remapeada;
  - confirmação do epílogo pelo teclado.
- **Dois finais e Rever o final:** `zeus desfecho romper/entregar 30/60 fps`, `carga cancelada e confirmação desfeita`, `retomada no epílogo` e `Esc nas falas`. Em todos o menu final mostra "Rever o final" e a reprodução refaz o ramo salvo.

## v14b: Estige assentado, Salão Cedido, ataques novos de Zeus e continuidade do herói (01/12, branch `revisao-v14` a partir de `aec1812`; aguardando aprovação)
Os "dois anexos" citados no pedido não chegaram. Usei como referência as capturas do próprio jogo e as ilustrações da história.
### 1. Estige: poste e alavanca assentados (sprites mantidos)
- **Poste** (`corrente_estige.gd`): a sapata apoia no cais pelo centro do losango de apoio (medido no sprite: cantos laterais e canto da frente), 4 px à frente da linha dos pés do herói. Fica com 60 px de meia-largura.
  - A argola passa a ser calculada do sprite (`argola_tela`) e a corrente sai dela.
  - A sombra deixou de ser uma elipse solta. `sombra_apoio()` desenha a oclusão colada às arestas de apoio, mais uma sombra curta projetada para a direita e para baixo (luz do alto à esquerda).
  - Vale para a corrente inteira e para a rompida.
- **Alavanca** (`rota_lateral.gd`): mesmo critério (`BASE_APOIO`, `BASE_MEIA`, `PROF`), com a mesma sombra. Conferida travada, disponível e acionada.
- Comparativo: `_revisao/v14b/estige_assentar_comparativo.jpg`.
### 2. Salão Cedido
- **ComfyUI** `v14_salao_cedido_s17` (refs: arena limpa + `e6_poco`). `ferramentas/cenarios/salao_cedido_camadas.py` gera duas camadas alinhadas à pintura:
  - `salao_poco.png`: o poço da ilustração levado ao círculo pintado do jogo (centro 640,515; raios 297×52) por escala, com alfa em elipse e borda suave. O círculo dourado parte junto com o mármore, com placas caindo em perspectiva, borda interna em sombra e correntes em profundidade.
  - `salao_pilares_apagados.png`: as quatro faixas de luz apagadas pela forma das colunas (alfa do próprio `area10_L2_meio`).
- **narrativa_zeus.gd:**
  - Os pilares apagam um a um, atrás dos personagens. Saíram os retângulos violeta que ficavam por cima de tudo.
  - O poço pintado cresce do centro conforme `_poco`, e as rachaduras procedurais somem dentro dele.
  - No ponto de descida fica uma brasa respirando devagar.
  - `ambiente_trono_zeus.gd` ganhou `apagado`: os raios dourados da vitória e o halo do trono apagam junto com os pilares (antes ficavam faixas claras sobre o céu).
- **Barra de Zeus:** `hud.ocultar_chefe()` desbota a barra no início do preço e a mantém oculta na retomada por Continuar.
  - `teste_zeus_narrativa.gd` passou a registrar a barra na fenda e na retomada.
  - O runner exige `barra de Zeus na fenda=false` e `na retomada=false`.
- **Revisão:** `_revisao/v14b/salao_comparativo.jpg`, `clip_salao_cedido.mp4`.
### 3. Zeus: varrida e descarga (`chefe.gd`, `chefe_zeus.tscn`)
- **Varrida** (perto, ≤140 px): os ombros giram para trás (rotação maior e quadros 0–10 de `atacar`) e o arco do cajado aparece de trás da cabeça até o chão à frente, com ponta de seta e o alcance marcado no chão.
  - O golpe varre o arco com um passo curto (110 px/s).
  - A área vai do chão ao alto da cabeça: não dá para pular, é recuar.
  - Tempos 1,0 / 0,22 / 1,3 s.
  - De perto, Zeus firma o pé em vez de recuar.
- **Descarga** (média distância, ≤430 px): a ponta do cajado carrega na pose apontada (`raio_golpe`) e uma faixa baixa (32–80 px do chão) vai da ponta até a borda, com setas no sentido do disparo e chevrons de pulo por cima.
  - A direção fica fixada no começo do aviso.
  - O raio desce da ponta e corre rente ao chão; pular resolve, já que o pulo sobe 136 px.
  - Tempos 1,05 / 0,3 / 1,5 s.
- **Variação por distância:**
  - perto → varrida;
  - média distância → alterna descarga e raio;
  - longe → raio.
  - Raio vertical e raio duplo preservados.
  - Toda investida ou sequência termina na abertura (pose fria e inclinada, marcador de abertura).
  - O Difícil encurta como os outros ataques (`_fator_tempo`).
- **Testes:**
  - `testes/teste_zeus_combate.gd`: do início à rendição só por teclas, sem invulnerabilidade e sem dano aplicado pelo teste. Médio e Difícil, 30 e 60 fps: 0 golpes sofridos, varrida, descarga, raio e raio duplo presentes.
  - Controle: quem não pula leva a descarga.
  - `teste_zeus_ciclo` e `teste_zeus_duplo` isolam o raio (`ataque_perto`/`ataque_medio` vazios), porque testam o raio e o raio duplo.
- **Revisão:** `_revisao/v14b/zeus_ataques_prancha.jpg`, `zeus_faixa_descarga.png`, `clip_zeus_descarga_varrida_raio.mp4`.
### 4. Continuidade do herói no epílogo
- **Referências:** rosto, cabelo e proporções de `a1_oficina` e `a4_ruinas`. Roupa e arma da forma usada contra Zeus (Poseidon): túnica marrom-escura esfarrapada, ombreira-caveira, braçadeira, caneleira-barbatana, espada da maré, cinco marcas.
- **Imagens novas** (as originais ficam no projeto):
  - `e3_romper_v14.jpg` (prioridade: a figura feminina de cabelo longo virou o herói, com a ombreira e a espada caindo, e as marcas se partindo);
  - `e2_cronos_v14.jpg` (sem barba, roupa e espada do jogo);
  - `e4_reconstruir_v14.jpg` (perda dos poderes: túnica simples, sem armadura nem espada, cinco cicatrizes no antebraço, mesmo rosto);
  - `e5_entregar_v14.jpg` (refeita com o herói mais alto, porque a caixa de texto cobria o herói ajoelhado).
- `e1_queda` não é usada pela história; a versão gerada ficou só na revisão.
- **Revisão:** `_revisao/v14b/epilogo_continuidade_comparativo.jpg` (na moldura real), `clip_epilogo_romper.mp4`.
### Validação
- Regressão completa: 191 casos passando (188 + 3 do combate de Zeus). Os lotes de Zeus foram repetidos depois das expectativas novas da barra.

## v14c: fechamento da revisão (01/12, branch `revisao-v14` a partir de `3c0798c`; aguardando aprovação)
### Alterações
- **Entregar** (`e5_entregar_v14.jpg`): o pano vinho e ferrugem do herói (faixa e saiote) virou o marrom-escuro da túnica da forma jogável. A recolorização é feita só da cintura para baixo, fora das mãos e só nos tons de pano (`ferramentas/cenarios/e5_roupa_marrom.py`), e mantém o enquadramento com o herói acima da caixa de texto.
  - Tentei antes uma edição no ComfyUI (`prompts/v14_e5_roupa.json`), descartada: o modelo vestiu o gigante e deixou o herói como estava.
  - Antes e depois: `_revisao/v14c/e5_cor_antes_depois.jpg`.
- **Varrida no Difícil:** o aviso não encurta abaixo de 0,85 s (`VARRIDA_AVISO_MIN` em `chefe.gd`). O motivo é a conta de tempo: recuar 130 px leva cerca de 0,5 s, e com os 0,7 s do fator de dificuldade sobrava uma folga de 0,02 s depois de 0,2 s de reação. Médio sem mudança (1,0 s).
### Verificações: o que foi humano e o que foi automatizado
- **Partida humana:** **nenhuma nesta rodada.** O agente não joga como pessoa (só controla o jogo por scripts) e não usa a tela do Pedro. A partida humana da luta de Zeus no Médio fica com o Pedro, com a ficha abaixo.
- **Automatizado, luta de Zeus** (`teste_zeus_combate.gd`, só teclas, sem invulnerabilidade, sem dano aplicado pelo teste):
  - **Difícil, 30 e 60 fps:** rendição em 41,4 s, 0 golpes sofridos. Na mesma luta: descarga 4, varrida 7, raio 4, raios duplos 2. A guarda só abre depois do 2º raio (`teste_zeus_duplo`: "entre os dois=false").
  - **Médio:** rendição em 34,5 s, 0 golpes sofridos.
  - **Reação mais lenta (`REACAO`):**
    - Médio a 0,35 e 0,45 s: sem golpes.
    - Difícil a 0,3 s: só o 2º raio do raio duplo acerta (1 golpe).
    - Difícil a 0,35 s: o 2º raio acerta 2 vezes e o herói cai.
    - Esse aviso de 0,6 s do raio duplo é anterior a esta rodada e ficou como estava (pedido: preservar o raio duplo).
  - **Controle:** quem não pula leva a descarga.
- **Estige, automatizado (captura):** o contato do poste e da alavanca com o cais foi conferido na câmera normal, em 1:1. Corrente inteira e rompida; alavanca travada, disponível e acionada. `_revisao/v14c/estige_contato_camera_normal.png`.
- **Salão Cedido, automatizado:**
  - O poço aberto fica no centro do círculo, com a brasa no ponto de descida e o objetivo "Desça pela fenda no círculo". A queda acontece ao entrar na fenda (`teste_zeus_narrativa`).
  - Barra de Zeus oculta no painel, na fenda e na retomada por Continuar (`captura_salao.gd` e as expectativas do runner).
- **Finais e Rever o final, automatizado:** `zeus desfecho romper/entregar 30/60 fps`, `carga cancelada e confirmação desfeita`, `Esc nas falas`, `retomada no epílogo` e `5ª essência concedida uma vez`. Em todos, menu final com "Rever o final" e o ramo salvo reproduzido.
- **Regressão completa, automatizado:** 191 de 191 passando, depois de todas as mudanças desta rodada.
- Estige com os sprites atuais e ritmo variado desligado (`variacao = false`), sem mudança.
### Ficha da partida humana (Zeus, Médio, sem explicar os golpes antes)
Novo jogo no Médio a partir de um save na área 09 (ou Continuar até a arena de Zeus), jogar até a rendição e anotar sem ajudar:
1. Na varrida (de perto), a pessoa recuou para fora do arco já na primeira vez? Quantas varridas levou até entender?
2. Na descarga (faixa baixa com setas e chevrons), pulou por cima? Ou tentou fugir para trás?
3. No raio duplo (depois da metade da vida), esperou o 2º raio antes de contra-atacar? Ou foi atingido indo atacar entre os dois?
4. Quantos golpes levou e em qual ataque. Precisou de mais de uma tentativa?
5. Comentário livre sobre o que não ficou claro.

## Integração da `revisao-v14` ao `main` (01/12; aprovada por Pedro a partir de `d6970d6`)
- **Partida humana de Zeus no Médio:** a aprovação não trouxe as anotações da partida, então o resultado **ainda não foi registrado**. Ficha em "v14c › Ficha da partida humana". As respostas entram aqui quando o Pedro enviar. Até lá, a luta de Zeus está validada só pelos testes automatizados.
- **Testes automatizados:** 191 de 191 passando (`ferramentas/rodar_testes.py`, em lotes), rodados depois de todas as mudanças da v14c.
- **Sem mudança:** os tempos de Zeus (varrida 1,0/0,22/1,3 s com aviso mínimo de 0,85 s no Difícil; descarga 1,05/0,3/1,5 s; raio e raio duplo como antes) e o ritmo do Estige (variação desligada).
- O fast-forward do `main` leva os commits v12, v13, v14, v14b, v14c e este registro. Os dois `.uid` (`medir_audio_afrodite`, `teste_portal_santuario`) continuam fora.
- Push e ZIP aguardam aprovação separada.

## Entrega v14 (01/12; builds de `5612f0a`, o `main` aprovado)
- **Commit usado nas duas builds:** `5612f0a5fe907e46eedb8ee4caa5a80a4da54e48`.
  - Exportadas com a Godot 4.7.2 (templates 4.7.2.stable) a partir de uma cópia local do `Projeto` desse commit; exportar direto da pasta montada passava de 170 s.
  - Depois do commit só este registro mudou.
- **`Entrega/AscensaoAoOlimpo_Windows_v14.zip`** (228 319 881 bytes):
  - sha256 `5535925523d9c9a6811b2a404bc50780408062de165770c386d3d3b0df813322`.
  - `AscensaoAoOlimpo_Windows/AscensaoAoOlimpo.exe`: sha256 `a4038a0e8cfaaebf51998ab43b94c745c2e556a42714c790790d0daf655c5324`.
  - `LEIA-ME.txt` com a seção "VERSÃO 14" (CRLF).
- **`Entrega/AscensaoAoOlimpo_Linux_v14.zip`** (218 660 182 bytes):
  - sha256 `da424e91e74991c29bb776c1c7a6f649e789961a39c2eb6e622112767bd10ea3`.
  - `AscensaoAoOlimpo_Linux/AscensaoAoOlimpo.x86_64`: sha256 `6f35f81d040dd82096a4d35a54f3e8e818aecbcaa2945b850492deee561b4ea9`.
  - Traz também `criar_atalho.sh`, `icone.png` e `LEIA-ME.txt` com a seção "VERSÃO 14".
- **Conferência depois de extrair**, em pastas novas, a partir das cópias em `Entrega`:
  - **SHA-256:** os executáveis extraídos são iguais aos exportados.
  - **Linux, nativo:**
    - `AscensaoAoOlimpo.x86_64` extraído com permissão de execução (`-rwxr-xr-x`, também o `criar_atalho.sh`).
    - Rodou direto, com dados isolados (`XDG_DATA_HOME`) e o save antigo `save_zeus.json` de 24/11. Abriu no menu, com "Continuar" ativo, e saiu com código 0.
    - Áudio gravado da execução nativa: média −24,0 dB, pico −7,5 dB.
  - **Linux e Windows, pacote embutido:** cada um rodado com o binário do editor e `--main-pack` (o template de release ignora `-s`), script `_revisao/entrega_v14/teste_build.gd`. Nos dois:
    - foco em Continuar e música do menu tocando;
    - Continuar com o save de 24/11 → `area09_zeus.tscn`;
    - controles pelo teclado: D andou 188 px, Espaço pulou 125 px, J atacou, Esc abriu a pausa;
    - áudio gravado: média −22,0 dB; pico −3,6 dB no Linux e −1,1 dB no Windows.
  - **Windows, nativo:** pendente na época; em 01/12 o Pedro jogou a v14 no Windows e confirmou que funcionava (ver "Rodada final"). A VM não executa `.exe`, e o agente não usa a tela do Pedro. Falta abrir o `.exe` extraído no Windows e conferir abertura, som, controles e Continuar com um save anterior.
  - Prancha: `_revisao/entrega_v14/abertura_v14.jpg`.
- **Pacotes anteriores preservados:** ZIPs v1–v11 e as pastas `AscensaoAoOlimpo_Windows/` e `AscensaoAoOlimpo_Linux/` intactos. Os SHA-256 dos ZIPs v11 conferem com o registro da v11.
- **Push:** não feito. Pela regra desta entrega, o push só acontece depois que as duas builds passarem, e o teste nativo do Windows está pendente.


## Publicação no GitHub (01/12, branch `publicacao-github` a partir de `main` = `33a520d`; aguardando aprovação antes do `main`, do push e de trocar ZIPs)

### Limpeza aprovada pelo Pedro (um commit por grupo)

| Grupo | Commit | O que mudou |
|---|---|---|
| A | `71f1adc` | Remove a arte 2D sem uso: objetos antigos da Afrodite (portal, ponto de controle, espelho, receptores), `hades/lateral_plat_0..2`, `plataformas/piso_centro`, `fundos/jardim_composto.jpg` e `shaders/portal_interior.gdshader`. A textura `espelho_galeria_…_v009_basecolor.jpg` **ficou**: o importador glTF a extrai (`embedded_image_handling=1`) e o material do espelho a usa. A auditoria a tinha marcado como sem uso por engano |
| B | `dc3bead` | 16 imagens que o jogo não carrega, mas que as ferramentas leem, foram para `producao/originais/assets/<mesmo caminho>`, fora de `Projeto/` (o Godot não importa nem exporta). `hades_trono_v002.py`, `entrada_ares_v002.py` e `jardim_objetos_v004.py` leem e gravam lá |
| C | `5af4514` | Remove `characters/poseidon` e `poseidon_reforma` (~28 MB). `chefe.gd` carrega sempre `poseidon_reforma2` e não lê mais `REFORMA_TRIDENTE`. Nenhum teste usava a variável |
| D | `a102405` | Remove `characters/*/COMPLETE` e `visual.tscn` (saídas do `pack_godot.py`). Os `manifest.json` ficam |
| E | `c97d25b` | Remove `Projeto/--verbose/`, dois `.uid` e três `.import` órfãos |
| G | `3f44dd6` | `abrir_editor.bat` e `jogar.bat` procuram `GODOT`, depois o `PATH`, depois o caminho antigo. `requirements.txt` (UTF-16) vira `ferramentas/requirements.txt` em UTF-8, com Pillow, numpy e fake-bpy-module. Os `.bat` não foram executados no Windows nesta rodada |
| H | `69f4b8e` | Rastreia os 16 `.gd.uid` dos testes e capturas que estavam fora do Git |
| I | `a3b4551`, `fa37d26` | `.gitignore`: `/_revisao/`, `/exportacao/`, `*.log`, `*.tmp`. Presets: o `exclude_filter` exclui `entrada_ceu.png` e `interface/botao.png` (só testes); o `include_filter` inclui `assets/fontes/OFL_*.txt` (a licença acompanha a fonte); o destino passa a ser `../exportacao/<sistema>/` |
| — | `0ba76e3` | Ferramentas com os destinos do Drive reorganizado (`personagens.sh`, `sprites/README.md`, `processar_camadas.py`) |

### Validação numa cópia limpa

O repositório foi clonado (`git clone --branch publicacao-github`) num disco local e a importação foi feita do zero.

- **Importação:** `--headless --import` levou 1 min 42 s, sem erros.
- **Regressão:** 191/191 PASSAM, em 5 lotes (0–8, 8–50, 50–110, 110–150, 150–191), com `XDG_DATA_HOME` isolado.
- **Exports da cópia limpa** (já com as licenças OFL):

  | Sistema | Tamanho | Diferença para a v14 | SHA-256 |
  |---|---|---|---|
  | Linux | 236 167 856 bytes | −30 MB | `89c0e34a…` |
  | Windows | 271 946 112 bytes | −30 MB | `01976434…` |

  São builds de validação, não substituem os ZIPs. Os hashes completos estão em `_revisao/publicacao/validacao/sha256_export_limpo.txt`.
- **Conteúdo do pacote:** listado com `listar_pck.gd` (`--main-pack`). As listas do Windows e do Linux são iguais, com 4 762 entradas.
  - Todos os arquivos rastreados de `Projeto/` estão no pacote (direto ou como `.import`/`.remap`), menos `testes/` e os dois assets só de teste. `project.godot` vira `project.binary`.
  - Nada de `res://testes`, de `producao`, de `characters/poseidon/`, de `poseidon_reforma/` ou de `objetos/`.
  - As licenças OFL estão incluídas.
- **Build Linux da cópia limpa** (binário do editor + `--main-pack`, script `teste_publicacao.gd`, cada caso com seu save isolado):

  | Caso | Resultado |
  |---|---|
  | Novo jogo | Dificuldade Médio → abertura (a1, a2, a3, a4) → Jardim com o herói (`dificuldade=1`) |
  | Save antigo concluído sem `ramo_final` | Menu "Rever o final" → a escolha volta → Romper (carga segurando K) → e3_romper_v14, e4_reconstruir_v14 → menu "Rever o final", com a folha do desfecho; salvo `[true, romper]` |
  | Save parado na escolha (`ramo_final=""`) | Continuar → Entregar com confirmação → e5_entregar_v14 → menu "Rever o final"; salvo `[true, entregar]` |
  | Rever o final (`romper` e `entregar`) | Menu com `menu_<ramo>` ao fundo → páginas do desfecho certo → volta ao menu |
  | Continuar com o save antigo do Pedro (versão 1, sem dificuldade) | `teste_build.gd`, no Linux e no Windows (`--main-pack` no `.exe`): foco em Continuar, música do menu, Jardim, andou 224 px, pulou 116 px, atacou, pausa |

- **Arquivos:** capturas, logs, scripts e folha de contato em `_revisao/publicacao/validacao/`, com cópia no Drive em `08_validacao/publicacao_github/`.

### Drive reorganizado (aprovado à parte pelo Pedro)

- **`aprovado/` em cada pasta:** cópia exata, conferida por MD5 arquivo a arquivo (2 772 arquivos, 0 diferenças), do que está no jogo:
  - `02_personagens/fase_04_poseidon/aprovado/sprites_poseidon_reforma2`;
  - `03_cenarios/fase_0X_*/aprovado` (com a arte v12–v14), `03_cenarios/portais/aprovado/<deus>` (com as folhas) e `03_cenarios/modelos_3d/aprovado` (os 5 `.glb` + textura);
  - `04_interface/aprovado` (com as fontes);
  - `05_audio/aprovado/{musica,sfx}` (com os 10 SFX que faltavam);
  - `07_documentos/historia_ilustracoes/aprovado`.
- **`06_prontos_para_o_jogo`:** agora é a cópia inteira de `Projeto/assets`, sem `.import`, com um `LEIA-ME.txt`.
- **`08_validacao`:** ganhou `v12` (+ `antes`), `v13/{atril,enquadramentos}`, `v14/{v14,v14b,v14c,entrega}` e `publicacao_github`.
- **`09_entrega_v14/`:** cópias dos dois ZIPs (os SHA-256 conferem com o registro: Windows `5535…3322`, Linux `da42…0ea3`), `SHA256SUMS.txt`, `BUILD.txt` (commit `5612f0a`, Godot, verificação) e `LEIA-ME.txt`. O ZIP do Windows foi registrado com o nome atual, `AscensaoAoOlimpo_Windows_v14_(FINAL).zip`.
- **Arquivado** (movido, nada apagado): só o que estava no inventário.
  - `06_prontos_para_o_jogo` antigo foi para `_arquivo/06_prontos_ate_29-11`;
  - `02_personagens/_previas` foi para `02_personagens/_arquivo/`;
  - `03_cenarios/v004_estige_poseidon_zeus` e `v005_travessia_subida` foram para `03_cenarios/_arquivo/`.
- **Mantidos sem mover:**
  - as alternativas de áudio em `05_audio/global/*/v00N`, porque o `aprovado/` já separa o final;
  - as pastas `aprovados/` (pranchas até 29/11) de `03_cenarios/fase_02…05`, descritas no README.
- **`README_ORGANIZACAO.md`:** reescrito, com a regra `aprovado/` × versões × `_arquivo/` e um espaço para o link do Google Drive.
- **A conferir quando o Pedro enviar o link:** a cópia online do Drive.

### Documentação

- `README.md`: apresentação, premissa sem spoilers, capturas, controles, requisitos, como jogar no Windows e no Linux, como abrir o projeto, tabela de hashes, espaço para o link do Drive e créditos.
- `docs/ESTRUTURA.md`, `JOGO.md`, `SISTEMAS.md`, `TESTES.md`, `ARTE_E_ASSETS.md`, `ENTREGA_E_MANUTENCAO.md` e `APRESENTACAO.md` (roteiro de 5–7 min).
- `docs/imagens/` com 8 capturas: 6 da cópia limpa, em `--fixed-fps 30`, e 2 da build.

### Pendências

Revistas na rodada final (próxima seção):
- **Windows nativo:** confirmado pelo Pedro com a v14.
- **Ficha de Zeus no Médio:** retirada das pendências de publicação, a pedido do Pedro.
- **Link do Drive:** registrado.

Continuam valendo:
- integração ao `main`;
- push, só com aprovação do Pedro.


## Rodada final (01/12, branch `publicacao-github`; pedido do Pedro: "esta é a rodada final do trabalho")

- **Windows nativo:** o Pedro jogou a **v14 no Windows** e confirmou que funcionava. A pendência do Windows nativo da v14 está encerrada.
- **Ficha de Zeus no Médio:** retirada das pendências de publicação, a pedido do Pedro. A partida humana de Zeus no Médio não será registrada.
- **Equipe:** só os nomes, nesta ordem: Pedro Brassi Luccas, Aurelio Lacerda Sena Junior, Julia Alves da Rocha.
  - No `README.md`, a seção Equipe não tem funções.
  - A assistência de IA passou para os créditos.
- **Google Drive do projeto:** https://drive.google.com/drive/folders/1A40mxYQiW_i0_f7i8TISLlVQ_TdBiC_0 (no README, no `ENTREGA_E_MANUTENCAO.md` e no roteiro).
  - **Conferência em 01/12:** sem login, o link redireciona para o login do Google, ou seja, não está aberto a qualquer pessoa com o link.
  - Com a conta do Pedro, a pasta online mostra o estado de 25/11: sem `aprovado/`, sem `08_validacao/v12–v14`, sem `09_entrega_v14`/`10_entrega_final` e com o `README_ORGANIZACAO.md` antigo.
  - Permissão e envio dependem de aprovação do Pedro.
- **Pacotes finais:**
  - nomes: `Entrega/AscensaoAoOlimpo_Windows_final.zip` e `Entrega/AscensaoAoOlimpo_Linux_final.zip`, com uma cópia em `Drive/10_entrega_final/`;
  - origem: o commit "Finaliza documentação e entrega de Ascensão ao Olimpo";
  - os ZIPs anteriores foram preservados;
  - commit, SHA-256 e validação estão em `Drive/10_entrega_final/BUILD.txt` e `SHA256SUMS.txt`, porque os hashes só existem depois deste commit.
- **Roteiro da apresentação:** equipe só com nomes, versão final, link do Drive e o uso seguro dos saves de atalho (guardar o save próprio antes; eles abrem no Fácil).
- **Saves de atalho para a demonstração:** ficam em `docs/saves_demo/` e são `galeria.json`, `ares.json`, `zeus.json` e `zeus_trono.json`.
  - O roteiro anterior apontava `Projeto/testes/saves/jardim.json`, que o menu rejeita: o campo `fase` vale `"jardim"`, não `"jardim_espinheiro"`, e `_ler()` o recusa. Os saves de `testes/saves` continuam só para o runner.
