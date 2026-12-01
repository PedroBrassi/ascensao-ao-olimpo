# Ascensão ao Olimpo

Plataforma 2D de ação e exploração, feita na **Godot 4.7.2** como trabalho de **Computação Gráfica (Ciência da Computação, UNIFAL, 2026)**.

![Menu inicial](docs/imagens/01_menu.jpg)

## A premissa (sem spoilers)

Um raio de Zeus destrói a oficina onde um jovem artesão vivia com a mãe. A partir daí ele passa a ouvir uma voz que promete respostas: o caminho até o Olimpo atravessa os domínios de cinco deuses, e cada um guarda uma essência. São eles Afrodite, Ares, Hades, Poseidon e o próprio Zeus.

Cada deus vencido deixa com o herói um poder que vale até o fim da fase seguinte, e também cobra um preço. No fim da subida, a jornada pede **uma escolha**.

| | |
|---|---|
| ![Jardim dos Espelhos](docs/imagens/02_jardim.jpg) | ![Galeria dos Espelhos](docs/imagens/03_galeria_espelhos.jpg) |
| ![Arena de Ares](docs/imagens/04_arena_ares.jpg) | ![Margens do Estige](docs/imagens/05_estige.jpg) |
| ![Abismo de Atlântida](docs/imagens/06_abismo_poseidon.jpg) | ![Trono dos Céus](docs/imagens/07_zeus.jpg) |

## Como jogar

### Baixar a versão de entrega (v14)

| Sistema | Arquivo | SHA-256 |
|---|---|---|
| Windows 10/11 (64 bits) | `AscensaoAoOlimpo_Windows_v14_(FINAL).zip` | `5535925523d9c9a6811b2a404bc50780408062de165770c386d3d3b0df813322` |
| Linux x86_64 | `AscensaoAoOlimpo_Linux_v14.zip` | `da424e91e74991c29bb776c1c7a6f649e789961a39c2eb6e622112767bd10ea3` |

- Os dois ZIPs ficam na pasta `09_entrega_v14/` do Google Drive do projeto.
- **Link do Drive:** _(a preencher)_
- Lá também estão o `SHA256SUMS.txt` e o `BUILD.txt`, com o commit da build: `5612f0a`.

**Windows**
1. Extraia o ZIP.
2. Abra `AscensaoAoOlimpo_Windows/AscensaoAoOlimpo.exe`. Se o SmartScreen avisar, clique em "Mais informações" e depois em "Executar assim mesmo"; o executável não é assinado.

**Linux**
1. Extraia o ZIP.
2. Rode `./AscensaoAoOlimpo.x86_64`. Se o arquivo perder a permissão de execução, use antes `chmod +x AscensaoAoOlimpo.x86_64`.
3. Para criar um atalho no menu de aplicativos, use `./criar_atalho.sh`.

**Requisitos:**
- placa de vídeo com OpenGL 3.3 (o renderizador é o de Compatibilidade da Godot);
- cerca de 300 MB livres;
- teclado.

A janela abre em 1280×720.

### Controles

Os controles podem ser trocados em **Controles**, no menu ou na pausa.

| Ação | Teclas padrão |
|---|---|
| Mover | A / D ou ← / → |
| Pular (no ar, de novo = Salto da Maré, quando liberado) | Espaço, W ou ↑ |
| Atacar com a espada | J |
| Poder do deus vencido | K |
| Interagir (espelho, alavanca, registros) | E |
| Pausa (objetivo, selos, controles, reiniciar área) | Esc |
| Avançar texto / pular cena | Espaço ou Enter / Esc |

### Dificuldade e progresso

- **Novo jogo** pede a dificuldade, que vale para a jornada inteira:
  - **Fácil:** com dicas.
  - **Médio:** sem dicas, mas os avisos no chão continuam.
  - **Difícil:** chefes mais rápidos e dano dobrado.
- O jogo salva sozinho a cada área. **Continuar** volta à última área.
- Depois do final, Continuar vira **Rever o final**.
- O save fica em:
  - Windows: `%APPDATA%\AscensaoOlimpo`;
  - Linux: `~/.local/share/AscensaoOlimpo`.

## Abrir o projeto na Godot

