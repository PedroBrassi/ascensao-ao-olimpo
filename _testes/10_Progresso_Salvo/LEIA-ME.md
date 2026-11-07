# Teste 10 — Progresso salvo

## Testar fechando e reabrindo

1. Importe `Projeto/project.godot` no Godot 4.7.2 e pressione **F5**.
2. Caminhe até o altar para ativar o checkpoint. O painel deve mostrar **Progresso salvo**.
3. Feche a janela do jogo e execute o projeto novamente.
4. O jogador deve começar no ponto seguro, com vida cheia. O painel mostra **Progresso carregado**.
5. Derrote o Espinheiro. O jogo registra também essa derrota. Ao fechar e reabrir antes de entrar no portal, ele continuará derrotado e a saída estará liberada.

**A/D ou setas:** mover. **Espaço:** pular. **J:** atacar. **R:** retomar a tentativa. **N:** começar do zero. **G:** guias.

N substitui o progresso salvo por uma tentativa nova. Após concluir o trecho, escolher **Jogar novamente / R** também grava um início novo. Ao reabrir depois disso, o jogo não deve restaurar o checkpoint antigo.

## O que é salvo

- Checkpoint ativo ou inativo.
- Espinheiro já derrotado, quando essa derrota foi registrada com o checkpoint ativo e o jogador ainda vivo.
- Versão dos dados e identificação deste trecho, para conferir sua compatibilidade.

O jogador retorna com vida cheia. Vida parcial do inimigo, posição instantânea, golpes em andamento e dano recente não são salvos. O ponto de retorno é o altar conhecido do trecho, em x=470, y=574; o arquivo não fornece coordenadas livres.

## Como o jogo protege o salvamento

- Primeiro grava e fecha um arquivo temporário, depois troca o arquivo principal.
- Mantém uma cópia de segurança válida.
- Se o principal estiver inválido, tenta recuperar a cópia e informa **Progresso recuperado da cópia de segurança**.
- Se nenhum arquivo for válido, oferece uma tentativa nova sem travar.
- Valida versão, trecho, tipos e coerência dos dados. Também limita o tamanho lido.
- Se não conseguir gravar, informa isso no painel e mantém o progresso em memória durante aquela execução. O arquivo anterior continua disponível se a falha ocorrer antes da troca.

Não é necessário editar os arquivos para jogar. A pasta de dados é própria desta etapa: `%APPDATA%\AscensaoOlimpo_Testes\10_Progresso_Salvo`, no Windows. Os arquivos se chamam `progresso_v1.json` e `progresso_v1.json.bak`. Eles ficam separados do projeto e das etapas anteriores.

O salvamento funciona localmente neste computador. O ZIP da entrega contém o projeto e os relatórios, sem os arquivos de progresso usados nos testes.

## Organização e preservação

```
10_Progresso_Salvo/
├── Projeto/
├── LEIA-ME.md
├── Previa_Progresso_Carregado.png
├── Previa_Checkpoint_Salvo.png
├── Previa_Inimigo_Registrado.png
├── Verificacao_Salvamento.json
├── Verificacao_Reabertura.json
├── Verificacao_Automatico.json
├── Verificacao_Checkpoint.json
├── Recursos_preservados.json
└── 10_Progresso_Salvo.zip
```

Os scripts de movimento, ataques, dano, vida e detecção dos personagens, suas cenas e os PNGs foram preservados. As mudanças estão no componente de progresso, nos momentos em que o encontro salva e na indicação do painel. As etapas 01 a 09 e os projetos da Área de Trabalho não foram alterados.

## Verificação realizada

No Godot **4.7.2.stable.official.ed1daf0bf**, usando uma pasta de dados isolada em `work`, sem modificar salvamentos reais do usuário:

- Gravação e leitura dos dois indicadores de progresso.
- Uma segunda execução independente do Godot carregando o salvamento da primeira, restaurando checkpoint, vida cheia, inimigo derrotado e saída liberada.
- Ativação do checkpoint e derrota do inimigo gerando gravações automáticas reais.
- Arquivo principal corrompido recuperado e reparado a partir da cópia.
- Versão, trecho, tipos e combinações inválidas recusados sem travar.
- Falha de escrita simulada, com estado em memória e arquivo anterior preservados.
- Novo início limpando o checkpoint no principal e na cópia de segurança.
- Regressão do checkpoint, queda, retomada, segurança do retorno, conclusão e N.
- Prévias de salvamento e carregamento renderizadas e inspecionadas.

Resultado dos quatro testes: **PASSOU**, sem falhas.

Referências técnicas: [FileAccess](https://docs.godotengine.org/en/stable/classes/class_fileaccess.html) e [DirAccess](https://docs.godotengine.org/en/stable/classes/class_diraccess.html), documentação oficial do Godot.
