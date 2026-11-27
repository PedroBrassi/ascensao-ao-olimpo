extends Node2D
## Orbe rosa de teste (no lugar do projétil da Bênção) para as prévias visuais.
func _ready() -> void: z_index = 4
func _process(_d: float) -> void: queue_redraw()
func _draw() -> void:
	draw_circle(Vector2.ZERO, 16, Color(1, 0.5, 0.85, 0.35)); draw_circle(Vector2.ZERO, 9, Color(1, 0.8, 0.95))
