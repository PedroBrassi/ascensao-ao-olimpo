# Teste 11 — Menu inicial e pausa

## Abrir

Importe `Projeto/project.godot` no Godot 4.7.2 e pressione **F5**. Agora o projeto abre no **menu inicial**.

- **Novo jogo:** começa uma tentativa limpa. Se houver checkpoint, pede confirmação antes de substituí-lo.
- **Continuar do checkpoint:** disponível depois de ativar o altar. Retoma com vida cheia e preserva a derrota já registrada do inimigo.
- **Sair:** fecha o jogo.

Para testar pela primeira vez, escolha Novo jogo, ative o altar, pressione Esc e volte ao menu. Continuar deverá estar disponível. Fechar e reabrir o projeto também mantém essa opção quando houver progresso salvo válido.

## Durante o encontro

**A/D ou setas:** mover. **Espaço:** pular. **J:** atacar. **Esc:** pausar ou retomar. **R:** retomar a tentativa. **N:** começar do zero. **G:** guias.

Na pausa, o combate realmente para: movimentação, preparação do golpe, janela ativa, recuperação e dano ficam suspensos. A tela e seus botões continuam funcionando.

- **Retomar / Esc:** continua do mesmo instante, sem reiniciar a preparação ou a recuperação.
- **Voltar ao menu:** mantém o checkpoint e a derrota registrada do inimigo. Ao escolher Continuar, a tentativa é recarregada conforme as regras do checkpoint; vida parcial, posição instantânea e golpes em andamento não são mantidos.

R e N não executam comandos do encontro enquanto ele está pausado. Os avisos de vitória e derrota têm seu próprio botão **Voltar ao menu**.

Depois de uma derrota, voltar ao menu mantém a possibilidade de Continuar do checkpoint. Depois de concluir o trecho, voltar ao menu limpa a tentativa concluída, e Novo jogo inicia a próxima.

## Salvamento desta etapa

O salvamento persistente da etapa 10 foi mantido. Esta etapa usa sua própria pasta de dados: `%APPDATA%\AscensaoOlimpo_Testes\11_Menu_e_Pausa`. O progresso salvo na etapa 10 permanece separado e não é importado automaticamente.

Se o menu mostrar Continuar desabilitado na primeira abertura, isso é esperado: ative o altar nesta etapa. O painel informa a situação do salvamento. A cópia de segurança e a validação de dados permanecem disponíveis, como na etapa anterior.

## Organização e preservação

```
11_Menu_e_Pausa/
├── Projeto/
├── LEIA-ME.md
├── Previa_Menu_Novo.png
├── Previa_Menu_Continuar.png
├── Previa_Pausa.png
├── Previa_Resultado_Menu.png
├── Verificacao_Menu_Pausa.json
├── Verificacao_Continuar_Reabertura.json
├── Recursos_preservados.json
└── 11_Menu_e_Pausa.zip
```

A cena inicial é `cenas/menu_inicial.tscn`; a cena do encontro continua em `cenas/teste_afrodite.tscn`. Para testar o fluxo completo, use F5. Rodar apenas a cena do encontro com F6 pula o menu inicial.

As novas cenas `menu_inicial.tscn` e `pausa.tscn` usam os fundos existentes e controles nativos do Godot. Os scripts dos personagens, vida, golpes, detecção e salvamento foram preservados. As etapas 01 a 10 e os projetos da Área de Trabalho não foram alterados.

O pacote não inclui arquivos pessoais de progresso nem o cache `.godot`, recriado ao importar.

## Verificação realizada

No Godot **4.7.2.stable.official.ed1daf0bf**, com dados de teste isolados:

- Continuar desabilitado sem checkpoint; tentativa de continuar sem progresso sem trocar de cena.
- Novo jogo abrindo o encontro com estado inicial correto.
- Eventos reais de Esc pausando e retomando.
- Preparação de ataque congelada por 60 quadros de espera, sem movimento nem perda de vida.
- Retomada mantendo o tempo restante, com o golpe ocorrendo somente depois de retomar.
- Botão Retomar funcionando.
- Voltar ao menu removendo a pausa e preservando o checkpoint.
- Novo jogo com progresso exigindo confirmação; cancelamento sem alterar o checkpoint; confirmação iniciando do zero.
- Continuar retornando ao ponto seguro com vida cheia.
- Menu acessível após derrota, mantendo checkpoint.
- Menu após conclusão limpando a tentativa concluída.
- Uma segunda execução independente do Godot carregando o save, habilitando Continuar e restaurando checkpoint, inimigo derrotado e portal aberto.
- Menu sem progresso, menu com Continuar, pausa e resultado renderizados e inspecionados visualmente.
- Comparação dos arquivos confirmando preservação da lógica de combate e salvamento.

Resultado dos dois testes: **PASSOU**, sem falhas.
