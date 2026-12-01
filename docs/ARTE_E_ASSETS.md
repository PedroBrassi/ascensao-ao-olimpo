# Arte e assets: como foram feitos

Todo prompt, seed, modelo e parâmetro está registrado em [PROMPTS.md](PROMPTS.md). Este documento descreve o fluxo e diz de onde veio cada tipo de asset.

## Fluxo geral

```
                ┌──────────────────────── 2D ────────────────────────┐
ComfyUI (Flux 3 Klein, local) ──► recorte / camadas / ajuste (PIL, ferramentas/cenarios) ──► Projeto/assets/cenario, historia, interface, portais
        │
        └─ referências e vistas limpas ─► Tripo AI (modelo 3D, rig Mixamo, animações)
                                               │ .glb
                                               ▼
                         Blender 5.x sem janela (ferramentas/sprites/render_sprites.py)
                         câmera ortográfica lateral, 256×256, 12 fps, luz de 3 pontos
                                               │ PNG RGBA por quadro
                                               ▼
                         pack_godot.py ─► SpriteFrames (personagem.tres) ─► Projeto/assets/characters
Blender procedural (ferramentas/cenarios/*_blender.py) ─► .glb ─► Projeto/assets/modelos (3D em tempo de execução)
Godot 4.7.2: shaders, partículas, iluminação 2D, SubViewport 3D, composição das camadas
```

O ComfyUI roda no notebook do grupo (RTX 3070). Os pedidos são enviados por uma fila de arquivos (`ferramentas/cenarios/fila_comfy.py`), e as saídas ficam em `ComfyUI/output/Ascensao_*`.

## Três tipos de imagem no jogo

### 1. Sprites renderizados de modelos 3D (Tripo → Blender)

Tudo que anda e luta é **sprite pré-renderizado** de um modelo 3D. Nada disso é desenhado à mão.

| Personagem | Pasta em `assets/characters/` | Modelo | Observação |
|---|---|---|---|
| Herói (forma mortal) | `protagonista` | Tripo, 17/11, com espada | 7 animações (parado, andar, correr, pular, atacar, dano, derrota) |
| Herói com poder de Hades | `protagonista_hades` | + ombreira, braçadeira e espada serrilhada (Tripo, lote 1 de 29/11) | `acessorios_hades.py` |
| Herói com poder de Poseidon | `protagonista_poseidon` | + caneleira-barbatana e espada da maré (Tripo, reforma v002) | `acessorios_poseidon.py` |
| Afrodite, Ares, Hades, Zeus | `afrodite`, `ares`, `hades`, `zeus` | Tripo, 18/11, com armas (crescente, lança e escudo, machado, cajado) | Poses de ataque próprias: `poses_ares/hades/zeus.py` |
| Poseidon | `poseidon_reforma2` | Tripo, 18/11, com tridente **v002** (dentes afinados por `tridente_afinar.py`, sem créditos novos) | Aprovado em 29/11 |
| Inimigos comuns | `inimigo_ares`, `inimigo_hades`, `inimigo_poseidon`, `inimigo_zeus` | Tripo, a partir de conceitos do ComfyUI | Espartano de brasa, alma acorrentada, afogado e sentinela |
| Espinheiro Encantado | `espinheiro_encantado` | — | **Exceção:** é uma spritesheet 2D (`idle_v04`, `walk_v01`) herdada dos protótipos `_testes/01–02`. Segundo `decisoes_de_jogo.md`, foi feita no pipeline 2D auxiliar (CG_Dev/Wan2.2) |

As **peças das Ruínas e da Travessia** de Poseidon também são sprites de modelos 3D: 9 peças Tripo v017 renderizadas na câmera do jogo por `tripo_render_v017.py`, em `assets/cenario/poseidon/modelos3d/`.

**Como o render funciona** (`render_sprites.py`):
- câmera ortográfica fixa e pés a 16 px da base;
- deslocamento do quadril anulado, para a animação ficar no lugar;
- arma encaixada no punho, com o eixo do cabo detectado por PCA;
- luz de 3 pontos.

No jogo, o shader `essencia.gdshader` dá a cada sprite um contorno fino, um realce leve, as marcas das essências e o piscar de dano.

### 2. Modelos 3D em tempo de execução (Blender → Godot)

São modelos `.glb` que a Godot desenha em 3D dentro da cena 2D (Node3D, câmera própria ou SubViewport). Todos são **modelagem procedural em Python no Blender**, sem Tripo:

