# Teste 05 — Perseguição controlada

## Abrir e testar

1. Importe `Projeto/project.godot` desta etapa no Godot 4.7.2 e pressione **F5**. Também é possível abrir `cenas/teste_afrodite.tscn` e pressionar **F6**.
2. Aproxime o jogador com **A/D ou as setas** até entrar no círculo de detecção.
3. Se estiver suficientemente distante dentro dessa área, o Espinheiro deve caminhar em sua direção. O painel mostra **PERSEGUINDO**.
4. Pare e deixe-o se aproximar. Ele deve parar a **90 px**, mudar para idle e observar você.
5. Troque de lado e se afaste um pouco, ainda dentro da área. Ele deve virar e acompanhar você.
6. Saia do círculo. Ele deve retomar a patrulha original.
7. Tente levá-lo além das marcas laterais. Ele deve parar na marca, com o painel mostrando **LIMITE SEGURO**, mesmo que continue detectando o jogador.

**Espaço:** pular. **R:** reiniciar. **G:** mostrar ou ocultar as guias. O jogador retorna automaticamente após uma queda. O jogador continua sendo a referência provisória de 32 × 64 px.

## Regras desta etapa

- **Patrulha:** 45 px/s, centro x=760, percurso de x=610 a x=910, com pausa de 1 segundo nas extremidades.
- **Perseguição:** 65 px/s, mantendo os mesmos limites seguros da patrulha.
- **Parada de perto:** 90 px de distância horizontal entre as origens dos personagens. Com os corpos atuais, isso deixa aproximadamente 24 px de espaço entre as colisões, quando ambos estão no chão.
- **Retomada da aproximação:** depois de parar, só volta a caminhar se a distância crescer até 110 px. Essa margem evita alternar continuamente idle e walk quando o jogador se move pouco.
- **Alvo muito acima:** se a diferença vertical entre as origens superar 110 px, observa sem tentar saltar ou se aproximar. Ele também não persegue horizontalmente enquanto estiver no ar.
- **Fim da detecção:** mantém o centro e a direção da patrulha original. Não se teletransporta e não transforma a posição atual em um novo centro.

Não há ataque, dano ou combate. Os personagens ainda podem passar um pelo outro se você caminhar diretamente contra o inimigo. A detecção continua sendo por proximidade, à frente ou atrás, sem bloqueio por paredes.

## Segurança da perseguição

Além dos limites horizontais, foi acrescentado `ChaoAdiante`, um **RayCast2D** que verifica o piso além da frente do corpo e do próximo passo. Se não houver apoio adiante, o Espinheiro interrompe a aproximação.

O teste automatizado criou um buraco temporário dentro da área permitida e confirmou a parada antes da borda e a retomada para o lado oposto. O buraco não foi incluído na cena visual entregue.

Essa verificação foi acrescentada à perseguição. A patrulha continua configurada para o piso contínuo deste trecho. Ao montar outras plataformas, mantenha todo o percurso da patrulha sobre chão seguro e ajuste os limites. Esta etapa não calcula caminhos, saltos ou rotas em torno de obstáculos.

Referência técnica: [RayCast2D na documentação oficial](https://docs.godotengine.org/en/stable/classes/class_raycast2d.html).

## Pausas e animação

Se o jogador chegar durante uma pausa de extremidade e o inimigo apenas observar, o tempo restante é preservado, como na etapa 04.

Se o inimigo começar a persegui-lo e sair da extremidade, aquela pausa antiga é cancelada. Ao perder o jogador, volta a patrulhar sem ficar esperando no meio do caminho. Uma nova pausa começa quando alcançar novamente uma extremidade.

As imagens, os seis frames e o alinhamento dos pés foram preservados. A cadência do walk acompanha a velocidade real, ficando mais rápida durante a perseguição.

## Ajustar pelo Inspetor

Selecione o nó raiz em `cenas/espinheiro_encantado.tscn`. O grupo **Perseguição** expõe:

- **Velocidade perseguição:** 65.
- **Distância parada:** 90.
- **Margem retomada:** 20, somada à distância de parada.

O sensor continua com raio de 180 px, configurável no nó `DeteccaoJogador`. Use os valores atuais para a primeira avaliação.

## Organização e preservação

```
05_Perseguicao_Controlada/
├── Projeto/
├── LEIA-ME.md
├── Previa_Perseguicao.png
├── Previa_Parada.png
├── Verificacao_Perseguicao.json
├── Verificacao_Deteccao.json
├── Recursos_preservados.json
└── 05_Perseguicao_Controlada.zip
```

As etapas 01 a 04 foram preservadas. Os PNGs, o sensor e o controlador do jogador permanecem idênticos aos da etapa 04. As alterações desta etapa estão no comportamento do inimigo, no sensor de chão e na apresentação do estado. O ZIP não inclui o cache `.godot`, recriado pelo Godot ao importar.

## Verificação realizada

No Godot **4.7.2.stable.official.ed1daf0bf**:

- 2.197 passos de física, equivalentes a 36,62 segundos.
- Perseguição para os dois lados, velocidade de 65 px/s, orientação e animação.
- Parada a 90 px dos dois lados e estabilidade na margem de retomada.
- Retorno à patrulha a 45 px/s, sem mudar o centro original.
- Limites x=610 e x=910 respeitados, mesmo com o alvo ainda detectado.
- Ausência de perseguição de um alvo muito acima.
- Buraco temporário: parada antes da borda, permanência segura e retomada para o lado oposto.
- Preservação da pausa enquanto observa e cancelamento da pausa antiga ao sair perseguindo.
- Remoção do alvo sem prender a perseguição.
- Regressão da detecção: entrada e saída nos dois sentidos, grupo, camada, remoção, retorno e guias.
- Apoio dos pés, colisão com o piso e duas prévias renderizadas e inspecionadas.

Resultado dos dois testes: **PASSOU**, sem falhas. A velocidade e a distância de aproximação aguardam sua avaliação jogando.
