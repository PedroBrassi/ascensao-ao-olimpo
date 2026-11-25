extends Node2D
## Salto da Maré (filho do protagonista): poder roubado de Poseidon, ativo só na fase de Zeus (poder_atual()).
## No ar, apertar PULAR de novo dá um segundo pulo, nascido de um jorro de água sob os pés (um por salto: volta ao
## tocar o chão). A tecla K também serve (é a tecla do poder). Carregando o poder: gotas e um redemoinho d'água
## giram nos tornozelos do herói.
signal usou
const FORCA := 0.92          # fração da velocidade do pulo normal
var usado: bool = false
var _jorro: Array = []       # [pos global, vel, vida]
var _t := 0.0
@onready var jogador: CharacterBody2D = get_parent()

func _ready() -> void:
	top_level = true; z_index = 1

func disponivel() -> bool: return EstadoTeste.poder_atual() == "poseidon"
func pronto() -> bool: return disponivel() and not usado
func fracao() -> float: return 0.0 if usado else 1.0
func pode_pular() -> bool: return disponivel() and not usado and not jogador.is_on_floor()

func usar() -> void:
	usado = true
	var p: Vector2 = jogador.global_position
	for i in 18:
		var a: float = PI * (0.15 + 0.7 * randf())
		_jorro.append([p + Vector2(randf_range(-10, 10), 4), Vector2(cos(a) * randf_range(60, 200), sin(a) * randf_range(40, 160)), 1.0])
	Audio.tocar("onda_impacto", -12.0, 0.1); Audio.tocar("pulo", -6.0)
	usou.emit()

func _physics_process(delta: float) -> void:
	_t += delta; global_position = Vector2.ZERO
	for g in _jorro: g[1].y += 500.0 * delta; g[0] += g[1] * delta; g[2] -= delta * 1.6
	_jorro = _jorro.filter(func(g): return g[2] > 0.0)
	if not disponivel(): usado = false; visible = false; return
	visible = true
	if jogador.is_on_floor(): usado = false
	elif Input.is_action_just_pressed("magia") and pode_pular() and not jogador.derrotado and jogador.is_physics_processing():
		jogador.velocity.y = -jogador.velocidade_do_salto * FORCA; usar()
	queue_redraw()

func _draw() -> void:
	var p: Vector2 = jogador.global_position
	if not usado:  # gotas girando nos tornozelos (o poder está pronto)
		for i in 5:
			var a: float = _t * 3.0 + TAU * i / 5.0
			var q: Vector2 = p + Vector2(cos(a) * 20.0, -8.0 + sin(a) * 5.0)
			draw_circle(q, 2.6, Color(0.35, 0.7, 1.0, 0.8 if sin(a) > 0 else 0.35))
			draw_circle(q + Vector2(-0.8, -0.8), 1.1, Color(1, 1, 1, 0.8 if sin(a) > 0 else 0.3))
	for g in _jorro:
		draw_circle(g[0], 3.0, Color(0.35, 0.7, 1.0, 0.85 * g[2])); draw_circle(g[0] + Vector2(-1, -1), 1.3, Color(1, 1, 1, 0.9 * g[2]))
	if not _jorro.is_empty() and _jorro[0][2] > 0.6:  # anel de espuma onde o segundo pulo nasceu
		var c: Vector2 = _jorro[0][0]; var k: float = (1.0 - _jorro[0][2]) / 0.4
		draw_set_transform(c, 0.0, Vector2(1.0, 0.3)); draw_arc(Vector2.ZERO, 14.0 + 30.0 * k, 0, TAU, 24, Color(1, 1, 1, 0.8 * (1.0 - k)), 3.0, true); draw_set_transform(Vector2.ZERO)
