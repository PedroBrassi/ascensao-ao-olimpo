extends Node2D
## Raio de Zeus fora da arena (mesma linguagem do chefe): marca no chão que se fecha na largura real (90 px),
## coluna fraca e mira; som de aviso (raio_aviso) → impacto com relâmpago e som de queda (raio_queda) + tremor.
## Fica no chão em (global_position). Causa `dano` a quem estiver na coluna no instante do impacto.
signal caiu(acertou: bool)
@export var preparacao: float = 1.0
@export var duracao: float = 0.25
@export var dano: int = 1
@export var cor: Color = Color(1, 0.85, 0.3)
const MEIA := 45.0
var _t: float = 0.0
var _fase: int = 0  # 0 aviso, 1 impacto
var _acertou: bool = false

func _ready() -> void:
	z_index = 3
	Audio.tocar("raio_aviso", -4.0)

func _physics_process(delta: float) -> void:
	_t += delta
	if _fase == 0 and _t >= preparacao:
		_fase = 1; _t = 0.0
		Audio.tocar("raio_queda", -2.0); Efeitos.tremer(9.0, 0.3)
		Efeitos.faiscas(global_position + Vector2(0, -6), cor, 18)
	if _fase == 1:
		var j := get_tree().get_first_node_in_group(&"jogador")
		if j and not _acertou:
			var cj := Rect2(j.global_position + Vector2(-25, -146), Vector2(50, 146))
			if cj.intersects(Rect2(global_position + Vector2(-MEIA, -400), Vector2(MEIA * 2, 400))):
				_acertou = j.receber_dano(dano)
				if _acertou and j.has_method("empurrar"): j.empurrar(Vector2(signf(j.global_position.x - global_position.x + 0.1) * 300.0, -280.0), 0.3)
		if _t >= duracao:
			caiu.emit(_acertou); queue_free()
	queue_redraw()

func _draw() -> void:
	if _fase == 0:  # aviso: marca + mira + coluna fraca
		var k: float = clampf(_t / preparacao, 0.0, 1.0)
		var pulso: float = 0.5 + 0.5 * sin(_t * 22.0)
		draw_rect(Rect2(-MEIA, -400, MEIA * 2, 400), Color(cor, 0.05 + 0.12 * k))
		draw_rect(Rect2(-3, -400, 6, 400), Color(cor, 0.15 + 0.2 * k))
		_elipse(Vector2.ZERO, MEIA + 50.0 * (1.0 - k), 12.0, Color(0, 0, 0, 0.5 * (0.4 + 0.6 * k)), 7.0)
		_elipse(Vector2.ZERO, MEIA + 50.0 * (1.0 - k), 12.0, Color(cor.lightened(0.55), 0.55 + 0.45 * k), 3.0)
		_elipse(Vector2.ZERO, MEIA, 12.0, Color(cor, 0.2 + 0.4 * k * pulso), 4.0)
		var cm := Color(1, 1, 0.9, 0.5 + 0.5 * k)
		draw_line(Vector2(-MEIA * 0.6, 0), Vector2(MEIA * 0.6, 0), cm, 2.0); draw_line(Vector2(0, -8), Vector2(0, 8), cm, 2.0)
		for sx in [-1.0, 1.0]:
			draw_line(Vector2(sx * MEIA, -16), Vector2(sx * MEIA, 6), Color(0, 0, 0, 0.5), 6.0)
			draw_line(Vector2(sx * MEIA, -16), Vector2(sx * MEIA, 6), cm, 3.0)
	else:  # impacto: relâmpago e clarão
		var pts := PackedVector2Array([Vector2(8, -420), Vector2(-22, -300), Vector2(18, -190), Vector2(-16, -90), Vector2(0, 0)])
		draw_polyline(pts, Color(cor, 0.5), 18.0, true)
		draw_polyline(pts, Color(1, 1, 0.92), 6.0, true)
		var pts2 := PackedVector2Array()
		for a in 25: pts2.append(Vector2(cos(TAU * a / 24.0) * 80.0, sin(TAU * a / 24.0) * 16.0))
		draw_colored_polygon(pts2, Color(1, 1, 0.8, 0.6))

func _elipse(c: Vector2, rx: float, ry: float, cor_l: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for a in 33: pts.append(c + Vector2(cos(TAU * a / 32.0) * rx, sin(TAU * a / 32.0) * ry))
	draw_polyline(pts, cor_l, w, true)
