class_name UiEstilo
## Identidade visual da interface: fontes (Cinzel para títulos, Alegreya Sans para texto),
## botões com a placa de mármore e ouro, cores. Usado pela HUD, pausa, menu e telas de resultado.

const OURO := Color(1.0, 0.86, 0.55)
const CREME := Color(0.96, 0.94, 0.88)
const SOMBRA := Color(0, 0, 0, 0.75)

static var _tema: Theme

static func fonte_titulo(peso: int = 700) -> FontVariation:
	var f := FontVariation.new(); f.base_font = load("res://assets/fontes/Cinzel.ttf")
	f.variation_opentype = {"wght": peso}
	return f

static func fonte_texto() -> Font:
	return load("res://assets/fontes/AlegreyaSans-Medium.ttf")

static func tema() -> Theme:
	if _tema: return _tema
	var t := Theme.new()
	t.default_font = fonte_texto(); t.default_font_size = 20
	t.set_color("font_color", "Label", CREME)
	t.set_color("font_shadow_color", "Label", SOMBRA)
	t.set_constant("shadow_offset_x", "Label", 2); t.set_constant("shadow_offset_y", "Label", 2)
	var tex: Texture2D = load("res://assets/interface/botao_pequeno.png")
	for estado in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxTexture.new(); sb.texture = tex
		sb.texture_margin_left = 34; sb.texture_margin_right = 34; sb.texture_margin_top = 14; sb.texture_margin_bottom = 14
		sb.content_margin_left = 30; sb.content_margin_right = 30; sb.content_margin_top = 6; sb.content_margin_bottom = 6
		match estado:
			"hover", "focus": sb.modulate_color = Color(1.25, 1.15, 0.9)
			"pressed": sb.modulate_color = Color(0.8, 0.75, 0.65)
			"disabled": sb.modulate_color = Color(0.5, 0.5, 0.5, 0.8)
		t.set_stylebox(estado, "Button", sb)
	t.set_font("font", "Button", fonte_titulo(700)); t.set_font_size("font_size", "Button", 20)
	t.set_color("font_color", "Button", CREME); t.set_color("font_hover_color", "Button", OURO)
	t.set_color("font_focus_color", "Button", OURO); t.set_color("font_pressed_color", "Button", Color(0.9, 0.8, 0.6))
	t.set_color("font_disabled_color", "Button", Color(0.6, 0.6, 0.6))
	_tema = t
	return t

static func rotulo_titulo(texto: String, tamanho: int = 30) -> Label:
	var l := Label.new(); l.text = texto
	l.add_theme_font_override("font", fonte_titulo(700)); l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", OURO)
	return l

static func painel(pequeno: bool = false) -> Panel:
	var p := Panel.new(); var sb := StyleBoxTexture.new()
	if pequeno:  # objetivo e caixas pequenas: borda fina
		sb.texture = load("res://assets/interface/painel_pequeno.png")
		sb.texture_margin_left = 22; sb.texture_margin_right = 22; sb.texture_margin_top = 20; sb.texture_margin_bottom = 20
	else:
		sb.texture = load("res://assets/interface/painel.png")
		sb.texture_margin_left = 48; sb.texture_margin_right = 48; sb.texture_margin_top = 44; sb.texture_margin_bottom = 44
	p.add_theme_stylebox_override("panel", sb)
	return p
