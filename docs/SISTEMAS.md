# Sistemas: saves, tentativas, dificuldade, HUD, áudio e controles

## Progresso e saves (`scripts/estado_teste.gd`, autoload `EstadoTeste`)

| Arquivo | Onde | Conteúdo |
|---|---|---|
| `progresso_v1.json` | `user://`. No Windows é `%APPDATA%\AscensaoOlimpo\`; no Linux, `~/.local/share/AscensaoOlimpo/` | `versao`, `cena` (área para retomar), `fase_id`, `fase_essencia` (0–5), `tentativas`, `dificuldade` (0/1/2), `ramo_final` (`romper`/`entregar`), `jornada_concluida` e marcas de narrativa (`espelho_resolvido`, `sala_espelhos`, `conversa_afrodite`, `corrente_estige`, `onda_praia`, `inimigo_derrotado`) |
| `progresso_v1.json.bak` | idem | Cópia de segurança. Cada gravação passa por `.tmp` e só então troca, e a cópia anterior vira `.bak`. Um arquivo corrompido é recuperado do `.bak`, e o menu avisa |
| `opcoes.cfg` | idem | Volumes (Música e Efeitos) e teclas (`[controles]`) |

### Retomada e checkpoints

- **Retomada por área:** cada área grava `cena` ao entrar e o menu **Continuar** reabre essa área. Não existe checkpoint no meio da área: o "Ponto Seguro" dos protótipos foi retirado em 26/11.
- **Chefes:** se o herói sai no meio da fala final, ao voltar ele retoma do ponto narrativo salvo. Exemplos: o salão de Zeus quebrado, a escolha do epílogo.
- **Entrada assentada:** o herói é posto no piso ao entrar e ao voltar de uma queda (`jogador_referencia.assentar()`), em rampas inclusive.

### Compatibilidade com saves antigos

`carregar()` aceita saves de versões anteriores:

| Save antigo | Como é carregado |
|---|---|
| Sem `dificuldade` | Fácil |
| Com `checkpoint_ativo` | Retoma pela entrada do Jardim |
| Sem `ramo_final` e com `fase_essencia >= 5` | Jornada concluída; a escolha volta no Rever o final |
| Cena inexistente | Ignorada |

O teste "jardim save antigo", entre outros, cobre esses casos. Também há saves de exemplo em `Projeto/testes/saves/`.

## Tentativas

- **3 tentativas por fase** (`fase_id`). Morrer gasta uma e recomeça a área. Sem tentativas, a fase recomeça da primeira área (`inicio_fase`), com 3 tentativas e vida cheia.
- **O Jardim é tutorial:** tentativas livres. Cair na água da Travessia ou no vão das Fundações devolve o herói ao último ponto seguro, sem gastar nada.
- **Pausa → Reiniciar área:** pede confirmação e gasta uma tentativa.

## Dificuldade

Escolhida só no **Novo jogo** e salva no progresso.

| | Fácil | Médio | Difícil |
|---|---|---|---|
| Dicas de texto, setas, "ATAQUE!", "PULE!", destaques de caminho | Sim | Não | Não |
| Marcas no chão de onde cada golpe cai, objetivo, prompts de interação, sons | Sim | Sim | Sim |
| Chefes | Normal | Normal | Preparação ×0,7, recuperação ×0,85, intervalo ×0,75, velocidade ×1,15, **dano 2** |

- O Jardim ensina em qualquer dificuldade.
- Na varrida de Zeus, o aviso tem um mínimo de 0,85 s também no Difícil.

## HUD (`scripts/hud_jogo.gd`, tema `ui_estilo.gd`)

| Posição | Elementos |
|---|---|
| Canto superior esquerdo | Vida em rubis, tentativas em folhas de bronze e o selo do poder atual, com o emblema do deus, a recarga em arco e a tecla |
| Topo | Objetivo temporário e dicas (no Fácil) |
| Embaixo | Barra do chefe com rastro de dano. Some durante as falas finais (`ocultar_chefe`) |
| Em outros momentos | Contador de inimigos; selos das essências na absorção e na pausa; painel de vitória com o poder novo e o preço |

**Pausa (Esc):** mostra o objetivo, os selos, a dificuldade e os controles. Dá acesso à tela de teclas, a Reiniciar área e a Voltar ao menu.

## Áudio (`scripts/audio.gd`, autoload `Audio`)

- **Músicas (8):** `menu`, `afrodite`, `ares`, `hades`, `poseidon`, `zeus`, `batalha_zeus` e `encerramento` (epílogo).
  - Cada cena toca a música da própria `fase_id` ou a do `@export musica`.
  - A troca é suave, com loop, 3 dB abaixo dos efeitos.
- **Efeitos (44):** `assets/audio/sfx`, todos nivelados por categoria (avisos mais altos, UI e passos mais baixos).
- **Ambientes** (`amb_*`): tocam em loop entre −20 e −17 dB.
- **Volumes:** canais Música e Efeitos, ajustáveis no menu e na pausa. Ficam salvos em `opcoes.cfg`.
- **Saída limpa:** `Audio.sair()` para e solta o áudio antes de fechar. A janela usa `auto_accept_quit = false`.

## Controles (`scripts/controles.gd`, `class_name Controles`)

- **Ações:** `mover_esquerda`, `mover_direita`, `pular`, `atacar`, `magia`, `interagir` e `pausa`.
- **Teclas padrão:** A/←, D/→, Espaço/W/↑, J, K, E e Esc.
- **Tela Controles** (`tela_controles.gd`): clicar na ação e apertar a nova tecla. Uma tecla já usada troca de lugar com a anterior. Há a opção "Restaurar padrão".
- **Textos dinâmicos:** dicas, objetivos e prompts leem a tecla atual (`Controles.tecla(acao)`).
- **Testes:** os testes de remapeamento (`teste_controles.gd` e as variantes "remap" de várias fases) jogam com as teclas trocadas.
