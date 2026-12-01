# O jogo: campanha, combate, poderes, enigmas e finais

> **Este documento contém spoilers** da história e dos finais.

## Fluxo da campanha

```
Menu ─ Novo jogo ─ dificuldade ─ Abertura (6 páginas)
  │
  ├─ 1 AFRODITE   Jardim dos Espelhos (tutorial) → Galeria dos Espelhos → Santuário (chefe)
  ├─ 2 ARES       Portões (fogo + vigia) → Antecâmara (engrenagem) → Arena → Arquivos Militares
  ├─ 3 HADES      Margens do Estige (corrente, almas, alavanca, ruínas) → Trono de Hades (chefe, atril)
  ├─ 4 POSEIDON   Ruínas Alagadas → Travessia → Abismo de Atlântida (chefe) → elevador
  ├─ 5 ZEUS       Fundações do Olimpo → Pontes → Subida ao Olimpo → Trono dos Céus (chefe) → Salão Cedido
  │
  └─ Epílogo: queda → prisão → revelação → ESCOLHA → desfecho → Menu ("Rever o final")
```

- Cada fase tem uma área de exploração, com inimigos comuns e um desafio da mecânica da fase, e uma arena com o deus.
- Ao vencer o deus, o herói absorve a essência:
  - ganha um **poder novo**, que vale até o fim da fase seguinte;
  - perde o poder anterior;
  - paga um **preço** na própria pessoa.

| Deus vencido | Poder ganho (tecla K) | Fase em que vale | Preço |
|---|---|---|---|
| Afrodite | **Bênção de Afrodite**: lança pétalas à frente (640 px/s, alcance 520 px, recarga 1,4 s) | Ares | o som da risada da mãe |
| Ares | **Escudo de Ares**: segurar K bloqueia qualquer golpe por até 0,9 s (recarga 1,6 s) | Hades | o medo que o fazia recuar |
| Hades | **Passo das Sombras**: vira névoa e dispara ~200 px, invulnerável, atravessando chefe e onda (recarga 1,4 s) | Poseidon | o calor das próprias mãos |
| Poseidon | **Salto da Maré**: segundo pulo no ar (92% da força) | Zeus | o próprio fôlego (respiração curta visível) |
| Zeus | **Raio de Zeus**: guardado para a escolha final | Epílogo | o próprio silêncio |

O poder atual sai de `EstadoTeste.fase_essencia` (de 1 a 5), por isso não precisa de nenhum campo extra no save.

O herói também muda de aparência com a essência:
- **forma de Hades** (`protagonista_hades`): ombreira, braçadeira e espada serrilhada, na fase de Poseidon;
- **forma de Poseidon** (`protagonista_poseidon`): na fase de Zeus.

## Combate

O herói tem espada (J), pulo e o poder da vez. A vida é medida em rubis.

Todo ataque segue a mesma linguagem visual:

1. **Aviso:** marca no chão com a área *real* do golpe, cor do deus, contorno escuro para ler em qualquer piso, e som.
2. **Golpe:** a área marcada é exatamente a zona de dano.
3. **Abertura:** o inimigo fica azulado e com a arma baixa. Aparece um losango "ATAQUE!" com o tempo restante para contra-atacar.

| Deus | Ataques | Resposta esperada | Vida |
|---|---|---|---|
| Afrodite | Esfera de pétalas que corre rente ao chão | Pular | 12 |
| Ares | Estocada com faixa varrida; escudo frontal que bloqueia golpes e Bênçãos pela frente | Recuar ou passar por trás e atacar na recuperação | 12 |
| Hades | Faixa de correntes no chão, que cai com atraso; machado de perto | Sair da faixa e avançar na abertura | 14 |
| Poseidon | Onda rente ao chão; estocada do tridente | Pular a crista ou atravessar com o Passo; recuar da estocada | 14 |
| Zeus | Raio no alvo, que vira dois raios na segunda metade; **varrida** de perto (pular); **descarga** a média distância (pular) | Sair do alvo duas vezes, ler a pose antes da varrida e da descarga | 16 |

- **Inimigos comuns** usam o mesmo `chefe.gd`, com ataques mais simples. Cada fase tem os seus:
  - Espinheiro Encantado (Afrodite);
  - espartanos de brasa (Ares);
  - almas acorrentadas (Hades);
  - afogados (Poseidon);
  - sentinelas celestiais (Zeus).