| Modelo | Uso | Gerado por |
|---|---|---|
| `portao_ares.glb` | Portão da saída dos Portões de Ares | `portao_ares_blender.py` |
| `grade_s41.glb` | Grade dos Portões no cenário s41: 10 barras, faixas de bronze, ferrolho | `portao_ares_blender.py` → `grade_s41()` |
| `antecamara_parede.glb` | Parede da antecâmara: seteira, engrenagem, polias, trilhos, grade | `portao_ares_blender.py` |
| `grade_olimpo.glb` | Grade dourada do Portal do Olimpo | `portao_olimpo_blender.py` |
| `espelho_galeria.glb` + textura extraída | Espelho giratório da Galeria (SubViewport ortográfico) | `espelho_v009_blender.py` |

Também são 3D em tempo de execução, feitos com shaders e malhas da Godot:
- a **muralha de fogo** dos Portões (`muralha_fogo_3d.gd`, `chama_3d`/`brasas_3d`/`fumaca_3d.gdshader`);
- os **braseiros**, que usam o mesmo desenho em 2D (`chama_2d.gdshader`).

### 3. Ilustrações e cenários 2D (ComfyUI → Godot)

| Tipo | Pasta | Como |
|---|---|---|
| Cenários em camadas (céu, meio e frente, com paralaxe) | `assets/cenario/<fase>/` | Flux 3 Klein. Fundo verde ou magenta recortado por `recortar_magenta.py`, franjas limpas por `limpar_franjas.py`, camadas montadas por `processar_camadas.py` e scripts por rodada (`*_camadas.py`) |
| Objetos e plataformas | `assets/cenario/<fase>/` | Gerados isolados e recortados (postes e alavanca do Estige, atril, braseiro, cacos…) |
| Portais | `assets/portais/<deus>/` | Emblema, folhas esquerda/direita e moldura, que abrem em código |
| Ilustrações da história | `assets/historia/` | Abertura (a1–a4), epílogo (e2–e7 em `_v14`), fundos do menu depois do final. O `e5` recebeu a cor da roupa do herói por recolorização determinística (`e5_roupa_marrom.py`) |
| Interface | `assets/interface/` | Kit da HUD v001 (botões, painéis, selos), com o tema montado em `ui_estilo.gd` |
| Ícone | `Projeto/icone.png` / `.ico` | ComfyUI, `icone_v001.json`, seed 97 |

A arte-fonte que as ferramentas ainda leem fica em `producao/originais/`: camadas antigas de Ares, Hades e Poseidon e os epílogos originais.

## Áudio

- **Músicas (8):** ACE-Step 1.5 turbo no ComfyUI (`ferramentas/audio/faixas_v002.json`, `musica_comfy.py`, `processar_musica.py`), com instrumentos gregos (lira, buzuki, duduk) e coro sem palavras.
- **Efeitos (44) e ambientes:** síntese própria e determinística em numpy + ffmpeg (`sfx.py`, `sfx_<deus>.py` para cada fase, `ambiente.py`), nivelados por `nivelar_sfx.py`. Nenhum efeito vem de banco de sons de terceiros.

## Autoria e fontes

| Item | Autoria / fonte | Licença ou observação |
|---|---|---|
| Código GDScript, shaders e ferramentas | Equipe; código escrito com assistência do Claude (Anthropic) e aprovado pela equipe | Repositório do grupo |
| Modelos de personagem | Gerados pela equipe no Tripo AI (conta do grupo); IDs dos modelos em `PROMPTS.md` | Termos do Tripo AI |
| Imagens geradas | ComfyUI + Flux 3 Klein, rodando localmente; prompts e seeds em `PROMPTS.md` | Saídas de modelo generativo, curadas e editadas pela equipe |
| Modelos procedurais e render de sprites | Scripts do Blender da equipe | — |
| Músicas | ACE-Step 1.5 (local) | Saídas de modelo generativo |
| Efeitos sonoros | Síntese própria | — |
| Fontes | Cinzel, Alegreya Sans | SIL OFL 1.1, licenças junto das fontes e no export |
| História | `Pre_Projeto.pdf`, `Historia_Completa.pdf` (equipe) | Drive `_doc_base_` |

## Onde ficam as versões

No Drive, cada pasta tem um `aprovado/` com a cópia exata do que está no jogo. As versões intermediárias ficam em `vNNN_*`, e as substituídas, em `_arquivo/`. A regra completa está no `README_ORGANIZACAO.md` do Drive.
