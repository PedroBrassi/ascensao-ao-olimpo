extends Node2D
## Texto curto que sobe e some (feedback de combate, ex.: "BLOQUEADO!").
var texto: String = ""
var cor: Color = Color(1, 0.95, 0.8)
var _t: float = 0.0
func _ready() -> void: z_index = 20
func _process(d: float) -> void:
	_t += d; position.y -= 40.0 * d
	if _t > 0.9: queue_free()
	queue_redraw()
func _draw() -> void:
	var f: Font = UiEstilo.fonte_titulo(800)
	var w: float = f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var a: float = clampf(1.4 - _t * 1.5, 0.0, 1.0)
	draw_string_outline(f, Vector2(-w / 2, 0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0.05, 0.03, 0.02, a))
	draw_string(f, Vector2(-w / 2, 0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(cor, a))