- **Impacto:** pausa curta, tremor e faíscas (`Efeitos.impacto`). O herói é empurrado ao levar dano. Inimigos comuns recuam; chefes recuam pouco.
- **Golpe final:** com 1 de vida (`vida_minima = 1`), Ares, Hades, Poseidon e Zeus param e falam. O golpe final só vale com um toque **novo** na tecla de ataque, para a fala não ser pulada sem querer.
- **Desintegração:** cada deus se desfaz no próprio elemento: pétalas, brasas, névoa, água e luz.

## Enigmas e desafios de travessia

| Lugar | Desafio | Script |
|---|---|---|
| Jardim | Girar um espelho (6 ângulos, E) até o reflexo acender o disco sobre o portal; sem punição | `espelho_luz.gd` |
| Galeria dos Espelhos | Janela → espelho 1 → espelho 2 → disco. Os ângulos são calculados pela geometria (normal na bissetriz). Depois de a luz chegar ao 2º espelho, uma ilusão de Afrodite tenta desalinhar o 1º, e um golpe na hora do aviso a interrompe | `sala_espelhos.gd`, `espelho_3d.gd` (espelho 3D em SubViewport), `ilusao_espelho.gd` |
| Portões de Ares | Muralha de fogo 3D que bloqueia o herói e deixa passar projéteis: duas Bênçãos derrubam o vigia e o fogo apaga | `fogo_barreira.gd`, `muralha_fogo_3d.gd` |
| Antecâmara | Acertar a engrenagem na seteira: ela gira, a corrente estica e a grade 3D sobe | `antecamara_ares.gd`, `portao_ares_3d.gd`, `grade_antecamara.gd` |
| Margens do Estige | A corrente chicoteia o cais num ciclo fixo (anel que fecha na água). Três bloqueios com o Escudo no momento certo partem a corrente; depois vêm as almas. A alavanca (catraca de 4 dentes) faz as ruínas emergirem como degraus | `corrente_estige.gd`, `rota_lateral.gd` |
| Travessia | Três plataformas sobre a água; ondas anunciadas empurram. Cair volta à última plataforma, sem gastar tentativa | `travessia.gd` |
| Fundações do Olimpo | Vão com a borda de chegada mais alta: só o segundo pulo alcança | `fundacoes_olimpo.gd` |
| Subida ao Olimpo | Escadaria com o lance de cima desabado (shader recorta a arte em 3/4). Raios nos degraus de baixo; o Salto da Maré atravessa o vão | `subida_olimpo.gd`, `escada_quebrada.gdshader`, `raio_marcado.gd` |

## Narrativa nas áreas

- **Diálogos:** caixa de falas (`dialogo.gd`). A voz aparece em violeta, sem nome, até ser revelada.
- **Objetos para examinar com E:**
  - estandarte e registro nos Arquivos;
  - atril com três quadros no trono de Hades;
  - folha de bronze no degrau de Zeus.
- **Fio da história:** a folha de bronze da mãe aparece em todas as fases.

## Finais

O epílogo (`cenas/historia/epilogo.tscn`, `historia.gd`, modo `epilogo`) começa depois que o Salão Cedido desaba. São estas as etapas:

1. **Queda e revelação.**
2. **Escolha.** O emblema de Zeus pulsa sobre os botões. Há dois caminhos:
   - **Romper com o Raio de Zeus:** escolher e **segurar K** para carregar. Soltar cedo ou apertar Esc volta à escolha. Ilustrações: `e3_romper_v14`, `e4_reconstruir_v14`.
   - **Entregar as essências:** pede **confirmação**. Ilustração: `e5_entregar_v14`.
3. **Desfecho e volta.** O final escolhido é salvo (`ramo_final`) e a jornada fica concluída. O jogo volta ao menu, que agora:
   - mostra ao fundo a folha de bronze do desfecho (`menu_romper` ou `menu_entregar`);
   - troca **Continuar** por **Rever o final**.

Comportamento do epílogo:

- **Rever o final** reproduz a escolha registrada, sem botões.
- **Save antigo**, concluído antes de a escolha existir: a escolha volta a aparecer.
- **Esc** leva direto à escolha, mas nunca a pula.
- **Sair antes de decidir:** ao continuar, o jogo volta à escolha.
