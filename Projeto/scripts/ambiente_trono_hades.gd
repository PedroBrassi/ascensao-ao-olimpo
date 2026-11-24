extends Node2D
## Câmara do trono de Hades: entrar num salão alto e escuro, com luz localizada.
## - colunas altas em silhueta nas bordas (na frente), vinheta forte
## - poças de luz fria: no trono (ponto focal atrás de Hades) e na faixa de combate
## - chamas espectrais azuladas animadas nos braseiros (o verde fica para os ataques)
## - poeira de cinza caindo devagar
const TELA := Vector2(1280, 720)
@export var braseiros: Array = [Vector2(314, 300), Vector2(476, 312), Vector2(802, 312), Vector2(972, 298)]
var _t := 0.0
var _halo: GradientTexture2D
var _cinzas: Array = []
var _luz: Node2D

func _ready() -> void:
	z_index = -8
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_halo = GradientTexture2D.new(); _halo.gradient = g; _halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5); _halo.fill_to = Vector2(1.0, 0.5); _halo.width = 128; _halo.height = 128
	for i in 30: _cinzas.append([Vector2(randf() * TELA.x, randf() * 560.0), randf() * TAU, randf_range(0.6, 1.4)])
	_luz = Node2D.new(); var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _luz.material = mat
	_luz.draw.connect(_desenhar_luz); add_child(_luz)
	var sh: Shader = load("res://shaders/fogo.gdshader")
	for i in braseiros.size():
		var c := ColorRect.new(); c.size = Vector2(44, 64); c.position = braseiros[i] - Vector2(22, 60); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("semente", i * 5.3); m.set_shader_parameter("velocidade", 1.2)
		m.set_shader_parameter("cor_borda", Color(0.05, 0.15, 0.3)); m.set_shader_parameter("cor_meio", Color(0.3, 0.6, 0.9)); m.set_shader_parameter("cor_miolo", Color(0.85, 0.95, 1.0))
		c.material = m; add_child(c)
	var vin := Node2D.new(); vin.z_index = 19; vin.draw.connect(func(): _desenhar_moldura(vin)); add_child(vin)  # 19 relativo a -8 = 11: na frente da camada de frente

func _process(dt: float) -> void:
	_t += dt; queue_redraw(); _luz.queue_redraw()

func _draw() -> void:
	for m in _cinzas:  # cinzas caindo
		var p: Vector2 = m[0] + Vector2(sin(_t * 0.4 + m[1]) * 10.0, fmod(_t * 12.0 * m[2], 560.0)); p.y = fmod(p.y, 560.0)
		draw_rect(Rect2(p, Vector2(2, 2) * m[2]), Color(0.7, 0.75, 0.8, 0.25))

func _desenhar_luz() -> void:
	var resp: float = 0.9 + 0.1 * sin(_t * 0.8)
	_luz.draw_texture_rect(_halo, Rect2(Vector2(640 - 220, 60), Vector2(440, 380)), false, Color(0.2, 0.27, 0.38, 0.45 * resp))   # trono
	_luz.draw_texture_rect(_halo, Rect2(Vector2(640 - 460, 470), Vector2(920, 180)), false, Color(0.14, 0.17, 0.24, 0.5))          # faixa de combate
	for b in braseiros:
		var tr: float = 0.85 + 0.15 * sin(_t * 7.0 + b.x) * sin(_t * 4.3 + b.y)
		_luz.draw_texture_rect(_halo, Rect2(b - Vector2(70, 90) * tr, Vector2(140, 150) * tr), false, Color(0.15, 0.3, 0.45, 0.6))

func _desenhar_moldura(no: Node2D) -> void:
	# colunas altas em silhueta nas bordas, com fio de luz fria na aresta interna
	for lado in [0, 1]:
		var x0: float = 0.0 if lado == 0 else TELA.x - 86.0
		no.draw_rect(Rect2(x0, 0, 86, TELA.y), Color(0.02, 0.025, 0.035, 0.92))
		no.draw_rect(Rect2(x0 + (78.0 if lado == 0 else 0.0), 0, 8, TELA.y), Color(0.05, 0.06, 0.08, 0.95))
		var xa: float = x0 + (86.0 if lado == 0 else 0.0)
		no.draw_line(Vector2(xa, 0), Vector2(xa, TELA.y), Color(0.45, 0.6, 0.8, 0.35), 2.0)
	# vinheta: cantos escuros
	for k in 6:
		var a: float = 0.06
		no.draw_rect(Rect2(0, 0, TELA.x, 40 - k * 6), Color(0, 0, 0, a))
