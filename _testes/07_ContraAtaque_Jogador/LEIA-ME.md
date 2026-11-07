# Teste 07 — Contra-ataque do jogador

## Abrir e testar

1. Importe `Projeto/project.godot` desta etapa no Godot 4.7.2 e pressione **F5**. A cena continua sendo `cenas/teste_afrodite.tscn`.
2. Mova-se com **A/D ou as setas** e pule com **Espaço**.
3. Aproxime-se do Espinheiro, vire para ele e pressione **J** para atacar. O corte azul-claro mostra o golpe provisório do jogador.
4. Um acerto retira uma vida do inimigo, deixa-o avermelhado por um instante e interrompe seu ataque.
5. Espere o golpe do jogador terminar e pressione J novamente. **Segurar J não repete ataques automaticamente.** Comandos durante um golpe ou sua recuperação são ignorados, sem fila de ataques.
6. Após três acertos, o painel mostra **VITÓRIA**. O Espinheiro fica esmaecido, deixa de perseguir e não causa mais dano.
7. Use **R** para reiniciar com os dois personagens restaurados. **G** controla as guias.

O Espinheiro mantém o golpe das raízes da etapa 06: aviso amarelo, dano e recuperação. Você ainda pode perder suas três vidas e sofrer derrota. Procure atacar durante a preparação ou a recuperação dele, ou use o salto para escapar.

## Regras do ataque do jogador

- Preparação de **0,10 s**, janela de golpe de **0,12 s** e recuperação de **0,35 s**, aproximadamente. As fases são atualizadas nos passos de física.
- **1 de dano por inimigo em cada golpe**. Permanecer sobreposto não repete dano a cada quadro.
- O lado é escolhido ao pressionar J: usa a direção pressionada naquele momento ou, sem direção pressionada, o lado para o qual o jogador está virado.
- A direção desse golpe fica fixa até terminar. Movimento e salto continuam livres.
- A região de dano cobre de **16 a 100 px à frente** e os **64 px acima dos pés**. O acerto depende de sobrepor a colisão do Espinheiro. A distância entre origens pode, portanto, ser maior que 100 px quando a borda do corpo inimigo já estiver ao alcance.
- Um ataque virado para longe ou sem alcançar o inimigo não causa dano.
- O jogador derrotado não pode atacar.

O jogador ainda é a referência retangular de 32 × 64 px. O efeito de corte é provisório e desenhado em código; não representa uma animação definitiva de arma ou de personagem.

## Vida e reação do Espinheiro

- Vida máxima: **3**.
- Proteção curta após um acerto: **0,30 s**.
- Reação de impacto: **0,20 s**, com mudança de cor.
- Um acerto interrompe preparação ou janela ativa das raízes e coloca o inimigo em recuperação por pelo menos **0,60 s**. Se já estava em uma recuperação mais longa, preserva o tempo restante.
- A interrupção não desfaz dano que o jogador já tenha recebido antes do acerto.
- Com vida zero, deixa de ser um alvo, para de detectar e atacar, e permanece esmaecido no cenário. A vitória desta cena é derrotar esse único Espinheiro.

Vida, proteção temporária e derrota do jogador continuam funcionando como na etapa anterior. Os personagens ainda podem passar um pelo outro, e não há dano de contato.

## Configurar

- Em `cenas/jogador_referencia.tscn`, o nó **Ataque** expõe preparação, duração, recuperação e dano.
- Em `cenas/espinheiro_encantado.tscn`, o nó raiz expõe **Vida máxima** e **Proteção após acerto**, além dos ajustes anteriores.
- O jogador pertence ao grupo `jogador`, na camada 2. O Espinheiro pertence ao grupo `inimigos`, na camada 3, cujo valor de máscara é 4.
- `Ataque/Zona` detecta os corpos inimigos, mas só aplica dano na janela ativa do ataque.

Para a primeira avaliação, mantenha os valores entregues. Pressione R entre tentativas ou após alterar valores.

## Organização e preservação

```
07_ContraAtaque_Jogador/
├── Projeto/
├── LEIA-ME.md
├── Previa_Acerto_1.png
├── Previa_Acerto_2.png
├── Previa_Acerto_3.png
├── Previa_Vitoria.png
├── Verificacao_ContraAtaque.json
├── Verificacao_Combate.json
├── Verificacao_Perseguicao.json
├── Recursos_preservados.json
└── 07_ContraAtaque_Jogador.zip
```

As etapas 01 a 06 e os projetos da Área de Trabalho foram preservados. Os PNGs, os recortes de idle/walk, o alinhamento dos pés, o sensor e o controlador de movimento do jogador continuam preservados. O contra-ataque é um componente acrescentado ao jogador; o inimigo recebeu vida e reação ao dano.

O ZIP não inclui o cache `.godot`, recriado ao importar.

## Verificação realizada

No Godot **4.7.2.stable.official.ed1daf0bf**:

- Ataques para os dois lados, com um dano por janela ativa.
- Proteção curta do inimigo bloqueando dano repetido imediato.
- Segurar J sem repetição automática; novo comando após a recuperação aceito.
- Comando durante o ataque sem ignorar a recuperação.
- Inimigo atrás do jogador ou fora do alcance sem sofrer dano.
- Acerto durante a preparação interrompendo as raízes antes de causar dano ao jogador.
- Três acertos produzindo vitória e emitindo uma única derrota do inimigo.
- Inimigo derrotado sem movimento, detecção ativa ou novo dano; vida nunca negativa.
- R restaurando vida e estado dos dois personagens.
- Jogador derrotado impedido de atacar.
- Regressão do combate anterior: dano das raízes, salto para evitar, proteção, derrota e reinício do jogador.
- Regressão de perseguição e segurança diante do buraco, isolada com o ataque inimigo desligado.
- Acertos e vitória renderizados e inspecionados visualmente.

Resultado dos três testes: **PASSOU**, sem falhas. O alcance e o ritmo do contra-ataque aguardam sua avaliação jogando.
