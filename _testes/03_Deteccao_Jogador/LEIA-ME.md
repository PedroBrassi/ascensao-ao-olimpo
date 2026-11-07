# Teste 03 — Detecção do jogador

## Testar no Godot

1. Importe `Projeto/project.godot` desta etapa no Godot 4.7.2.
2. Pressione **F5**, ou abra `cenas/teste_afrodite.tscn` e pressione **F6**.
3. Aproxime o jogador usando **A/D ou as setas**. O círculo em torno do Espinheiro acompanha sua posição e mostra o alcance de percepção.
4. Ao entrar no círculo, ele fica alaranjado, aparece **!** sobre o inimigo e o painel mostra **JOGADOR DETECTADO**.
5. Afaste-se para qualquer lado. O aviso deve desaparecer e o círculo volta à cor amarela.
6. Use **Espaço** para pular, **R** para reiniciar e **G** para mostrar ou ocultar as guias. Ocultar o círculo não desativa a detecção, e o ! continua funcionando.

O jogador ainda é a referência provisória de 32 × 64 px. Ele retorna automaticamente se cair da plataforma.

## Comportamento desta etapa

O Espinheiro percebe a **proximidade** do jogador. Ele continua percorrendo os mesmos limites, com velocidade de 45 px/s, pausa de 1 segundo e apoio dos pés aprovado. Não passa a perseguir, parar ou encarar o jogador nesta etapa.

Não há ataque, dano ou combate. Os personagens continuam passando um pelo outro, e ambos colidem com o piso.

O sensor é circular, com **raio de 180 px**, centrado 67 px acima da base do inimigo. Detecta jogadores à frente ou atrás. Não testa linha de visão ou bloqueio por paredes. A detecção ocorre quando a **colisão do jogador** toca a área; por isso, a origem do jogador pode estar um pouco além da linha do círculo quando o aviso aparece. A lista de contatos é atualizada nos passos de física.

## Configurar

Abra `cenas/espinheiro_encantado.tscn`, selecione `DeteccaoJogador` e ajuste **Raio** antes de executar. O sensor cria sua forma circular com esse valor ao iniciar.

Estrutura acrescentada:

```
EspinheiroEncantado
└── DeteccaoJogador (Area2D)
    ├── Colisao (CollisionShape2D)
    └── Alerta (Label)
```

O script `scripts/deteccao_jogador.gd` faz a percepção separadamente do script da patrulha. Ele considera somente corpos na camada **Jogador (2)** que também pertençam ao grupo **jogador**. O piso e outros objetos não geram alerta. Há sinais `entrou_em_alerta(jogador)` e `saiu_de_alerta` para conectar uma reação futura.

Se o alvo sair, for removido, perder o grupo ou retornar a um ponto distante, o estado é atualizado. Jogadores que já nascem dentro da área também são reconhecidos.

Referência técnica: [Area2D na documentação oficial do Godot](https://docs.godotengine.org/en/stable/classes/class_area2d.html).

## Verificação realizada

No Godot **4.7.2.stable.official.ed1daf0bf**:

- Entrada e saída pela esquerda e direita.
- Indicador ligado na entrada e apagado na saída.
- Permanência na área sem repetir sinais a cada quadro.
- Objetos fora do grupo jogador e jogadores em outra camada ignorados.
- Mudança do grupo, remoção do alvo, novo jogador nascendo dentro da área e retorno para longe tratados.
- Guias ocultas sem interromper o sensor ou apagar o indicador de alerta.
- Teste de regressão de 30,23 segundos: patrulha, quatro pausas completas, limites, chão, pés, salto, queda e reinício.
- Prévias com e sem alerta renderizadas e inspecionadas.

Resultados: **PASSOU**, sem falhas nos testes. Relatórios em `Verificacao_Deteccao.json` e `Verificacao.json`.

## Organização e preservação

```
03_Deteccao_Jogador/
├── Projeto/
├── LEIA-ME.md
├── Previa_Deteccao.png
├── Previa_Sem_Alerta.png
├── Verificacao_Deteccao.json
├── Verificacao.json
├── Recursos_preservados.json
└── 03_Deteccao_Jogador.zip
```

As etapas 01 e 02 foram preservadas. O script da patrulha, o controlador do jogador e os PNGs desta etapa permanecem idênticos aos da etapa 02. As adições são o sensor, seu indicador e a apresentação do estado no teste. O pacote não inclui o cache `.godot`, que é recriado ao importar.
