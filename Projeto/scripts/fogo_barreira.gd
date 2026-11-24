extends StaticBody2D
## Muralha de fogo (Ares): bloqueia o jogador (camada 8) mas deixa passar projéteis. Apaga quando o vigia cai.
const LARG := 60.0
const ALT := 330.0
var _t: float = 0.0
var _apagando: float = -1.0

func _ready() -> void:
	collision_layer = 8; collision_mask = 0; z_index = 2
	var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(LARG, ALT); c.shape = r; c.position = Vector2(0, -ALT / 2); add_child(c)

func apagar() -> void:
	if _apagando >= 0.0: return
	_apagando = 1.0; Audio.tocar("portal_abre", -2.0); Efeitos.faiscas(global_position + Vector2(0, -80), Color(1, 0.6, 0.2), 26)
	get_child(0).set_deferred("disabled", true)

func _process(d: float) -> void:
	_t += d
	if _apagando >= 0.0:
		_apagando -= d * 1.2
		if _apagando <= 0.0: queue_free()
	queue_redraw()

func _draw() -> void:
	var a: float = 1.0 if _apagando < 0.0 else clampf(_apagando, 0.0, 1.0)
	var alt: float = ALT * (0.35 + 0.65 * a)
	draw_rect(Rect2(-LARG / 2 - 10, -14, LARG + 20, 14), Color(0.15, 0.05, 0.02, 0.9 * a))  # braseiro
	for i in 9:  # línguas de fogo
		var x: float = -LARG / 2 + LARG * (i + 0.5) / 9.0
		var h: float = alt * (0.55 + 0.45 * absf(sin(_t * 5.0 + i * 1.9)))
		var bal: float = sin(_t * 7.0 + i) * 8.0
		var pts := PackedVector2Array([Vector2(x - 9, 0), Vector2(x + bal * 0.5, -h * 0.6), Vector2(x + bal, -h), Vector2(x + 9, 0)])
		draw_colored_polygon(pts, Color(1, 0.35, 0.08, 0.55 * a))
		var p2 := PackedVector2Array([Vector2(x - 5, 0), Vector2(x + bal * 0.4, -h * 0.5), Vector2(x + 5, 0)])
		draw_colored_polygon(p2, Color(1, 0.85, 0.35, 0.7 * a))
	for k in 6:  # brasas subindo
		var y: float = -fmod(_t * 120.0 + k * 61.0, alt + 40.0)
		draw_circle(Vector2(sin(_t * 3 + k) * LARG * 0.6, y), 2.5, Color(1, 0.7, 0.3, 0.8 * a))
