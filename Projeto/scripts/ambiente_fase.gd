extends Node2D
## Assinatura visual e sonora de cada fase (decorativa: nunca parece perigo).
## Uso: var a := Node2D.new(); a.set_script(load("res://scripts/ambiente_fase.gd")); a.modo = "ares"; add_child(a)
##  ares     brasas finas subindo (laranja, pequenas, sem forma de área) + crepitação baixa; `forja` concentra na forja.
##  hades    névoa baixa esverdeada rolando ATRÁS dos personagens + água escura, gotas e correntes distantes.
##  poseidon respingos/espuma cinza-claros junto às bordas (sem contorno escuro: a onda perigosa tem) + mar ao fundo.
##  zeus     nuvens lentas atravessando o fundo + trovões distantes (estrondo grave abafado, clarão frio e fraco,
##           diferente do aviso agudo e da marca amarela do raio). `trovoes = false` nas arenas com raio de verdade.
## Afrodite: as pétalas acompanham o feixe do espelho (espelho_luz.gd).
@export var modo: String = ""
@export var forja: Rect2 = Rect2()           # Ares: área da forja (brasas mais densas)
@export var bordas: Array = []                 # Poseidon: pontos [x, y] onde a água encosta
@export var trovoes: bool = true
const TELA := Vector2(1280, 720)
var _t: float = 0.0
var _prox_trovao: float = 6.0
var _clarao: float = 0.0
var _nevoas: Array = []
var _nuvens: Array = []

func _ready() -> void:
	match modo:
		"ares":
			z_index = -5
			_brasas(Rect2(0, 540, TELA.x, 40), 30, 0.6)
			if forja.size != Vector2.ZERO: _brasas(forja, 55, 1.3)
			Audio.ambiente("amb_ares_brasas", -20.0)
		"hades":
			z_index = -4
			for k in 2: _nevoas.append(_camada_nevoa(k))
			Audio.ambiente("amb_hades_estige", -17.0)
		"poseidon":
			z_index = 3
			for b in bordas: _respingos(Vector2(b[0], b[1]))
			Audio.ambiente("amb_poseidon_mar", -17.0)
		"zeus":
			z_index = -6
			var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
			var tex := GradientTexture2D.new(); tex.gradient = g; tex.fill = GradientTexture2D.FILL_RADIAL; tex.fill_from = Vector2(0.5, 0.5); tex.fill_to = Vector2(1.0, 0.5); tex.width = 256; tex.height = 128
			for k in 7:
				var s := Sprite2D.new(); s.texture = tex; s.modulate = Color(0.85, 0.85, 0.95, 0.35)
				s.scale = Vector2(2.2 + k * 0.35, 1.2 + (k % 3) * 0.3); s.position = Vector2(k * 210.0, 120.0 + (k * 97) % 260)
				add_child(s); _nuvens.append([s, 8.0 + (k % 4) * 4.0])
			Audio.ambiente("", 0.0)
		_:
			Audio.ambiente("", 0.0)

func _exit_tree() -> void:
	if modo in ["ares", "hades", "poseidon"]: Audio.ambiente("", 0.0)

func _brasas(r: Rect2, quant: int, forca: float) -> void:
	var p := CPUParticles2D.new(); p.position = r.get_center(); p.amount = quant; p.lifetime = 3.5; p.preprocess = 3.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; p.emission_rect_extents = r.size / 2
	p.direction = Vector2(0, -1); p.spread = 20; p.gravity = Vector2(6, -25); p.initial_velocity_min = 20; p.initial_velocity_max = 55 * forca
	p.scale_amount_min = 2.0; p.scale_amount_max = 4.0
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 0.75, 0.3, 0.0), Color(1, 0.6, 0.2, 0.9), Color(0.9, 0.25, 0.05, 0.0)]); g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	p.color_ramp = g
	add_child(p)

func _camada_nevoa(k: int) -> Sprite2D:
	var n := FastNoiseLite.new(); n.seed = 7 + k; n.frequency = 0.012; n.fractal_octaves = 3
	var tex := NoiseTexture2D.new(); tex.width = 640; tex.height = 96; tex.seamless = true; tex.noise = n
	var g := Gradient.new(); g.colors = PackedColorArray([Color(0.62, 0.72, 0.76, 0.0), Color(0.62, 0.72, 0.76, 0.5)])  # névoa fria e cinza: o verde vivo fica só para perigos; g.offsets = PackedFloat32Array([0.35, 1.0])
	tex.color_ramp = g
	var s := Sprite2D.new(); s.texture = tex; s.centered = false; s.region_enabled = true; s.region_rect = Rect2(0, 0, 1280 * 2, 96)
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var yc: float = get_parent().y_chao if "y_chao" in get_parent() else 574.0
	s.position = Vector2(0, yc - 104 + k * 34); s.scale = Vector2(1.0, 1.2); s.modulate = Color(1, 1, 1, 0.55 - k * 0.15)
	add_child(s); return s

func _respingos(c: Vector2) -> void:
	var p := CPUParticles2D.new(); p.position = c; p.amount = 14; p.lifetime = 1.0; p.preprocess = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; p.emission_rect_extents = Vector2(14, 2)
	p.direction = Vector2(0, -1); p.spread = 45; p.gravity = Vector2(0, 300); p.initial_velocity_min = 50; p.initial_velocity_max = 110
	p.scale_amount_min = 2.5; p.scale_amount_max = 5.0
	var g := Gradient.new(); g.colors = PackedColorArray([Color(0.92, 0.97, 1.0, 0.85), Color(0.75, 0.88, 0.98, 0.0)]); p.color_ramp = g
	add_child(p)

func _process(d: float) -> void:
	_t += d
	for i in _nevoas.size():  # névoa rola devagar (camadas em velocidades diferentes)
		var s: Sprite2D = _nevoas[i]; s.region_rect.position.x = fmod(_t * (10.0 + i * 7.0), 640.0)
	for nv in _nuvens:
		var s: Sprite2D = nv[0]; s.position.x += nv[1] * d
		if s.position.x > TELA.x + 300: s.position.x = -300
	if modo == "zeus" and trovoes:
		_prox_trovao -= d
		if _prox_trovao <= 0.0:
			_prox_trovao = randf_range(8.0, 15.0); _clarao = 1.0
			Audio.tocar("amb_zeus_trovao", -10.0, 0.08)
	if _clarao > 0.0:
		_clarao = maxf(_clarao - d * 1.6, 0.0); queue_redraw()

func _draw() -> void:
	if _clarao > 0.0:  # trovão AMBIENTE: só no alto do céu, violeta-acinzentado e difuso, com um raio fino e distante
		# (o raio que fere é azul-elétrico, cai até o chão, tem marca, som agudo de carga e estalo seco)
		for i in 6:
			draw_rect(Rect2(-50, -50 + i * 45, TELA.x + 100, 45), Color(0.78, 0.74, 0.95, 0.09 * _clarao * (1.0 - i / 6.0)))
		if _clarao > 0.55:
			var rng := RandomNumberGenerator.new(); rng.seed = int(_prox_trovao * 1000.0)
			var x0: float = rng.randf_range(150, 1130); var pts := PackedVector2Array([Vector2(x0, 0)])
			for i in 6: pts.append(Vector2(x0 + rng.randf_range(-25, 25), 30.0 + i * 28.0))
			draw_polyline(pts, Color(0.85, 0.8, 1.0, 0.35 * (_clarao - 0.55) / 0.45), 1.5, true)
