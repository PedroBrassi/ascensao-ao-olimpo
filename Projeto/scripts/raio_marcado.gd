extends Node2D
## Raio de Zeus fora da arena — a MESMA linguagem do 1º raio do chefe (marca_raio.gd): sombra escura larga, alvo
## redondo que enche até a borda real (90 px) e anel que se fecha no impacto, bordas brancas;
## som `raio_carga` → impacto com `raio_estalo`, raio ramificado, clarão localizado no chão e cicatriz com brasas.
## Fica no chão em (global_position), atrás do herói (quem cria põe este nó antes do jogador na árvore).
## Causa `dano` a quem estiver na coluna no instante do impacto.
signal caiu(acertou: bool)
@export var preparacao: float = 1.0
@export var duracao: float = 0.25
@export var dano: int = 1
@export var cor: Color = Color(0.72, 0.9, 1.0)
const MEIA := 45.0
const CICATRIZ := 1.4
var _t: float = 0.0
var _fase: int = 0  # 0 aviso, 1 impacto, 2 cicatriz (já não fere)
var _acertou: bool = false
var _semente: int = 0

func _ready() -> void:
	add_to_group(&"raios_marcados")  # a HUD dá prioridade ao aviso enquanto ele existe
	Audio.tocar("raio_carga", -5.0)
	_semente = randi()

func _physics_process(delta: float) -> void:
	_t += delta
	if _fase == 0 and _t >= preparacao:
		_fase = 1; _t = 0.0
		Audio.tocar("raio_estalo", -2.0); Efeitos.tremer(9.0, 0.3)
	if _fase == 1:
		var j := get_tree().get_first_node_in_group(&"jogador")
		if j and not _acertou:
			var cj := Rect2(j.global_position + Vector2(-25, -146), Vector2(50, 146))
			if cj.intersects(Rect2(global_position + Vector2(-MEIA, -400), Vector2(MEIA * 2, 400))):
				_acertou = j.receber_dano(dano)
				if _acertou and j.has_method("empurrar"): j.empurrar(Vector2(signf(j.global_position.x - global_position.x + 0.1) * 300.0, -280.0), 0.3)
		if _t >= duracao:
			caiu.emit(_acertou); _fase = 2; _t = 0.0; Audio.tocar("raio_dissipar", -8.0); remove_from_group(&"raios_marcados")
	if _fase == 2 and _t >= CICATRIZ: queue_free()
	queue_redraw()

func _caminho(topo: Vector2, base: Vector2, semente: int, n: int, amp: float) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new(); rng.seed = semente
	var pts := PackedVector2Array([topo])
	for i in range(1, n): pts.append(topo.lerp(base, float(i) / n) + Vector2(rng.randf_range(-amp, amp) * (1.0 - 0.75 * float(i) / n), 0))
	pts.append(base); return pts

func _traco(pts: PackedVector2Array, a: float, larg: float) -> void:
	draw_polyline(pts, Color(cor, 0.28 * a), larg * 2.6, true)
	draw_polyline(pts, Color(cor.lerp(Color.WHITE, 0.4), 0.85 * a), larg, true)
	draw_polyline(pts, Color(1, 1, 1, a), maxf(larg * 0.35, 1.5), true)

func _elipse(c: Vector2, rx: float, ry: float, cor_e: Color) -> void:
	var pts := PackedVector2Array()
	for a in 25: pts.append(c + Vector2(cos(TAU * a / 24.0) * rx, sin(TAU * a / 24.0) * ry))
	draw_colored_polygon(pts, cor_e)

func _anel(c: Vector2, rx: float, ry: float, cor_l: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for a in 33: pts.append(c + Vector2(cos(TAU * a / 32.0) * rx, sin(TAU * a / 32.0) * ry))
	draw_polyline(pts, cor_l, w, true)

func _draw() -> void:
	if _fase == 0:
		var k: float = clampf(_t / preparacao, 0.0, 1.0)
		MarcaRaio.desenhar(self, Vector2.ZERO, k, _t, false, cor)   # a mesma marca do 1º raio da arena
		var rng := RandomNumberGenerator.new(); rng.seed = int(_t * 20.0)
		if k > 0.45:  # carga descendo das nuvens: fio fraco que engrossa
			var fio := _caminho(Vector2(rng.randf_range(-30, 30), -420), Vector2(0, -260 + 200 * k), int(_t * 24.0), 6, 14.0)
			draw_polyline(fio, Color(cor, 0.35 * (k - 0.45) / 0.55), 2.0, true)
	elif _fase == 1:
		var sub: float = clampf(_t / duracao, 0.0, 1.0)
		var a: float = 1.0 if sub < 0.45 else clampf(1.0 - (sub - 0.45) / 0.55, 0.0, 1.0)
		if int(_t * 30.0) % 3 == 2: a *= 0.6
		var p := _caminho(Vector2(10, -720), Vector2.ZERO, _semente, 13, 26.0)
		_elipse(Vector2.ZERO, 120.0 * (1.0 - sub * 0.4), 26.0, Color(1, 1, 0.92, 0.55 * (1.0 - sub)))
		_elipse(Vector2.ZERO, MEIA, 11.0, Color(1, 1, 1, 0.85 * (1.0 - sub)))
		_traco(p, a, 9.0)
		for b in 4:
			var ini: Vector2 = p[3 + b * 2]
			var lr: float = -1.0 if (b + _semente) % 2 == 0 else 1.0
			_traco(_caminho(ini, ini + Vector2(lr * (50.0 + 20.0 * b), 70.0 + 30.0 * b), _semente + b, 5, 12.0), a * 0.8, 4.0)
		for i in 3:
			var ang: float = PI + (i + 0.5) * PI / 3.0
			_traco(_caminho(Vector2.ZERO, Vector2(cos(ang) * 60.0, sin(ang) * 22.0), _semente + 11 + i, 4, 8.0), a * 0.9, 3.0)
	else:  # cicatriz e brasas (inofensivo)
		var f: float = 1.0 - _t / CICATRIZ
		_elipse(Vector2.ZERO, MEIA + 10, 9.0, Color(0.12, 0.08, 0.05, 0.45 * f))
		var rng := RandomNumberGenerator.new(); rng.seed = _semente + 7
		for i in 10:
			var ang: float = rng.randf_range(-PI, 0.0); var v: float = rng.randf_range(80, 200)
			var q := Vector2(cos(ang) * v * _t, sin(ang) * v * _t + 420.0 * _t * _t)
			if q.y < 2.0: draw_circle(q, 2.2 * f + 0.5, Color(1, 0.95, 0.7, 0.9 * f))
