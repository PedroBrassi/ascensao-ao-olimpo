# Teste 04 — Reação ao jogador

## Abrir e conferir

1. Importe `Projeto/project.godot` desta pasta no Godot 4.7.2 e pressione **F5**. A cena principal continua sendo `cenas/teste_afrodite.tscn`.
2. Aproxime o jogador usando **A/D ou as setas**.
3. Ao perceber você, o Espinheiro deve **parar, reproduzir idle e olhar para seu lado**. O ! e a área alaranjada permanecem como sinais de detecção.
4. Passe para o outro lado dele enquanto estiver próximo: o sprite deve virar para acompanhar sua posição.
5. Afaste-se até sair da área: o inimigo deve voltar ao mesmo percurso, mantendo o centro e os limites anteriores.

**Espaço:** pular. **R:** reiniciar. **G:** mostrar ou ocultar as guias. Se o jogador cair, retorna automaticamente.

Para conferir um ciclo inteiro de patrulha sem interrompê-lo, mantenha o jogador próximo da borda esquerda da plataforma, aproximadamente em x=230, fora do sensor em todo o trajeto. Se você ficar parado e o inimigo se aproximar de você, ele também perceberá sua presença e parará.

## Comportamento implementado

- **Patrulha:** 45 px/s, limites ±150 px em torno do centro inicial e pausa de 1 segundo nas extremidades.
- **Atenção:** ao detectar o jogador, a velocidade horizontal fica em zero e a animação muda para idle. O inimigo continua sofrendo gravidade e colidindo com o piso.
- **Orientação:** acompanha o lado do jogador sem mudar a direção que estava seguindo na patrulha. Uma tolerância de 4 px evita oscilações quando as origens ficam praticamente sobrepostas.
- **Retomada:** ao sair da detecção, retorna à direção e ao centro originais da patrulha. Não redefine os limites em torno do ponto onde parou.
- **Pausa interrompida:** se já estava esperando numa extremidade, o Timer fica suspenso enquanto observa o jogador. Ao perder a detecção, completa o tempo que faltava e então inverte a direção.

Esta etapa não inclui perseguição, ataque ou dano. Os personagens ainda passam um pelo outro. O jogador continua sendo a referência provisória de 32 × 64 px.

O sensor aprovado da etapa 03 foi preservado: proximidade circular de 180 px, com detecção à frente e atrás, sem testar bloqueio por paredes. Ao perder o alvo por afastamento, remoção ou retorno para longe, a patrulha é liberada novamente.

## Organização

```
04_Reacao_ao_Jogador/
├── Projeto/
├── LEIA-ME.md
├── Previa_Reacao.png
├── Previa_Sem_Alerta.png
├── Verificacao_Reacao.json
├── Verificacao_Deteccao.json
├── Recursos_preservados.json
└── 04_Reacao_ao_Jogador.zip
```

O projeto usa `scripts/espinheiro_encantado.gd` para integrar a reação aos sinais do sensor. O sensor, o controlador do jogador e todos os PNGs permanecem idênticos aos da etapa 03. Os seis frames, recortes e ajustes de apoio dos pés foram mantidos.

As etapas 01, 02 e 03 não foram modificadas, assim como os projetos da Área de Trabalho. O pacote exclui o cache `.godot`, que será recriado ao importar.

## Verificação realizada

No Godot **4.7.2.stable.official.ed1daf0bf**:

- 1.797 passos de física, equivalentes a 29,95 segundos, para verificar reação e retomada.
- Entrada em alerta, velocidade horizontal zero e animação idle.
- Permanência imóvel por 2 segundos enquanto observa.
- Troca de lado do jogador, preservando a direção da patrulha.
- Tolerância contra oscilações na sobreposição das origens.
- Retomada a 45 px/s e manutenção do centro x=760.
- Suspensão e conclusão do tempo restante da pausa de extremidade.
- Retorno aos dois limites originais: x=610 e x=910.
- Gravidade e aterrissagem durante o alerta.
- Remoção do alvo sem prender o estado de atenção.
- Repetição do teste de detecção da etapa 03: entrada/saída em ambos os lados, filtros de grupo e camada, novo alvo, retorno após queda e guias.
- Prévia renderizada e inspecionada visualmente.

Resultado dos dois testes: **PASSOU**, sem falhas. A reação e a retomada agora aguardam sua avaliação jogando.
