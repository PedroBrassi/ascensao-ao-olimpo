# README_AGENTS — como continuar este projeto com qualquer IA

> Leia este arquivo inteiro antes de mexer em qualquer coisa. Atualize-o ao fim de cada etapa.
> Última atualização: 23/11/2026 15h (Claude, sessão de automação).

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
| `Drive/06_prontos_para_o_jogo/personagens/<nome>/vNNN` | **Pacotes Godot prontos** (quadros, `personagem.tres`, `visual.tscn`, `sheet.png`, `preview.gif`, `COMPLETE`) |
| `Drive/03_cenarios/fase_01_afrodite` | Cenário de Afrodite (único pronto) |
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
3. **Pacote:** `python -I pack_godot.py render/<nome> Drive/06_prontos_para_o_jogo/personagens/<nome>/vNNN res://assets/characters/<nome> idle:parado,walk:andar,...`
4. **Validar** na Godot sem janela (carregar `personagem.tres` e `visual.tscn`).
Configuração de cada personagem: `ferramentas/sprites/personagens.sh <nome> [anims]` (renderiza e empacota direto no Drive). Veja também `docs/PROMPTS.md`.
5. Dicas: armas com o cabo inclinado dentro do arquivo (machado do Hades, tridente do Poseidon) → `--eixo pca --pivo <fração>` (detecta o cabo por PCA; empunhadura no centro real do cabo); o punho é o centro da malha da mão (vértices dos ossos da mão). Modelo virado de costas → `--yaw 0` (Poseidon); a predefinição "derrota" do Tripo não cai — usar **derrota_02**; aplicar predefinições uma por vez, esperando ~10 s; abrir a exportação noutra aba para não interromper um rig em andamento.

## 5. Ambiente
- O shell do agente é **Linux** (VM no notebook do Pedro); não roda .exe do Windows. Ferramentas instaladas em `$HOME/tools`: `Godot_v4.7.2-stable_linux.x86_64`, venv `bpyenv` (bpy 5.3 + pillow). Se sumirem: Godot do GitHub `godot-builds`, `bpy` via `uv` (Python 3.13). O site do Blender é bloqueado pelo proxy.
- Teste rápido do jogo: `Godot --headless --path Projeto --quit-after 300`. Importar sprites novos: `--headless --import` (pode precisar rodar 2× por causa do limite de 180 s).
- **Teste visual automatizado** (renderiza de verdade com Mesa/llvmpipe): `xvfb-run -a -s "-screen 0 1280x720x24" Godot --path Projeto --rendering-driver opengl3 --resolution 1280x720 -s res://testes/captura.gd -- <cena> <pasta> "quadro:acao,..."` (ações: direita, esquerda, soltar, pular, atacar, essencia, cap).
- `testes/vitrine.tscn`: todos os personagens animados + os 7 estágios do shader (teclas 1–7 trocam a animação) — serve de evidência de CG.
- Downloads do Tripo caem em `C:\Users\pedro\Downloads` (renomear e copiar para o Drive).
- Notebook: RTX 3070 8 GB, 32 GB RAM, Windows.

