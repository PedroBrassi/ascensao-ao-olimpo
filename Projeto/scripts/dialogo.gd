extends CanvasLayer
## Conversa curta dentro da cena (Santuário de Afrodite): caixa embaixo da tela com quem fala.
## falar([["afrodite", "texto"], ["voz", "texto"], ["heroi", "texto"]]) → await terminou.
## Espaço/Enter, a tecla de ataque ou a de interagir avançam (o 1º toque completa o texto); a tecla de pausa (Esc)
## pula a conversa inteira. A voz não tem nome: aparece só em violeta, com o sussurro do prólogo.
signal terminou(pulou: bool)

const QUEM := {
	"afrodite": ["AFRODITE", Color(1.0, 0.62, 0.8)],
	"ares": ["ARES", Color(1.0, 0.48, 0.3)],
	"hades": ["HADES", Color(0.62, 0.78, 1.0)],
	"poseidon": ["POSEIDON", Color(0.55, 0.88, 1.0)],
	"zeus": ["ZEUS", Color(1.0, 0.86, 0.45)],
	"cronos": ["CRONOS", Color(0.95, 0.45, 0.4)],
	"heroi": ["VOCÊ", Color(0.95, 0.78, 0.5)],
	"voz": ["", Color(0.82, 0.7, 1.0)],
	"voz_rotulo": ["VOZ", Color(0.82, 0.7, 1.0)]}   # da subida de Atlântida em diante: só "VOZ" (Cronos fica para o epílogo)
const VEL := 42.0  # caracteres por segundo

var ativo: bool = false
var falas: Array = []
var indice: int = -1
var pulou: bool = false
var _vis: float = 0.0
var _caixa: Panel
var _nome: Label
var _texto: Label
var _seta: Label
var _t: float = 0.0

func _ready() -> void:
	layer = 26; process_mode = Node.PROCESS_MODE_ALWAYS
	_caixa = Panel.new(); _caixa.position = Vector2(200, 566); _caixa.size = Vector2(880, 138)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.06, 0.04, 0.05, 0.9); sb.border_color = Color(0.85, 0.68, 0.4, 0.9)
	sb.set_border_width_all(2); sb.set_corner_radius_all(6); sb.shadow_color = Color(0, 0, 0, 0.5); sb.shadow_size = 8
	_caixa.add_theme_stylebox_override("panel", sb); add_child(_caixa)
	_nome = Label.new(); _nome.position = Vector2(26, 10); _nome.size = Vector2(400, 30)
	_nome.add_theme_font_override("font", UiEstilo.fonte_titulo(700)); _nome.add_theme_font_size_override("font_size", 20); _caixa.add_child(_nome)
	_texto = Label.new(); _texto.position = Vector2(26, 42); _texto.size = Vector2(828, 84)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _texto.add_theme_font_size_override("font_size", 22)
	_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0)); _texto.add_theme_constant_override("outline_size", 4); _caixa.add_child(_texto)
	_seta = Label.new(); _seta.text = "▼"; _seta.position = Vector2(846, 104); _seta.add_theme_font_size_override("font_size", 16)
	_seta.modulate = Color(0.95, 0.8, 0.5); _caixa.add_child(_seta)
	var dica := Label.new(); dica.position = Vector2(0, -26); dica.size = Vector2(880, 22); dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dica.text = "%s · avançar     %s · pular conversa" % [Controles.tecla("pular"), Controles.tecla("pausa")]
	dica.add_theme_font_size_override("font_size", 14); dica.modulate = Color(1, 1, 1, 0.6)
	dica.add_theme_color_override("font_outline_color", Color(0, 0, 0)); dica.add_theme_constant_override("outline_size", 4); _caixa.add_child(dica)
	visible = false

func falar(lista: Array) -> void:
	falas = lista; indice = -1; pulou = false; ativo = true; visible = true
	_caixa.modulate.a = 0.0; create_tween().tween_property(_caixa, "modulate:a", 1.0, 0.2)
	_proxima()

func _proxima() -> void:
	indice += 1
	if indice >= falas.size():
		_fechar(); return
	var q: String = falas[indice][0]
	_nome.text = QUEM[q][0]; _nome.modulate = QUEM[q][1]
	_texto.text = falas[indice][1]; _texto.visible_characters = 0; _vis = 0.0
	_texto.add_theme_color_override("font_color", QUEM[q][1] if q.begins_with("voz") else Color(0.97, 0.94, 0.9))
	if q.begins_with("voz"):  # sussurro do prólogo
		Audio.tocar("correntes_afundar", -16.0, 0.0); Audio.tocar("raio_dissipar", -20.0, 0.0)
	else:
		Audio.tocar("ui_navegar", -10.0, 0.05)

func _fechar() -> void:
	ativo = false
	var tw := create_tween(); tw.tween_property(_caixa, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func(): visible = false)
	terminou.emit(pulou)

func completo() -> bool:
	return _texto.visible_characters < 0 or _texto.visible_characters >= _texto.get_total_character_count()

func avancar() -> void:
	if not ativo: return
	if not completo(): _texto.visible_characters = -1
	else: _proxima()

func pular() -> void:
	if not ativo: return
	pulou = true; _fechar()

func _process(delta: float) -> void:
	_t += delta
	if not ativo: return
	if not completo():
		_vis += delta * VEL; _texto.visible_characters = int(_vis)
	_seta.visible = completo(); _seta.position.y = 104 + 3.0 * sin(_t * 6.0)

func _input(ev: InputEvent) -> void:
	if not ativo or ev.is_echo() or not ev.is_pressed(): return
	if ev.is_action("pausa"):
		pular(); get_viewport().set_input_as_handled()
	elif ev.is_action("ui_accept") or ev.is_action("pular") or ev.is_action("atacar") or ev.is_action("interagir"):
		avancar(); get_viewport().set_input_as_handled()
