extends Node2D
## Espuma que a onda deixa no chão depois de passar e que vai baixando (1,4 s): manchas claras e achatadas, sem dano.
## Criada por onda.gd quando `rastro_espuma` está ligado (arena de Poseidon). Segue a onda enquanto ela existe e se
## apaga sozinha depois. Coordenadas globais, desenhada atrás dos personagens.
const VIDA := 1.4
var onda: Node2D
var y_chao: float = 0.0
var _marcas: Array = []   # [x, vida, semente]
var _prox: float = 0.0

func _process(delta: float) -> void:
	if is_instance_valid(onda) and onda.get("_dissipando") != null and onda._dissipando < 0.0:
		_prox -= delta
		if _prox <= 0.0:
			_prox = 0.05
			_marcas.append([onda.global_position.x - onda.direcao * 34.0, 1.0, randf()])
	for m in _marcas: m[1] -= delta / VIDA
	_marcas = _marcas.filter(func(m): return m[1] > 0.0)
	if _marcas.is_empty() and not is_instance_valid(onda): queue_free(); return
	queue_redraw()

func _draw() -> void:
	for m in _marcas:
		var v: float = m[1]; var s: float = m[2]
		var c := Vector2(m[0], y_chao - 2.0)
		var rx: float = 20.0 + 16.0 * s; var ry: float = 2.5 + 5.0 * v   # a espuma baixa: fica mais rasa conforme some
		var pts := PackedVector2Array()
		for a in 13: pts.append(c + Vector2(cos(TAU * a / 12.0) * rx, sin(TAU * a / 12.0) * ry - 1.5 * v))
		draw_colored_polygon(pts, Color(0.88, 0.96, 1.0, 0.62 * v))
		draw_circle(c + Vector2(-rx * 0.4, -ry * 0.6), 2.0 + 2.0 * v, Color(1, 1, 1, 0.75 * v))