## 6. Estado atual (resumo — detalhes no documento de situação)
- **Feito:** projeto Godot com menu, pausa, encontro com Espinheiro, checkpoint, salvamento; **6 personagens em sprites com armas** (validados na Godot): protagonista v002 (7 anim.), Afrodite v001, Ares v001 (lança + escudo), Hades v001, Poseidon v002, Zeus v001 (5 anim. cada: parado, andar, atacar, dano, derrota). Prancha: `Drive/02_personagens/_previas/prancha_personagens.png`.
- **Etapa 07 (em andamento):** protagonista integrado ao jogo (`scripts/visual_personagem.gd`: parado/andar/correr/pular/atacar/dano/derrota; ~110 px, colisão 36×104); shader `shaders/essencia.gdshader` (contorno + marcas por fase, 0 mortal … 6 Cronos; `EstadoTeste.fase_essencia`; tecla E alterna na demo); 6 pacotes copiados para `Projeto/assets/characters`. Chefe genérico `scripts/chefe.gd` (ataques "corpo", "projetil", "raio"; aviso visível na preparação; animações do pacote) + `scripts/arena_chefe.gd` (arena montada por código: fundos, chão, paredes, jogador, chefe, barra de vida, tela de vitória/derrota; vitória → `EstadoTeste.fase_essencia = indice_essencia`). **Afrodite pronta**: `cenas/chefes/chefe_afrodite.tscn` (projétil rosa, 12 de vida); o trecho do Espinheiro leva ao santuário. Para criar Ares…Zeus basta uma cena igual com outro `chefe_config` e `fundos`. Falta: inimigo-base comum, fases 2–5, salvar a essência no arquivo.
- Teste de jogabilidade sem render (física em tempo real): `Godot --headless --path Projeto -s res://testes/captura.gd -- <cena> /tmp/x "10:direita,60:atacar,...,300:log"` (ação `log` imprime a vida de jogador e inimigos).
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
- `testes/captura.gd` ganhou a ação `cena` (imprime a cena atual) para testar o encadeamento.

## Interface e sensação de jogo (23/11)
- **Prazo do jogo adiado para 30/11/2026** (entrega acadêmica continua 03/12). Foco: deixar o jogo bom de jogar.
- `scripts/hud_jogo.gd` (HUD criada pela `arena_chefe.gd` e pelo `teste_afrodite.gd`): vida (rubis) e tentativas (folhas de bronze) no canto, objetivo temporário, barra do chefe embaixo com rastro de dano, contador de inimigos, dica de controles só na primeira vez da sessão, **pausa (Esc)** com objetivo, selos e controles, **reiniciar área** com confirmação (gasta tentativa), telas de resultado e animação do selo na absorção.
- `scripts/ui_estilo.gd` (`UiEstilo`): tema (Cinzel/Alegreya Sans, botões e painéis de mármore e ouro). Arte em `assets/interface/` (origem: `Drive/04_interface/global/hud_v001`).
- `scripts/efeitos.gd` (autoload **Efeitos**): `impacto(pos, cor, forte)` = pausa de impacto + tremor (Camera2D da cena) + faíscas.
- **Tentativas:** 3 por fase (`EstadoTeste.tentativas`, `fase_id`); cada cena tem `fase_id`, `inicio_fase` e `objetivo` exportados. `cena_atual` é salva → o menu "Continuar" volta à última área.
- Menu principal refeito (Olimpo ao fundo com deriva, título Cinzel, Créditos). `menu_inicial.gd -- --creditos` abre os créditos (para captura).
- `testes/captura.gd`: novas ações `esc`, `morrer`, `cena` (imprime cena e tentativas). Em `--headless`, a pausa de impacto conta tempo real: deixe intervalos maiores entre `morrer` e `botao`.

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
- **Validação:** `testes/captura.gd` ganhou `dir` (lado do visual × zona do golpe), `esquerda_so` e `estado` (save + botão Continuar). Capturas em `Drive/08_validacao/etapa1/`.

