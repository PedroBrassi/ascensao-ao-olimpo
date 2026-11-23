extends Node
## Sensação de impacto (autoload "Efeitos"): pausa curta no acerto, tremor de câmera e faíscas.
## Funciona em qualquer cena; o tremor usa a Camera2D atual se houver.

var _tremor: float = 0.0
var _forca_tremor: float = 0.0
var _pausado: bool = false

func impacto(pos: Vector2, cor: Color, forte: bool = false) -> void:
	faiscas(pos, cor, 22 if forte else 14)
	tremer(9.0 if forte else 4.0, 0.25 if forte else 0.12)
	pausa_de_impacto(0.09 if forte else 0.05)

func pausa_de_impacto(duracao: float) -> void:
	if _pausado: return
	_pausado = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(duracao, true, false, true).timeout
	Engine.time_scale = 1.0
	_pausado = false

func tremer(forca: float, duracao: float) -> void:
	_forca_tremor = maxf(_forca_tremor, forca); _tremor = maxf(_tremor, duracao)

func faiscas(pos: Vector2, cor: Color, quantidade: int = 14) -> void:
	var cena := get_tree().current_scene
	if cena == null: return
	var p := CPUParticles2D.new()
	p.global_position = pos; p.z_index = 20
	p.emitting = false; p.one_shot = true; p.explosiveness = 0.95; p.amount = quantidade; p.lifetime = 0.45
	p.spread = 180.0; p.direction = Vector2(0, -1); p.initial_velocity_min = 140.0; p.initial_velocity_max = 380.0
	p.gravity = Vector2(0, 700); p.scale_amount_min = 2.0; p.scale_amount_max = 5.0
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 0.9)); g.set_color(1, Color(cor, 0.0)); g.add_point(0.35, cor)
	p.color_ramp = g
	cena.add_child(p); p.emitting = true
	get_tree().create_timer(1.0, true, false, true).timeout.connect(p.queue_free)

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if _tremor > 0.0:
		_tremor = maxf(_tremor - delta / maxf(Engine.time_scale, 0.05), 0.0)
		if cam: cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _forca_tremor * (_tremor / 0.25 + 0.2)
		if _tremor == 0.0:
			_forca_tremor = 0.0
			if cam: cam.offset = Vector2.ZERO
