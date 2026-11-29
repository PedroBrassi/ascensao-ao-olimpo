extends Node2D
## O preço de Poseidon: "o próprio fôlego". Filho do protagonista; só visual (os controles não mudam).
## A cada ~1,6 s o herói puxa o ar duas vezes, curto: o peito sobe um pouco (escala do Visual) e duas baforadas
## pequenas saem da boca (bolhas debaixo d'água, névoa fria no ar). ofegar(s) acelera o ritmo por s segundos.
@export var debaixo_dagua: bool = false
var _t: float = 0.0
var _prox: float = 0.8
var _rapido: float = 0.0
var _puffs: Array = []   # [pos local, vel, vida]
@onready var jogador: Node2D = get_parent()

func _ready() -> void:
	z_index = 2

func ofegar(seg: float) -> void:
	_rapido = seg; _prox = 0.1

func _process(delta: float) -> void:
	_t += delta; _rapido = maxf(_rapido - delta, 0.0)
	_prox -= delta
	if _prox <= 0.0 and jogador.get("derrotado") != true:
		_prox = 0.75 if _rapido > 0.0 else 1.6
		_inspirar(0.0); _inspirar(0.22)
	for p in _puffs:
		p[0] += p[1] * delta; p[1].y -= (40.0 if debaixo_dagua else 6.0) * delta; p[2] -= delta * 1.3
	_puffs = _puffs.filter(func(p): return p[2] > 0.0)
	queue_redraw()

func _inspirar(atraso: float) -> void:
	var v: Node2D = jogador.get_node_or_null("Visual")
	if v == null: return
	var tw := create_tween(); tw.tween_interval(atraso)
	tw.tween_method(func(k: float): v.scale.y = 1.0 + 0.022 * sin(k * PI), 0.0, 1.0, 0.18)
	tw.tween_callback(func():
		var lado: float = signf(v.scale.x)
		_puffs.append([Vector2(lado * 14.0, -124.0), Vector2(lado * randf_range(18, 30), randf_range(-10, -4)), 1.0]))

func _draw() -> void:
	for p in _puffs:
		var a: float = clampf(p[2], 0.0, 1.0)
		if debaixo_dagua:
			draw_circle(p[0], 2.5 + (1.0 - a) * 2.0, Color(0.6, 0.85, 1.0, 0.5 * a))
			draw_arc(p[0], 2.5 + (1.0 - a) * 2.0, 0, TAU, 10, Color(1, 1, 1, 0.8 * a), 1.0, true)
		else:
			draw_circle(p[0], 3.0 + (1.0 - a) * 5.0, Color(0.85, 0.92, 1.0, 0.35 * a))
