extends Node2D
## Passo das Sombras (filho do protagonista): poder roubado de Hades, ativo só na fase de Poseidon (poder_atual()).
## Apertar a ação "magia" (K): o herói vira névoa verde e dispara ~180 px na direção em que olha (no chão ou no ar),
## atravessando golpes, ondas e o próprio chefe (sem dano nem empurrão enquanto é névoa). Recarga 1,4 s.
## Fora do uso, uma névoa fria sobe dos pés do herói (mostra que ele carrega o poder).
signal usou
const DURACAO := 0.2
const VELOCIDADE := 900.0
const RECARGA := 1.4
const MASCARA_CHEFE := 4   # camada dos inimigos: atravessa o chefe durante a névoa
var recarga: float = 0.0
var _nevoa: float = 0.0        # > 0: em névoa (tempo restante)
var _dir: float = 1.0
var _mascara_antes: int = 0
var _rastro: Array = []        # [pos global, vida]
var _fios: Array = []          # névoa de sempre: [deslocamento, vida, fase]
var _t := 0.0
@onready var jogador: CharacterBody2D = get_parent()

func _ready() -> void:
	top_level = true; z_index = 1  # desenha em coordenadas do mundo (o rastro fica onde o herói passou)

func disponivel() -> bool: return EstadoTeste.poder_atual() == "hades"
func pronto() -> bool: return disponivel() and recarga <= 0.0 and _nevoa <= 0.0
func em_nevoa() -> bool: return _nevoa > 0.0
func velocidade() -> Vector2: return Vector2(_dir * VELOCIDADE, 0.0)
func fracao() -> float:
	if _nevoa > 0.0: return 0.0
	return 1.0 - clampf(recarga / RECARGA, 0.0, 1.0)

func _physics_process(delta: float) -> void:
	_t += delta; global_position = Vector2.ZERO
	for r in _rastro: r[1] -= delta * 2.2
	_rastro = _rastro.filter(func(r): return r[1] > 0.0)
	for f in _fios: f[1] -= delta * 0.9; f[0].y -= 30.0 * delta
	_fios = _fios.filter(func(f): return f[1] > 0.0)
	if not disponivel(): _nevoa = 0.0; visible = false; return
	visible = true
	var antes := recarga
	recarga = maxf(recarga - delta, 0.0)
	if antes > 0.0 and recarga <= 0.0: Audio.tocar("ui_navegar", -10.0, 0.0)
	var pode: bool = not jogador.derrotado and jogador.is_physics_processing()
	if _nevoa > 0.0:
		_nevoa = maxf(_nevoa - delta, 0.0)
		_rastro.append([jogador.global_position, 1.0])
		if _nevoa <= 0.0 or not pode: _sair()
	elif pode and Input.is_action_just_pressed("magia") and recarga <= 0.0:
		_entrar()
	if randf() < 0.35 and _nevoa <= 0.0:  # névoa de sempre subindo dos pés
		_fios.append([Vector2(randf_range(-18, 18), randf_range(-8, 0)), 1.0, randf() * TAU])
	queue_redraw()

func _entrar() -> void:
	_dir = signf(jogador.get_node("Visual").scale.x); _nevoa = DURACAO
	_mascara_antes = jogador.collision_mask; jogador.collision_mask &= ~MASCARA_CHEFE
	Audio.tocar("correntes_afundar", -10.0, 0.1); Audio.tocar("pulo", -12.0)
	usou.emit()

func _sair() -> void:
	_nevoa = 0.0; recarga = RECARGA
	jogador.collision_mask = _mascara_antes
	jogador.velocity.x = _dir * 200.0

func _draw() -> void:
	var p: Vector2 = jogador.global_position
	for f in _fios:  # névoa fria nos pés
		var q: Vector2 = p + f[0] + Vector2(5.0 * sin(_t * 2.0 + f[2]), 0)
		draw_circle(q, 7.0 + 6.0 * (1.0 - f[1]), Color(0.5, 0.95, 0.75, 0.16 * f[1]))
	for r in _rastro:  # rastro da névoa onde o herói passou
		var c: Vector2 = r[0] + Vector2(0, -60)
		draw_circle(c, 26.0 * r[1] + 8.0, Color(0.45, 0.95, 0.7, 0.22 * r[1]))
		draw_circle(c + Vector2(0, -30), 18.0 * r[1] + 4.0, Color(0.6, 1.0, 0.8, 0.18 * r[1]))
