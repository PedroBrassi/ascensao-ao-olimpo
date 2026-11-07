# Teste 06 — Primeiro combate

## Abrir e jogar

1. Importe `Projeto/project.godot` desta etapa no Godot 4.7.2 e pressione **F5**. A cena principal continua em `cenas/teste_afrodite.tscn`.
2. Aproxime o jogador usando **A/D ou as setas**. O Espinheiro detecta, persegue e prepara um golpe quando você entra no alcance.
3. Observe o **retângulo amarelo**: ele anuncia o lado e a região do ataque. A barra amarela acima do inimigo mostra o avanço da preparação.
4. Afaste-se, passe para trás dele ou use **Espaço** para saltar sobre o golpe. Para experimentar o salto, pule quando a barra amarela estiver aproximadamente além da metade.
5. As raízes surgem rapidamente na região anunciada. Se atingirem o jogador, a vida diminui em 1 e o personagem recebe proteção temporária.
6. Durante a **recuperação**, indicada por uma barra cinza, o inimigo fica parado. Aproveite para se afastar.
7. Após três acertos, aparece **DERROTA**. Pressione **R** para reiniciar com a vida completa.

**G** mostra ou oculta as guias de teste e o círculo de percepção. Os avisos do golpe continuam visíveis. W ou seta para cima também pulam.

Esta etapa implementa o ataque do **Espinheiro contra o jogador**. O jogador ainda é uma referência de 32 × 64 px, controlável por movimento e salto; ainda não recebeu um contra-ataque, e o inimigo ainda não tem vida própria.

## Regras do golpe

| Etapa | Duração | Comportamento |
|---|---:|---|
| Preparação | 0,65 s | Para, fixa o lado do golpe e mostra o aviso amarelo. Não causa dano. |
| Golpe | 0,15 s | Raízes atingem a região anunciada. No máximo um dano por jogador neste golpe. |
| Recuperação | 1,10 s | Continua parado e não causa dano. |

O ataque começa com o jogador detectado a até **110 px** horizontalmente e próximo da altura do chão. A região de dano vai de 20 a 130 px à frente do inimigo, ocupando os 50 px acima da base dele. É a colisão do jogador que determina o acerto.

O lado fica fixo durante toda a sequência: se você passar para trás na preparação, ele não vira o golpe para acompanhá-lo. Se sair da área, o ataque pode errar. O inimigo completa a recuperação antes de voltar a perseguir ou patrulhar.

A preparação pode começar antes da distância de parada de 90 px da etapa anterior. Durante preparação, golpe e recuperação, o inimigo fica imóvel na horizontal, mas mantém a gravidade e a colisão com o chão.

## Vida do jogador

- **Vida máxima:** 3.
- **Dano por golpe:** 1.
- **Proteção após receber dano:** 0,8 segundo, com mudança de transparência do jogador e indicação no painel.
- **Derrota:** com vida zero, o jogador perde o controle de movimento e deixa de ser um alvo válido.
- **Reinício:** R recarrega o teste, restaurando a vida e os estados dos personagens.

Não há dano apenas por encostar no Espinheiro. O dano acontece somente durante a fase ativa do golpe. Como antes, os personagens podem passar um pelo outro. Uma queda da plataforma ainda retorna o jogador ao ponto inicial, sem restaurar a vida perdida e sem acrescentar dano de queda nesta etapa.

## Visual provisório e recursos preservados

As imagens originais de idle e walk não foram alteradas. A preparação e o golpe usam um **efeito provisório desenhado pelo Godot**, com raízes e espinhos simples, enquanto o sprite permanece em idle. Isso permite testar alcance, tempo e dano antes de criar uma animação de ataque definitiva.

Os seis frames de cada animação, o apoio dos pés e os PNGs do cenário foram preservados. A perseguição mantém seus limites e a verificação de chão adiante.

## Ajustar no Inspetor

Na cena `cenas/espinheiro_encantado.tscn`, selecione o nó **Combate**:

- **Habilitado:** permite desligar o combate para conferir só a movimentação.
- **Alcance início:** 110 px.
- **Preparação:** 0,65 s.
- **Duração golpe:** 0,15 s.
- **Recuperação:** 1,10 s.
- **Dano:** 1.

A região do golpe fica no nó `Combate/ZonaGolpe/Colisao`. Seus valores atuais correspondem ao aviso visual. Para esta primeira avaliação, mantenha essa forma e os valores iniciais.

Na cena `cenas/jogador_referencia.tscn`, o nó raiz expõe **Vida máxima** e **Tempo invulnerável**. Para iniciar outra tentativa depois de ajustar valores, recarregue a cena.

## Organização

```
06_Combate_Basico/
├── Projeto/
├── LEIA-ME.md
├── Previa_Combate.mp4
├── Previa_Preparacao.png
├── Previa_Golpe.png
├── Previa_Recuperacao.png
├── Previa_Derrota.png
├── Verificacao_Combate.json
├── Verificacao_Perseguicao.json
├── Verificacao_Deteccao.json
├── Recursos_preservados.json
└── 06_Combate_Basico.zip
```

O vídeo demonstra o ciclo com o jogador começando perto do inimigo. O projeto jogável mantém o ponto inicial anterior, mais distante, para você decidir quando se aproximar.

As etapas 01 a 05 e os projetos da Área de Trabalho foram preservados. O ZIP exclui o cache `.godot`, recriado ao importar.

## Verificação realizada

No Godot **4.7.2.stable.official.ed1daf0bf**:

- Preparação, golpe e recuperação medidos em 39, 9 e 66 passos, respectivamente, a 60 Hz.
- Um único dano por golpe, sem repetir a cada quadro.
- Proteção temporária bloqueando um segundo dano imediato.
- Três acertos causando derrota, vida sem ficar negativa e controle de movimento bloqueado.
- R restaurando vida e controle.
- Golpe funcionando dos dois lados.
- Direção fixa durante o aviso, permitindo passar para trás sem ser atingido.
- Salto evitando o dano durante toda a janela ativa.
- Afastamento fazendo o golpe errar.
- Contato durante a recuperação sem causar dano.
- Remoção do jogador sem prender o estado de combate.
- Retorno à patrulha após completar um ataque sem alvo.
- Regressão de perseguição e detecção, com o componente de combate desligado para isolar esses comportamentos: os dois testes passaram, incluindo a segurança diante do buraco.
- Preparação, golpe, recuperação e derrota renderizados e inspecionados visualmente.

Resultado: **PASSOU**, sem falhas nos testes. O ritmo e a clareza do aviso aguardam sua avaliação jogando.