## Rodada de melhorias — Etapa 2 (23/11): abertura e encerramento
- **Ilustrações** em `assets/historia/` (ver docs/PROMPTS.md). **Abertura** (`cenas/historia/abertura.tscn`, `scripts/historia.gd`, modo `abertura`): 4 telas resumidas do prólogo de `Historia_Completa.pdf` (oficina, sonhos, ataque de Zeus, a voz e as essências). "Novo jogo" → abertura → Jardim. Espaço/J/Enter/clique avança (o 1º toque completa o texto), Esc pula.
- **Puzzle do espelho** (`scripts/espelho_luz.gd`, criado pelo `teste_afrodite.gd` em x=345): feixe de sol → espelho; **E** (ação `interagir`) gira o espelho entre 6 ângulos; no ângulo certo o reflexo acende o receptor sobre o portal. Sem punição, sem tentativa gasta. O portal só abre com **disco aceso + Espinheiro derrotado**. Estado salvo em `espelho_resolvido`. Arte: `assets/cenario/objetos/espelho_*.png`, `receptor_*.png` (do Drive, fase 01).
- **Tutorial do combate** (`teste_afrodite.gd: _tutorial_combate()`): dicas no alto da tela (`hud.dica(texto, dur, chave)`) no alerta, no aviso laranja ("pule ou recue"), na abertura ("Agora! Ataque com J…") e no primeiro contra-ataque certo; se apanhar no golpe, a dica explica o erro. Objetivo muda: espelho → Espinheiro → portal.
- **Epílogo** (`cenas/historia/epilogo.tscn`): vencer Zeus → epílogo (desfecho do PDF) com a **escolha final**: "Romper o vínculo" (final da história) ou "Entregar as essências" (final alternativo curto). Isso cumpre o "Uma escolha" do subtítulo do menu. Depois: menu com os créditos abertos ("Fim da jornada · obrigado por jogar"). "Rever o final" no menu reabre o epílogo; no epílogo, Esc leva direto à escolha (não a pula).
- Controles exibidos agora incluem **E interagir**. Atalho de essência do editor passou de E para **F9**.
- **Testes:** `testes/captura.gd` ganhou `interagir`, `espaco` e `x<num>` (teleporta o jogador). Use `--fixed-fps 60` para tempos estáveis (sem isso, headless roda rápido demais e a renderização lenta pula física). Capturas: `Drive/08_validacao/etapa2/`.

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
- **Robô de dificuldade:** `testes/bot_chefe.gd` joga lendo os avisos com tempo de reação configurável. `Godot --headless --fixed-fps 60 --path Projeto -s res://testes/bot_chefe.gd -- res://cenas/chefes/chefe_ares.tscn 0.25 150` (`BOTLOG=1` mostra as fases). Resultado final (reação 0,25 s): vence os 5 deuses; Ares é o único que ainda tira 2 de vida; com reação 0,4 s o robô perde para Ares e demora demais com Hades (ele não arrisca chegar perto).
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
- `testes/captura.gd`: ação `fases` (posição e fase de cada inimigo).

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
- **Robô** (`testes/bot_travessia.gd`): "atento" (espera a onda passar e pula as que vêm de frente) atravessa em ~3 s sem empurrões, com reação de 0,2 a 0,5 s; "ingênuo" (só corre) leva ~15 s, 8 empurrões e 4 quedas. Capturas em `Drive/08_validacao/prototipo_travessia/`.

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
- Testes: `testes/teste_controles.gd -- passo1` e depois `-- passo2` (redefinição, troca, ataque e pausa com teclas novas, persistência, restaurar). Capturas: `testes/captura_controles.gd` → `Drive/08_validacao/controles/`.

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
- **`scripts/raio_marcado.gd`:** entra/sai do grupo `raios_marcados`. **`scripts/subida_olimpo.gd`:** dica da demonstração com `fixa`. **`testes/captura.gd`:** ação `esc` também dispara a ação `pausa` (tecla configurável).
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
- **Testes:** `teste_poseidon_fluxo` (área 07 → portal → travessia → arena) e `teste_retomada_subida` OK. `testes/captura_area.gd` (captura de conferência). Prompts em `ferramentas/cenarios/prompts/estige_poseidon_v004.json` e `zeus_v004_ponte_frente.json`; brutos em `Drive/03_cenarios/v004_estige_poseidon_zeus/`.
- Estige refeito, praia de Poseidon e ponte de Zeus integrados ao `main` (24/11, aprovado pelo Pedro; fast-forward do branch `estige`). Executável v7: `Entrega/AscensaoAoOlimpo_Windows/` e `Entrega/AscensaoAoOlimpo_Windows_v7.zip` (LEIA-ME com notas da versão 7).
