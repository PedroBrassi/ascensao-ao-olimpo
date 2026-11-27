extends StaticBody2D
## Mecanismo da grade da antecâmara (provisório, desenhado): roda de bronze com o emblema da lança. Fica no grupo
## "inimigos" e na camada 4 só para a Bênção enxergá-lo; um acerto aciona (gira, faísca e ergue a grade).
signal acionado
var acionado_ja: bool = false
var derrotado: bool = false
var _giro: float = 0.0
var _vel: float = 0.0
var _t: float = 0.0
var _brilho: float = 0.0

func _ready() -> void:
	add_to_group(&"inimigos"); collision_layer = 4; collision_mask = 0; z_index = 1
	var c := CollisionShape2D.new(); var r := CircleShape2D.new(); r.radius = 26.0; c.shape = r; add_child(c)

func receber_dano(_q: int) -> bool:
	if acionado_ja: return false
	acionado_ja = true; derrotado = true; remove_from_group(&"inimigos"); collision_layer = 0
	_vel = 9.0; _brilho = 1.0
	Efeitos.faiscas(global_position, Color(1, 0.75, 0.4), 26); Audio.tocar("acerto", 0.0, 0.0)
	acionado.emit()
	return true

func _process(d: float) -> void:
	_t += d; _giro += _vel * d; _vel = move_toward(_vel, 0.0, 3.0 * d); _brilho = maxf(_brilho - d * 0.7, 0.0)
	queue_redraw()

## Com a parede 3D da antecâmara, a engrenagem é o modelo 3D: aqui fica só o alvo (anel) e o brilho do acerto.
@export var so_alvo: bool = true

func _draw() -> void:
	var pulso: float = 0.5 + 0.5 * sin(_t * 3.0)
	if so_alvo:
		if not acionado_ja: draw_arc(Vector2.ZERO, 44.0 + 4.0 * pulso, 0, TAU, 40, Color(1, 0.75, 0.95, 0.5 + 0.3 * pulso), 3.0, true)
		if _brilho > 0.0: draw_circle(Vector2.ZERO, 40.0, Color(1, 0.8, 0.5, 0.45 * _brilho))
		return
	var bronze := Color(0.72, 0.5, 0.24); var escuro := Color(0.25, 0.15, 0.08)
	draw_circle(Vector2.ZERO, 30.0, escuro)
	for k in 10:  # dentes
		var v := Vector2.RIGHT.rotated(_giro + k * TAU / 10.0)
		draw_line(v * 24.0, v * 34.0, bronze, 7.0)
	draw_circle(Vector2.ZERO, 25.0, bronze); draw_circle(Vector2.ZERO, 19.0, bronze.darkened(0.25))
	# emblema: ponta de lança
	var r := Transform2D(_giro * 0.3, Vector2.ZERO)
	draw_colored_polygon(PackedVector2Array([r * Vector2(0, -15), r * Vector2(7, 2), r * Vector2(0, 14), r * Vector2(-7, 2)]), Color(0.95, 0.35, 0.15))
	if not acionado_ja:  # alvo: anel pulsando (o que a Bênção precisa acertar)
		draw_arc(Vector2.ZERO, 40.0 + 4.0 * pulso, 0, TAU, 32, Color(1, 0.75, 0.95, 0.55 + 0.3 * pulso), 3.0, true)
	if _brilho > 0.0: draw_circle(Vector2.ZERO, 36.0, Color(1, 0.8, 0.5, 0.5 * _brilho))
