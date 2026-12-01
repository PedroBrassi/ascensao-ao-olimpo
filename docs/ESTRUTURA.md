# Estrutura do projeto

## Pastas do repositório

| Pasta | O que tem | Vai para o jogo exportado? |
|---|---|---|
| `Projeto/` | Projeto Godot 4.7.2 (`project.godot`, cena inicial `res://cenas/menu_inicial.tscn`) | Sim, exceto `testes/` e dois assets só de teste |
| `Projeto/cenas/` | Cenas `.tscn`: menu, pausa, jogador, áreas, arenas de chefe e história | Sim |
| `Projeto/scripts/` | Todo o GDScript do jogo (cerca de 80 scripts) | Sim |
| `Projeto/shaders/` | Shaders de água, fogo, essência, céu, vidro do espelho, escada quebrada… | Sim |
| `Projeto/assets/` | `characters/` (sprites), `cenario/` (camadas por fase), `portais/`, `modelos/` (.glb), `historia/` (ilustrações), `interface/`, `audio/`, `fontes/` | Sim |
| `Projeto/testes/` | Testes automatizados, scripts de captura, robôs (`bots/`), saves de teste (`saves/`) | **Não** (`exclude_filter`) |
| `ferramentas/` | Produção: `sprites/` (Blender), `cenarios/` (ComfyUI, recortes, camadas, modelos procedurais), `audio/`, `rodar_testes.py` | Não |
| `producao/originais/` | Arte-fonte que as ferramentas leem: camadas antigas, originais dos epílogos | Não (fica fora de `Projeto/`) |
| `docs/` | Documentação; `docs/saves_demo/` tem os saves de atalho da apresentação | Não |
| `_testes/` | Os 11 protótipos incrementais (01 Patrulha do Espinheiro … 11 Menu e Pausa), cada um um projeto Godot independente | Não |

`_revisao/` (capturas de revisão) e `exportacao/` (saída dos exports) ficam só no disco e estão no `.gitignore`.

## Autoloads

| Nome | Script | Função |
|---|---|---|
| `EstadoTeste` | `scripts/estado_teste.gd` | Progresso, save, tentativas, essências, poder atual, dificuldade, final escolhido |
| `Efeitos` | `scripts/efeitos.gd` | Pausa de impacto, tremor de câmera, faíscas |
| `Audio` | `scripts/audio.gd` | Música por fase, efeitos, ambiente, volumes, saída limpa do jogo |

As classes globais (`class_name`) são `Controles` (teclas configuráveis), `UiEstilo` (tema de mármore e ouro) e `Halo`.

## Mapa das cenas, na ordem da campanha

| # | Cena | Script principal | Lugar |
|---|---|---|---|
| 0 | `cenas/menu_inicial.tscn` | `menu_inicial.gd` | Menu: Continuar / Rever o final, Novo jogo, Controles, Sair, volumes |
| 1 | `cenas/historia/abertura.tscn` | `historia.gd` (modo abertura) | Prólogo ilustrado (oficina, sonhos, ataque de Zeus, ruínas) |
| 2 | `cenas/teste_afrodite.tscn` | `teste_afrodite.gd`, `encontro.gd` | **Jardim dos Espelhos**: tutorial, espelho, Espinheiro Encantado |
| 3 | `cenas/areas/sala_espelhos.tscn` | `sala_espelhos.gd` | **Galeria dos Espelhos**: enigma de dois espelhos e ilusão de Afrodite |
| 4 | `cenas/chefes/chefe_afrodite.tscn` | `arena_chefe.gd`, `narrativa_afrodite.gd` | **Santuário de Afrodite** |
| 5 | `cenas/areas/area03_ares.tscn` | `arena_chefe.gd` (modo área) | **Portões de Ares**: muralha de fogo, vigia, espartanos |
| 6 | `cenas/areas/antecamara_ares.tscn` | `antecamara_ares.gd` | **Antecâmara**: engrenagem que ergue a grade |
| 7 | `cenas/chefes/chefe_ares.tscn` | `arena_chefe.gd`, `narrativa_ares.gd` | **Arena de Ares** |
| 8 | `cenas/areas/sala_arquivos.tscn` | `sala_arquivos.gd` | **Arquivos Militares**: estandarte e registro |
| 9 | `cenas/areas/area05_hades.tscn` | `corrente_estige.gd`, `rota_lateral.gd` | **Margens do Estige**: corrente, almas, alavanca, ruínas |
| 10 | `cenas/chefes/chefe_hades.tscn` | `arena_chefe.gd`, `narrativa_hades.gd` | **Trono de Hades** |
| 11 | `cenas/areas/area07_poseidon.tscn` | `arena_chefe.gd` | **Ruínas Alagadas** (praia) |
| 12 | `cenas/areas/travessia_poseidon.tscn` | `travessia.gd` | **Travessia**: plataformas e ondas |
| 13 | `cenas/chefes/chefe_poseidon.tscn` | `arena_chefe.gd`, `narrativa_poseidon.gd` | **Abismo de Atlântida** |
| 14 | `cenas/areas/fundacoes_olimpo.tscn` | `fundacoes_olimpo.gd` | **Fundações do Olimpo**: o elevador de corrente e o primeiro Salto da Maré |
| 15 | `cenas/areas/area09_zeus.tscn` | `arena_chefe.gd` | **Pontes do Olimpo**: guardiões |
| 16 | `cenas/areas/subida_olimpo.tscn` | `subida_olimpo.gd` | **Subida ao Olimpo**: escadaria quebrada sob raios |
| 17 | `cenas/chefes/chefe_zeus.tscn` | `arena_chefe.gd`, `narrativa_zeus.gd` | **Trono dos Céus** e Salão Cedido |
| 18 | `cenas/historia/epilogo.tscn` | `historia.gd` (modo epílogo) | Queda, revelação, **escolha final**, desfecho → menu |

