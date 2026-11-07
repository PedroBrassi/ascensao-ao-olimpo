# Teste 09 — Checkpoint e retorno seguro

## Testar

1. Importe `Projeto/project.godot` no Godot 4.7.2 e pressione **F5**.
2. Caminhe um pouco para a direita até o altar com coração. Ao passar por ele no chão, aparece **CHECKPOINT ATIVO**.
3. Prossiga para o combate: **A/D ou setas** movem, **Espaço** salta e **J** ataca.
4. Se perder as três vidas, clique em **Retomar do checkpoint** ou pressione **R**. Você retorna ao altar com 3/3 de vida.
5. Derrote o Espinheiro e alcance o portal para concluir o trecho.
6. Use **N** a qualquer momento para começar do zero, apagando o checkpoint e a derrota registrada do inimigo.

**G** continua mostrando ou ocultando as guias. Após concluir o trecho, **Jogar novamente / R** começa uma tentativa nova, sem progresso anterior.

## Regras de retorno

| Situação | Resultado |
|---|---|
| Derrota antes de ativar o altar | R reinicia do começo. |
| Derrota com checkpoint ativo | R retorna ao altar com vida cheia. |
| Espinheiro ferido, mas vivo, antes da derrota do jogador | O inimigo volta com vida cheia na retomada. |
| Espinheiro já derrotado e sua derrota registrada enquanto o jogador estava vivo | Continua derrotado na retomada; a saída permanece liberada. |
| Queda da plataforma | Retorna ao altar, se ativo, mantendo a vida restante, como nas quedas anteriores. |
| Conclusão do encontro e nova partida | Todo o progresso da tentativa é limpo. |
| N | Começa do zero imediatamente. |

O ponto de retorno está em **x=470, y=574**, antes da área de patrulha. O inimigo mais próximo continua limitado a x=610, a 140 px do retorno, além dos 110 px de início de ataque. O teste confirmou que ficar parado ali não causa dano imediato.

O checkpoint não cura ao ser ativado nem guarda vida parcial do inimigo. A vida completa é restaurada quando se recarrega a tentativa para retomar. R durante uma tentativa com checkpoint ativo também faz essa retomada; N é o comando para um início totalmente novo.

O progresso fica **somente na memória durante a execução do projeto**. Fechar o jogo e abrir de novo inicia uma tentativa limpa. Não foi acrescentado salvamento em disco.

## Preservação

Movimento, detecção, perseguição, golpes, dano e vida dos personagens permanecem iguais aos da etapa 08. O novo script `estado_teste.gd`, carregado pelo projeto, guarda apenas o checkpoint e a derrota registrada do inimigo. O controlador do encontro aplica essas informações ao retomar.

A imagem do altar foi reutilizada dos materiais anteriores de Afrodite, sem alterações. Os sprites, os recortes, os efeitos de ataque e os demais recursos foram preservados.

```
09_Checkpoint/
├── Projeto/
├── LEIA-ME.md
├── Previa_Inicio.png
├── Previa_Checkpoint_Ativo.png
├── Previa_Retomar.png
├── Previa_Retorno_Seguro.png
├── Verificacao_Checkpoint.json
├── Verificacao_Encontro.json
├── Verificacao_Jogada_Completa.json
├── Recursos_preservados.json
└── 09_Checkpoint.zip
```

As etapas 01 a 08 e os projetos da Área de Trabalho não foram modificados. O ZIP exclui o cache `.godot`, recriado ao importar. Use o `project.godot` desta etapa, pois ele inclui o componente de progresso em memória.

## Verificação realizada

No Godot **4.7.2.stable.official.ed1daf0bf**:

- Checkpoint não ativado automaticamente no ponto inicial.
- Ativação caminhando até o altar, com indicação visual e atualização do retorno.
- Queda retornando ao altar sem restaurar a vida perdida.
- Derrota exibindo o botão correto e retomada com vida cheia.
- Inimigo parcialmente ferido restaurado na retomada.
- Quatro segundos parado no retorno, sem perder vida.
- Inimigo derrotado registrado, mantido derrotado após a retomada e saída liberada.
- Caminhada até o portal concluindo o encontro após retornar.
- Nova partida após a conclusão limpando o progresso.
- N limpando o checkpoint e o estado do inimigo.
- Regressão das telas, bloqueio da saída, empate com derrota do jogador e reinício.
- Jogada completa com três acertos reais e caminhada até o portal, concluída com 3/3 de vida.
- Início, ativação, derrota e retomada renderizados e inspecionados.

Resultado dos três testes: **PASSOU**, sem falhas. Avalie agora a clareza da ativação e a diferença entre R para retomar e N para começar do zero.
