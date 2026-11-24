extends "res://scripts/projetil.gd"
## Esfera de pétalas de Afrodite. Mesma trajetória, dano e área de acerto do projétil comum (círculo de raio 16):
## o núcleo visível (contorno escuro + rosa + centro branco, raio 15) coincide com a área que fere.
## - pétalas orbitam o núcleo; um rastro de pétalas fica para trás, pálido e caindo devagar (inofensivo)
## - brilho no chão embaixo da esfera ajuda a ler a altura (rente ao chão = pular)
## - no impacto ou ao chegar à borda da arena, a esfera se desfaz numa explosão de pétalas que flutuam e somem
const BORDA_ESQ := 214.0
const BORDA_DIR := 1096.0
var _rastro: Node2D
var _t := 0.0
var _emitir := 0.0
var _chao_y := INF

func _ready() -> void:
	super._ready()
	_rastro = Node2D.new(); _rastro.set_script(load("res://scripts/petalas_soltas.gd")); _rastro.z_index = z_index - 1
	get_parent().add_child.call_deferred(_rastro)
	if y_final != INF: _chao_y = y_final + 36.0

func _physics_process(delta: float) -> void:
	_t += delta
	super._physics_process(delta)
	if is_queued_for_deletion(): return
	_emitir -= delta
	if _emitir <= 0.0 and is_instance_valid(_rastro) and _rastro.is_inside_tree():
		_emitir = 0.035
		_rastro.soltar(global_position + Vector2(-direcao * 14.0, randf_range(-8, 8)), Vector2(-direcao * randf_range(20, 60), randf_range(-30, 5)), false)
	if global_position.x < BORDA_ESQ or global_position.x > BORDA_DIR or vida_util <= 0.05:
		_desfazer(); queue_free()

func _tocar(corpo: Node) -> void:
	if corpo.is_in_group(&"jogador") and corpo.has_method("receber_dano"):
		_desfazer()
	super._tocar(corpo)

func _desfazer() -> void:
	if not is_instance_valid(_rastro): return
	for i in 16:
		var a: float = randf() * TAU
		_rastro.soltar(global_position, Vector2(cos(a), sin(a) * 0.7) * randf_range(60, 170), true)
	_rastro.clarao(global_position)
	_rastro.terminar()
	_rastro = null

func _exit_tree() -> void:
	if is_instance_valid(_rastro): _rastro.terminar()

func _draw() -> void:
	var pulso: float = 0.5 + 0.5 * sin(_t * 14.0)
	if _chao_y != INF:  # brilho no chão
		var cy: float = _chao_y - global_position.y
		var pts := PackedVector2Array()
		for a in 20: pts.append(Vector2(cos(TAU * a / 20.0) * 24.0, cy + sin(TAU * a / 20.0) * 5.0))
		draw_colored_polygon(pts, Color(cor, 0.35))
	draw_circle(Vector2.ZERO, 26.0 + 3.0 * pulso, Color(cor, 0.16))
	# pétalas orbitando
	for i in 5:
		var ang: float = _t * 6.0 * -direcao + i * TAU / 5.0
		var p := Vector2(cos(ang) * 21.0, sin(ang) * 15.0)
		var pet := PackedVector2Array()
		for a in 9: pet.append(p + Vector2(cos(TAU * a / 8.0) * 6.0, sin(TAU * a / 8.0) * 2.8).rotated(ang + PI / 2.0))
		draw_colored_polygon(pet, Color(1, 0.7, 0.85, 0.9))
	draw_circle(Vector2.ZERO, 15.0, Color(0.35, 0.05, 0.22, 0.95))   # contorno escuro (= borda da área de acerto)
	draw_circle(Vector2.ZERO, 12.5, Color(cor.lightened(0.1), 1.0))
	draw_circle(Vector2(-3, -3), 6.0 + pulso, Color(1, 1, 1, 0.95))
