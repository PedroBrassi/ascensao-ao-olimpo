extends Node2D
## Nuvenzinhas de poeira no chão (avanço da estocada). Cor de terra, sem brilho: decorativo.
var direcao: float = -1.0
var quantidade: int = 6
var _p: Array = []
func _ready() -> void:
	z_index = 1
	for i in quantidade:
		_p.append([Vector2(randf_range(-10, 10), randf_range(-6, 0)), Vector2(direcao * randf_range(30, 110), randf_range(-40, -10)), randf_range(6, 11), randf_range(0.45, 0.7)])
func _process(dt: float) -> void:
	var vivo := false
	for p in _p:
		p[0] += p[1] * dt; p[1] *= 1.0 - 3.0 * dt; p[2] += 18.0 * dt; p[3] -= dt
		vivo = vivo or p[3] > 0.0
	if not vivo: queue_free()
	queue_redraw()
func _draw() -> void:
	for p in _p:
		if p[3] > 0.0: draw_circle(p[0], p[2], Color(0.62, 0.5, 0.4, 0.45 * clampf(p[3] / 0.5, 0.0, 1.0)))
