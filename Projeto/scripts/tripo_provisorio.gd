extends RefCounted
## Modelos provisórios do Tripo (v017) renderizados na câmera do jogo (ferramentas/cenarios/tripo_render_v017.py).
## Só aparecem com a variável de ambiente TRIPO_V017=1 — revisão antes/depois; a arte final não muda até a aprovação.
## BASE: fração da altura do PNG onde fica a base do modelo (apoio no chão), medida no render.
const PASTA := "res://assets/cenario/poseidon/tripo_v017/%s.png"
const BASE := {"coluna_quebrada": 0.980, "coluna_caida": 0.994, "casco_barco": 0.974, "destrocos_anforas": 0.817,
	"bloco_praia": 0.877, "portal_atlantida": 0.969}

static func ativo() -> bool:
	return OS.get_environment("TRIPO_V017") != ""

static func tex(nome: String) -> Texture2D:
	if not ativo(): return null
	var img := Image.load_from_file(ProjectSettings.globalize_path(PASTA % nome))
	return ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null

## Sprite com o centro da base em `base` (coordenadas do pai) e a largura pedida na tela.
static func sprite(nome: String, base: Vector2, largura: float, espelhar: bool = false) -> Sprite2D:
	var t := tex(nome)
	if t == null: return null
	var s := Sprite2D.new(); s.texture = t; s.name = "Tripo_" + nome
	var k: float = largura / t.get_width(); s.scale = Vector2(-k if espelhar else k, k)
	s.offset = Vector2(0, (0.5 - float(BASE.get(nome, 1.0))) * t.get_height())
	s.position = base; return s
