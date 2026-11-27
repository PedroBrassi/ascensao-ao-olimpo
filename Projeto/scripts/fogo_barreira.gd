extends StaticBody2D
## Muralha de fogo (Ares): bloqueia o jogador (camada 8) mas deixa passar projéteis. Apaga quando o vigia cai.
const LARG := 60.0
const ALT := 330.0
var _t: float = 0.0
var _apagando: float = -1.0
var alvo: Node2D = null          # vigia atrás do fogo (mira desenhada nele)
const Y_MAGIA := -95.0           # altura do projétil da Bênção (relativa ao chão)
var _chamas: Array = []
var _reacao: float = 0.0          # 1 → 0: a magia acabou de atravessar (as chamas se abrem e clareiam)
var atravessaram: int = 0

func _ready() -> void:
	collision_layer = 8; collision_mask = 0; z_index = 2
	var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(LARG, ALT); c.shape = r; c.position = Vector2(0, -ALT / 2); add_child(c)
	# chamas animadas por shader (mesmo fogo dos braseiros), três línguas largas lado a lado
	var sh: Shader = load("res://shaders/fogo.gdshader")
	for i in 4:
		var f := ColorRect.new(); var h: float = ALT * [0.95, 1.1, 1.0, 0.85][i]
		f.size = Vector2(110, h); f.position = Vector2(-LARG / 2 - 50 + i * 24, -h + 6); f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("semente", i * 11.7); m.set_shader_parameter("velocidade", 1.9 + i * 0.15); m.set_shader_parameter("escala_v", 2.2); m.set_shader_parameter("densidade", 0.85); f.material = m
		f.show_behind_parent = true; add_child(f); _chamas.append(f)  # a passagem e a mira ficam por cima

func apagar() -> void:
	if _apagando >= 0.0: return
	_apagando = 1.0; Audio.tocar("portal_abre", -2.0); Efeitos.faiscas(global_position + Vector2(0, -80), Color(1, 0.6, 0.2), 26)
	get_child(0).set_deferred("disabled", true)

func _process(d: float) -> void:
	_t += d
	_reacao = maxf(_reacao - d * 1.8, 0.0)
	for n in get_parent().get_children():  # projétil da Bênção cruzando a muralha
		if n is Area2D and n.get("direcao") != null and n.has_method("_sumir") and not n.has_meta("cruzou") and absf(n.global_position.x - global_position.x) < 20.0:
			n.set_meta("cruzou", true); _reacao = 1.0; atravessaram += 1
			Audio.tocar("raio_dissipar", -14.0, 0.1)
	for f in _chamas: if _apagando < 0.0: f.modulate = Color(1.0 + 0.6 * _reacao, 1.0 + 0.3 * _reacao, 1.0 + 0.5 * _reacao)
	if _apagando >= 0.0:
		_apagando -= d * 1.2
		for f in _chamas: f.modulate.a = clampf(_apagando, 0.0, 1.0); f.scale.y = 0.35 + 0.65 * clampf(_apagando, 0.0, 1.0); f.position.y = -f.size.y * f.scale.y + 6
		if _apagando <= 0.0: queue_free()
	queue_redraw()

func _draw() -> void:
	var a: float = 1.0 if _apagando < 0.0 else clampf(_apagando, 0.0, 1.0)
	var alt: float = ALT * (0.35 + 0.65 * a)
	# brasas no chão (base da muralha) em vez de um bloco escuro
	for k in 7:
		var bx: float = -LARG / 2 - 14 + (LARG + 28) * k / 6.0 + sin(k * 3.7) * 6.0
		draw_circle(Vector2(bx, -2), 7.0 + 2.0 * sin(k * 2.3), Color(0.25, 0.07, 0.02, 0.7 * a)); draw_circle(Vector2(bx, -3), 3.0 + 1.5 * absf(sin(_t * 5.0 + k * 1.7)), Color(1, 0.55, 0.15, 0.75 * a))
	if _reacao > 0.0:  # as chamas se abrem em volta da magia: um anel rosa e um rasgo claro na altura do projétil
		draw_arc(Vector2(0, Y_MAGIA), 20.0 + 60.0 * (1.0 - _reacao), 0, TAU, 32, Color(1, 0.75, 0.95, 0.8 * _reacao), 4.0, true)
		draw_rect(Rect2(-LARG, Y_MAGIA - 22.0 * _reacao, LARG * 2.0, 44.0 * _reacao), Color(1, 0.85, 0.95, 0.35 * _reacao))
	if _apagando < 0.0 and EstadoTeste.tem_bencao():
		# passagem da magia: faixa clara atravessando o fogo na altura do projétil, com setas indo até o vigia
		var y := Y_MAGIA; var pulso: float = 0.5 + 0.5 * sin(_t * 4.0)
		var fim_x: float = (alvo.global_position.x - global_position.x) if is_instance_valid(alvo) else 200.0
		draw_line(Vector2(-LARG, y), Vector2(LARG, y), Color(1, 0.75, 0.95, 0.35 + 0.25 * pulso), 14.0, true)
		for k in 7:
			var fx: float = fmod(k / 7.0 + _t * 0.5, 1.0); var x: float = lerpf(-LARG - 60.0, fim_x - 30.0, fx)
			var al: float = sin(fx * PI) * 0.85
			draw_polyline(PackedVector2Array([Vector2(x - 8, y - 9), Vector2(x + 4, y), Vector2(x - 8, y + 9)]), Color(0.2, 0.05, 0.15, al * 0.6), 6.0, true)
			draw_polyline(PackedVector2Array([Vector2(x - 8, y - 9), Vector2(x + 4, y), Vector2(x - 8, y + 9)]), Color(1, 0.8, 0.95, al), 3.0, true)
		if is_instance_valid(alvo) and not alvo.derrotado:  # mira no vigia
			var c := Vector2(fim_x, y)
			var rr: float = 26.0 + 4.0 * pulso
			draw_arc(c, rr, 0, TAU, 36, Color(0.15, 0.03, 0.1, 0.7), 6.0, true)
			draw_arc(c, rr, 0, TAU, 36, Color(1, 0.75, 0.95, 0.95), 3.0, true)
			for kk in 4:
				var v := Vector2.RIGHT.rotated(kk * PI / 2.0 + _t * 0.8)
				draw_line(c + v * (rr - 8.0), c + v * (rr + 9.0), Color(1, 0.85, 0.97, 0.95), 3.0, true)
	for k in 6:  # brasas subindo
		var y: float = -fmod(_t * 120.0 + k * 61.0, alt + 40.0)
		draw_circle(Vector2(sin(_t * 3 + k) * LARG * 0.6, y), 2.5, Color(1, 0.7, 0.3, 0.8 * a))
