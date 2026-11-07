# Teste 02 — Espinheiro na fase de Afrodite

## Abrir e testar

1. No gerenciador de projetos do Godot 4.7.2, escolha **Importar** e selecione `Projeto/project.godot` desta pasta.
2. Abra o projeto e pressione **F5**. Para rodar somente a cena, abra `cenas/teste_afrodite.tscn` e pressione **F6**.
3. Observe a patrulha por pelo menos 20 segundos. O Espinheiro deve permanecer apoiado, virar nas duas marcas e pausar por 1 segundo em cada extremidade.
4. Use **A/D ou as setas** para aproximar o jogador provisório. Use **Espaço** para pular. W ou seta para cima também pulam.
5. Use **G** para ocultar ou mostrar as guias. Use **R** para reiniciar o teste inteiro. Se o jogador cair da plataforma, ele retorna automaticamente, sem perda de vida.

## O que avaliar

- **Tamanho:** o jogador provisório tem 32 × 64 px, iguais às medidas do protótipo anterior. O corpo físico do Espinheiro tem 100 × 135 px; visualmente ele fica aproximadamente duas vezes mais alto. A escala aprovada da etapa 01 foi mantida. Essa proporção ainda precisa da sua avaliação, especialmente quando a arte definitiva do jogador estiver disponível.
- **Pés:** conferir tanto a caminhada quanto a pausa. A correção de apoio por quadro permanece ativa.
- **Leitura no cenário:** conferir se a silhueta do Espinheiro se destaca das flores, colunas e árvores. O comando G ajuda a avaliar sem as linhas do teste.
- **Percurso:** o centro fica em x=760, com extremos em x=610 e x=910. O alcance continua sendo ±150 px e a velocidade 45 px/s.
- **Plataforma:** a colisão vai de x=206 a x=1103, com superfície em y=574. O corpo do inimigo permanece inteiro sobre ela; na extremidade direita, ainda há aproximadamente 143 px de margem física.

## Conteúdo desta etapa

É um trecho de teste novo, montado com os cinco fundos e o piso já existentes de Afrodite. Não foi encontrada uma fase de Afrodite montada no projeto atual. A composição usa a resolução lógica de 1280 × 720, com uma janela inicial de 1152 × 648.

O jogador é a referência retangular do protótipo anterior, com um controlador de movimento e salto isolado para este teste. A arte definitiva do jogador não foi encontrada nas pastas consultadas. A movimentação usa as velocidades e os parâmetros de salto do protótipo, sem importar seus componentes de vida e dano.

O jogador e o inimigo colidem com o cenário, mas passam um pelo outro nesta etapa. Ainda não há combate, dano, detecção ou perseguição. A patrulha fica segura pela posição dos limites sobre esta plataforma; o inimigo ainda não detecta precipícios automaticamente. Não leve esses mesmos limites para uma plataforma menor sem reajustá-los.

## Organização

```
02_Espinheiro_na_Fase/
├── LEIA-ME.md
├── Previa_Afrodite.png
├── Verificacao.json
├── Recursos_preservados.json
├── 02_Espinheiro_na_Fase.zip
└── Projeto/
    ├── project.godot
    ├── cenas/
    ├── scripts/
    └── assets/
```

O ZIP contém esta etapa, sem o cache `.godot` e sem incluir a si mesmo. O Godot recria o cache ao importar. Use uma única cópia do projeto para evitar abrir versões diferentes por engano.

A etapa `01_Patrulha_Espinheiro` aprovada permanece preservada. Os projetos e recursos da Área de Trabalho também não foram alterados.

## Verificação realizada

Executado no Godot **4.7.2.stable.official.ed1daf0bf**:

- 1.814 passos de física, equivalentes a 30,23 segundos a 60 Hz.
- Quatro pausas completas com duração de 1 segundo.
- Os dois limites foram alcançados, sem sair da plataforma.
- Colisão com o piso e apoio visual dos pés verificados ao longo do teste.
- Velocidade, animações e orientação da patrulha verificadas.
- Movimento, salto, aterrissagem e retorno após queda do jogador verificados.
- Mostrar/ocultar guias e reinício da cena verificados.
- Cena renderizada e inspecionada visualmente em `Previa_Afrodite.png`.
- O script da patrulha é idêntico ao aprovado. Os PNGs do inimigo e do cenário foram copiados sem alteração; o inventário registra suas origens e assinaturas para conferência.

Resultado automático: **PASSOU**, sem falhas nos testes de comportamento. A proporção dos personagens e a leitura artística aguardam sua avaliação visual.