As cenas compartilhadas são `jogador_referencia.tscn` (o herói), `espinheiro_encantado.tscn` e `pausa.tscn`.

## Scripts por responsabilidade

| Grupo | Scripts |
|---|---|
| Herói | `jogador_referencia.gd` (movimento, pulo, dano, assentar no piso), `ataque_jogador.gd`, `visual_personagem.gd` (formas mortal, Hades e Poseidon), `sombra.gd`, `folego_curto.gd` |
| Poderes | `bencao.gd` + `projetil_magico.gd` (Afrodite), `escudo_ares.gd`, `passo_sombras.gd` (Hades), `salto_mare.gd` (Poseidon). O Raio de Zeus é usado só na escolha do epílogo (`historia.gd`) |
| Inimigos e chefes | `chefe.gd` (todos os deuses e inimigos comuns: ataques, avisos, abertura, dificuldade), `espinheiro_encantado.gd`, `combate_espinheiro.gd`, `deteccao_jogador.gd`, `projetil.gd`, `esfera_petalas.gd`, `onda.gd`, `onda_praia.gd`, `marca_raio.gd` (aviso do raio no chão), `raio_marcado.gd` (raios da Subida) |
| Áreas e arenas | `arena_chefe.gd` (base de áreas e arenas: piso, paredes, ondas de inimigos, portão, vitória), `teste_afrodite.gd`, `sala_espelhos.gd`, `antecamara_ares.gd`, `sala_arquivos.gd`, `travessia.gd`, `fundacoes_olimpo.gd`, `subida_olimpo.gd` |
| Enigmas e mecanismos | `espelho_luz.gd`, `espelho_3d.gd`, `ilusao_espelho.gd`, `mecanismo_grade.gd`, `grade_antecamara.gd`, `corrente_estige.gd`, `rota_lateral.gd`, `fogo_barreira.gd`, `portao_ares_3d.gd`, `portao_s41.gd`, `portao_olimpo.gd` |
| Narrativa | `historia.gd` (abertura e epílogo), `dialogo.gd`, `voz_interrompe.gd`, `narrativa_afrodite/ares/hades/poseidon/zeus.gd`, `chegada_hades.gd` |
| Ambiente visual | `ambiente_*.gd` (jardim, santuário, entrada e arena de Ares, Estige, trono de Hades, ruínas e cúpula de Poseidon, trono de Zeus), `ambiente_fase.gd`, `petalas_soltas.gd`, `poeira.gd`, `espuma_rastro.gd`, `muralha_fogo_3d.gd`, `modelos_poseidon.gd` |
| Interface | `hud_jogo.gd`, `pausa.gd`, `tela_controles.gd`, `menu_inicial.gd`, `ui_estilo.gd`, `texto_flutuante.gd`, `mapa_rota.gd`, `halo.gd` |
| Sistema | `estado_teste.gd`, `controles.gd`, `audio.gd`, `efeitos.gd` |
| Portais | `portal_jardim.gd`, `portal_tematico.gd` (portal com o símbolo do deus do destino) |

O nome `estado_teste.gd` vem dos protótipos e foi mantido para não quebrar os saves.