1. Instale a **Godot 4.7.2 stable** (versão padrão, não a .NET).
2. Na Godot, use **Importar** e escolha `Projeto/project.godot`. Na primeira vez a importação dos assets leva alguns minutos.
3. F5 roda o jogo a partir do menu (`cenas/menu_inicial.tscn`). F6 roda a cena aberta.
4. No Windows, `abrir_editor.bat` e `jogar.bat` fazem o mesmo. Eles procuram a Godot na variável `GODOT`, depois no `PATH`.

Atalhos de desenvolvimento só funcionam pelo editor: F9 dá uma essência, G mostra as guias, N apaga o progresso e R reinicia.

## Documentação

| Documento | Conteúdo |
|---|---|
| [docs/ESTRUTURA.md](docs/ESTRUTURA.md) | Mapa das pastas, das cenas e dos scripts |
| [docs/JOGO.md](docs/JOGO.md) | Fluxo da campanha, combate, poderes, enigmas e finais |
| [docs/SISTEMAS.md](docs/SISTEMAS.md) | Saves e retomada, tentativas, dificuldade, HUD, áudio e controles |
| [docs/TESTES.md](docs/TESTES.md) | Como rodar os 191 testes automatizados e o que cada grupo cobre |
| [docs/ARTE_E_ASSETS.md](docs/ARTE_E_ASSETS.md) | Fluxo ComfyUI → Tripo AI → Blender → Godot, o que é sprite e o que é 3D, autoria e fontes |
| [docs/ENTREGA_E_MANUTENCAO.md](docs/ENTREGA_E_MANUTENCAO.md) | Exportar Windows/Linux, versão distribuída, hashes, verificação humana × automatizada |
| [docs/APRESENTACAO.md](docs/APRESENTACAO.md) | Roteiro de 5–7 minutos para a apresentação |
| [docs/PROMPTS.md](docs/PROMPTS.md) | Registro de prompts, seeds e configurações de toda a arte e áudio gerados |
| [README_AGENTS.md](README_AGENTS.md) | Diário técnico completo: decisões, rodadas e validações, para quem continuar o projeto |

## Equipe

Trabalho em grupo de Computação Gráfica, UNIFAL.

| Integrante | Papel registrado no projeto |
|---|---|
| Pedro Brassi | Programação, integração e builds |
| Aurélio | Arte e efeitos sonoros |
| Julia | Documentação, interface e validação |

Os papéis foram registrados no início do projeto. A confirmação dos nomes completos fica pendente.

Desenvolvimento assistido por IA: Claude (Anthropic) em programação, ferramentas e testes, com aprovação humana de cada etapa. O registro está em `README_AGENTS.md`.

## Créditos de assets e ferramentas

- **Motor:** Godot Engine 4.7.2 (MIT).
- **Personagens:** modelos gerados e riggados no **Tripo AI** (studio.tripo3d.ai) pelo grupo. As animações foram renderizadas como sprites no **Blender 5.2/5.3** (`ferramentas/sprites`).
- **Cenários, ilustrações, interface e ícone:** gerados localmente no **ComfyUI** com o **Flux 3 Klein**, depois recortados e ajustados por scripts em `ferramentas/cenarios`. Prompts e seeds estão em `docs/PROMPTS.md`.
- **Modelos 3D no jogo** (portões, grades, parede da antecâmara, espelho): modelagem procedural no Blender (`ferramentas/cenarios/*_blender.py`).
- **Músicas:** ACE-Step 1.5 no ComfyUI. **Efeitos sonoros:** síntese própria em numpy + ffmpeg (`ferramentas/audio`).
- **Fontes:** Cinzel e Alegreya Sans, SIL Open Font License. As licenças estão em `Projeto/assets/fontes/` e vão junto no jogo exportado.
- **História:** baseada no pré-projeto e na história completa do grupo (`Pre_Projeto.pdf` e `Historia_Completa.pdf`, na pasta `_doc_base_` do Drive).

## Estrutura do repositório

```
Projeto/            projeto Godot (abrir Projeto/project.godot)
ferramentas/        scripts de produção: sprites (Blender), cenários (ComfyUI/PIL), áudio, testes
producao/originais/ arte-fonte usada pelas ferramentas, fora do jogo e da exportação
docs/               documentação (e docs/imagens)
_testes/            os 11 protótipos incrementais (patrulha → menu e pausa), mantidos como histórico
```
