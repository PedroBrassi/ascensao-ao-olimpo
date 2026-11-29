extends RefCounted
## Peças 3D da fase de Poseidon (Tripo v017, aprovadas em 28/11) renderizadas na câmera do jogo por
## ferramentas/cenarios/tripo_render_v017.py e ajustadas de tom (tripo_ajustar_tom.py). Texturas importadas pela Godot
## (assets/cenario/poseidon/modelos3d/*.png, com .import) — entram no pacote exportado como as outras artes.
## Altar e plataformas curtas: travessia.gd. Portal de Atlântida: travessia.gd. Blocos da praia: onda_praia.gd.
## Casco, destroços e colunas: arena_chefe.gd (_pecas_praia).
## BASE: fração da altura do PNG onde fica a base do modelo (apoio no chão), medida no render.
const PASTA := "res://assets/cenario/poseidon/modelos3d/%s.png"
const BASE := {"coluna_quebrada": 0.980, "coluna_caida": 0.994, "casco_barco": 0.974, "destrocos_anforas": 0.817,
	"bloco_praia": 0.877, "portal_atlantida": 0.969}

static func tex(nome: String) -> Texture2D:
	return load(PASTA % nome)

## Sprite com o centro da base em `base` (coordenadas do pai) e a largura pedida na tela.
static func sprite(nome: String, base: Vector2, largura: float, espelhar: bool = false) -> Sprite2D:
	var t := tex(nome)
	var s := Sprite2D.new(); s.texture = t; s.name = "Peca_" + nome
	var k: float = largura / t.get_width(); s.scale = Vector2(-k if espelhar else k, k)
	s.offset = Vector2(0, (0.5 - float(BASE.get(nome, 1.0))) * t.get_height())
	s.position = base; return s
