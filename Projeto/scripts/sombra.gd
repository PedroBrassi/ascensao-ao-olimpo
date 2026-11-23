extends Node2D
## Sombra suave nos pés de um CharacterBody2D (pai). Fica no chão enquanto o personagem pula,
## diminuindo e clareando com a altura. Deve ser o primeiro filho (desenha por baixo do sprite).
@export var largura: float = 36.0
@export var opacidade: float = 0.7
var _chao_y: float = INF

func _ready() -> void:
	top_level = true

func _process(_d: float) -> void:
	var p := get_parent() as CharacterBody2D
	if p == null: return
	if p.is_on_floor() or _chao_y == INF: _chao_y = p.global_position.y
	global_position = Vector2(p.global_position.x, _chao_y)
	queue_redraw()

func _draw() -> void:
	var p := get_parent() as CharacterBody2D
	if p == null: return
	var altura: float = clampf((_chao_y - p.global_position.y) / 180.0, 0.0, 1.0)
	var esc: float = 1.0 - 0.45 * altura
	var a: float = opacidade * (1.0 - 0.6 * altura)
	for i in 3:  # 3 elipses concêntricas = borda suave
		var f: float = 1.0 - i * 0.25
		var pts := PackedVector2Array()
		for k in 25:
			var t := TAU * k / 24.0
			pts.append(Vector2(cos(t) * largura * esc * (1.0 + i * 0.35), sin(t) * 7.0 * esc * (1.0 + i * 0.3)))
		draw_colored_polygon(pts, Color(0, 0, 0, a * 0.45 * f))
