# Teste 08 — Jardim do Espinheiro

## Jogar o encontro

1. Importe `Projeto/project.godot` no Godot 4.7.2 e pressione **F5**. A cena principal é `cenas/teste_afrodite.tscn`.
2. O objetivo aparece no painel: **derrote o Espinheiro e alcance o portal à direita**.
3. Use **A/D ou setas** para se mover, **Espaço** para saltar e **J** para atacar.
4. Vença o Espinheiro com três acertos. O portal muda de aparência, mostra **SAÍDA LIBERADA** e o objetivo passa a indicar a saída.
5. Caminhe até a entrada do portal para concluir. Se chegar saltando, aterrise na entrada.
6. A tela **TRECHO CONCLUÍDO** mostra a vida restante. Clique em **Jogar novamente** ou pressione **R** para reiniciar.

Se perder suas três vidas antes de concluir, aparece **TENTE NOVAMENTE**, com uma dica de combate e o mesmo reinício. O portal não conclui o encontro enquanto o jogador estiver derrotado, mesmo se o inimigo também for derrotado no mesmo momento.

## Novidades desta etapa

- Objetivo de encontro com duas partes: derrotar o inimigo e alcançar a saída.
- Portal bloqueado enquanto o Espinheiro está vivo. Você pode atravessar sua região antes disso, mas o encontro não termina.
- Portal liberado somente após a derrota do inimigo. A chegada deve ocorrer com o jogador vivo e apoiado no chão.
- Telas de conclusão e derrota, com botão de reinício e suporte a R.
- Os personagens e seus componentes de ataque param quando o resultado aparece. Não há dano nem golpes adicionais por trás da tela.
- O resultado é registrado apenas uma vez por tentativa.
- Guias de teste começam ocultas para deixar o cenário mais limpo. **G** continua disponível para mostrá-las.

O portal conclui este trecho de teste. As regras de movimento, vida e combate da etapa 07 foram mantidas. O jogador retangular e os efeitos de ataque continuam provisórios.

## Preservação e organização

Foi reutilizada uma imagem de portal já existente nos materiais de Afrodite, sem editá-la. Os sprites do Espinheiro, o cenário, as cenas dos personagens e os scripts de movimento, ataque, vida e detecção permanecem iguais aos da etapa 07.

O novo componente `scripts/encontro.gd` controla objetivo, liberação da saída e resultado. As alterações de integração estão na cena principal e em sua apresentação.

```
08_Encontro_Jogavel/
├── Projeto/
├── LEIA-ME.md
├── Previa_Inicio.png
├── Previa_Saida_Liberada.png
├── Previa_Conclusao.png
├── Previa_Derrota.png
├── Verificacao_Encontro.json
├── Verificacao_Jogada_Completa.json
├── Recursos_preservados.json
└── 08_Encontro_Jogavel.zip
```

As etapas 01 a 07 e os projetos da Área de Trabalho foram preservados. O pacote não inclui o cache `.godot`, recriado ao importar.

## Verificação realizada

No Godot **4.7.2.stable.official.ed1daf0bf**:

- Portal bloqueado sem permitir conclusão antecipada.
- Derrota do Espinheiro abrindo a saída, sem concluir enquanto o jogador estiver distante.
- Chegada válida ao portal concluindo o encontro uma única vez.
- Personagens e ataques interrompidos após a conclusão.
- Botão restaurando vida, inimigo, objetivo, portal e estado de resultado.
- Derrota do jogador mostrando a tela correta e reinício com R restaurando a tentativa.
- Derrota simultânea impedindo vitória com o jogador sem vida.
- Retorno de uma posição anterior de portal sem gerar conclusão por contato desatualizado.
- Jogada completa usando comandos reais de ataque e movimento: três acertos com J, portal liberado, caminhada até a saída e conclusão com 3/3 de vida. Posição final aproximada: x=990,7, dentro da plataforma.
- Início, saída liberada, conclusão e derrota renderizados e inspecionados visualmente.
- Comparação dos arquivos confirmando preservação dos scripts e recursos de combate da etapa anterior.

Resultado dos dois testes: **PASSOU**, sem falhas. Agora avalie o encontro do início ao fim, especialmente a clareza do objetivo e da saída.
