extends Node2D
## Pétalas soltas (rastro e dissipação da esfera de Afrodite). Pálidas, lentas e caindo: claramente inofensivas.
## Some sozinho quando a esfera acabou e a última pétala sumiu.
var _p: Array = []   # [pos, vel, giro, vida, max, forte]
var _clarao: Array = []
var _fim := false

func soltar(pos: Vector2, vel: Vector2, forte: bool) -> void:
	var v := randf_range(0.7, 1.1) if forte else randf_range(0.5, 0.8)
	_p.append([pos, vel, randf() * TAU, v, v, forte])

func clarao(pos: Vector2) -> void: _clarao.append([pos, 0.25])

func terminar() -> void: _fim = true

func _process(dt: float) -> void:
	for p in _p:
		p[1] = p[1] * (1.0 - 2.2 * dt) + Vector2(0, 45.0) * dt   # ar segura, a gravidade puxa devagar
		p[0] += p[1] * dt + Vector2(sin(p[3] * 9.0 + p[2]) * 18.0 * dt, 0)
		p[2] += dt * 5.0; p[3] -= dt
	_p = _p.filter(func(p): return p[3] > 0.0)
	for c in _clarao: c[1] -= dt
	_clarao = _clarao.filter(func(c): return c[1] > 0.0)
	if _fim and _p.is_empty() and _clarao.is_empty(): queue_free()
	queue_redraw()

func _draw() -> void:
	for c in _clarao:
		var f: float = c[1] / 0.25
		draw_circle(c[0], 18.0 + 40.0 * (1.0 - f), Color(1, 0.88, 0.95, 0.55 * f))
		draw_arc(c[0], 22.0 + 50.0 * (1.0 - f), 0, TAU, 32, Color(1, 0.75, 0.9, f), 3.0, true)
	for p in _p:
		var a: float = clampf(p[3] / p[4], 0.0, 1.0)
		var cor := Color(1, 0.72, 0.86, 0.9 * a) if p[5] else Color(1, 0.86, 0.92, 0.55 * a)  # rastro: quase branco e translúcido
		var tam: float = 5.5 if p[5] else 4.0
		var pet := PackedVector2Array()
		for k in 9: pet.append(p[0] + Vector2(cos(TAU * k / 8.0) * tam, sin(TAU * k / 8.0) * tam * 0.45).rotated(p[2]))
		draw_colored_polygon(pet, cor)
