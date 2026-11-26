extends Node2D
## Puzzle do Jardim: um facho de sol desce sobre o espelho; o jogador gira o espelho (ação "interagir")
## até o reflexo acender o receptor sobre o portal. Sem punição: pode girar quantas vezes quiser.
## Animação: o espelho gira com leve passada do ponto (e o reflexo varre junto), um brilho atravessa o vidro,
## setas correm pelo reflexo mostrando para onde ele aponta e um ponto de luz marca onde ele bate.
## Ao alinhar, o receptor "carrega" (anel se fecha) e só então acende → sinal `ativado`.
signal ativado

const ANGULOS := [0.0, 30.0, 60.0, 90.0, -60.0, -30.0]  # rotação do espelho (graus); -60 acerta o receptor
const SOL := Vector2(0.4157, 1.0)      # direção do facho que vem do céu (mesma dos fachos do cenário)
const CHAO := 574.0
const TEX_BASE := "res://assets/cenario/afrodite/espelho_pedestal.png"
const TEX_CORPO := "res://assets/cenario/afrodite/espelho_moldura.png"
const TEX_RECEPTOR := "res://assets/cenario/afrodite/receptor.png"
const TEX_RECEPTOR_ATIVO := "res://assets/cenario/afrodite/receptor_aceso.png"
const ALTURA_BASE := 130.0
const ALTURA_CORPO := 70.0
const Y_PIVO := -106.0
const CARGA := 0.7                     # segundos para o receptor acender depois de alinhado
@export var receptor: Vector2 = Vector2(1028, 379)  # posição global do disco
@export var raio_receptor: float = 28.0
@export var alcance_interacao: float = 80.0
var estado: int = 0
var resolvido: bool = false            # receptor aceso (o portal pode reagir)
var _carga: float = -1.0               # >= 0: alinhado, carregando o receptor
var _corpo: Sprite2D
var _disco: Sprite2D
var _vidro: ShaderMaterial
var _t: float = 0.0
var _perto: bool = false
var _fonte: Font
var _flash: float = 0.0  # destaque da ativação (1 → 0)
var _ang: float = 0.0    # ângulo visual (animado)
var _tw: Tween

func _ready() -> void:
	z_index = 2
	var base := Sprite2D.new(); base.texture = load(TEX_BASE)
	base.scale = Vector2.ONE * (ALTURA_BASE / base.texture.get_height()); base.position = Vector2(0, -ALTURA_BASE / 2.0); add_child(base)
	_corpo = Sprite2D.new(); _corpo.texture = load(TEX_CORPO)
	_corpo.scale = Vector2.ONE * (ALTURA_CORPO / _corpo.texture.get_height()); _corpo.position = Vector2(0, Y_PIVO); add_child(_corpo)
	_vidro = ShaderMaterial.new(); _vidro.shader = load("res://shaders/vidro_espelho.gdshader"); _corpo.material = _vidro
	_disco = Sprite2D.new(); _disco.texture = load(TEX_RECEPTOR)
	_disco.scale = Vector2.ONE * (raio_receptor * 2.0 / _disco.texture.get_height()); _disco.top_level = true
	_disco.global_position = receptor; _disco.z_index = 3; add_child(_disco)
	_fonte = UiEstilo.fonte_titulo(700)
	_ang = ANGULOS[estado]; _corpo.rotation_degrees = _ang

func centro() -> Vector2:
	return global_position + _corpo.position

func _reflexo(ang_graus: float) -> Vector2:
	var d := SOL.normalized(); var n := Vector2.RIGHT.rotated(deg_to_rad(ang_graus))
	return d - 2.0 * d.dot(n) * n

func direcao_reflexo() -> Vector2:
	return _reflexo(ANGULOS[estado])

## Ponto onde o reflexo termina (receptor, chão ou borda) e se acertou o receptor.
func _trajeto(ang_graus: float = INF) -> Array:
	var o := centro(); var r := _reflexo(ANGULOS[estado] if ang_graus == INF else ang_graus)
	var rel := receptor - o; var proj := rel.dot(r)
	if proj > 0.0 and (rel - r * proj).length() <= raio_receptor:
		return [o + r * proj, true]
	var fim := o + r * 1400.0
	if r.y > 0.01: fim = o + r * ((CHAO - o.y) / r.y)  # bate no chão
	return [fim, false]

func _physics_process(delta: float) -> void:
	_t += delta
	var j := get_tree().get_first_node_in_group(&"jogador")
	_perto = j != null and absf(j.global_position.x - global_position.x) < alcance_interacao and absf(j.global_position.y - global_position.y) < 60
	if _perto and not resolvido and _carga < 0.0 and Input.is_action_just_pressed("interagir"):
		girar()
	_corpo.rotation_degrees = _ang
	_flash = maxf(_flash - delta * 0.8, 0.0)
	if _carga >= 0.0 and not resolvido:
		_carga += delta
		_disco.modulate = Color(1, 1, 1).lerp(Color(1.6, 1.2, 1.45), _carga / CARGA)
		if _carga >= CARGA: _acender()
	if resolvido:
		_disco.modulate = Color(1, 1, 1).lerp(Color(1.5, 1.25, 1.4), 0.5 + 0.5 * sin(_t * 3.0))
		_disco.rotation = sin(_t * 0.8) * 0.08
	queue_redraw()

func girar() -> void:
	estado = (estado + 1) % ANGULOS.size()
	Audio.tocar("ui_navegar", 0.0, 0.1)
	var alvo: float = ANGULOS[estado]
	if alvo - _ang > 180.0: _ang += 360.0
	elif _ang - alvo > 180.0: _ang -= 360.0
	if _tw: _tw.kill()
	_tw = create_tween().set_parallel()
	_tw.tween_property(self, "_ang", alvo, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_method(func(v: float): _vidro.set_shader_parameter("varredura", v), 0.0, 1.0, 0.45)
	_tw.tween_property(_corpo, "scale", _corpo.scale, 0.3).from(_corpo.scale * Vector2(1.08, 0.94)).set_trans(Tween.TRANS_SINE)
	_tw.chain().tween_callback(func(): _vidro.set_shader_parameter("varredura", -1.0))
	if _trajeto()[1] and not resolvido:
		_carga = 0.0
		_vidro.set_shader_parameter("aceso", 1.0)
		Audio.tocar("ui_confirmar", -4.0)

func _acender() -> void:
	resolvido = true; _carga = -1.0
	_disco.texture = load(TEX_RECEPTOR_ATIVO)
	Audio.tocar("checkpoint", 0.0); Efeitos.faiscas(receptor, Color(1, 0.75, 0.85), 30); _flash = 1.0
	ativado.emit()

## Restaura o puzzle resolvido (progresso salvo).
func ja_resolvido() -> void:
	estado = ANGULOS.find(-60.0); resolvido = true; _ang = ANGULOS[estado]; _corpo.rotation_degrees = _ang
	_vidro.set_shader_parameter("aceso", 1.0)
	_disco.texture = load(TEX_RECEPTOR_ATIVO)

func _draw() -> void:
	var o := centro() - global_position
	var pulso := 0.5 + 0.5 * sin(_t * 3.0)
	# facho de sol vindo do céu
	var topo := o - SOL.normalized() * (o.y + global_position.y + 40.0) / SOL.normalized().y
	var cor_sol := Color(1, 0.95, 0.7)
	draw_line(topo, o, Color(cor_sol, 0.12), 26.0, true)
	draw_line(topo, o, Color(cor_sol, 0.55), 5.0, true)
	draw_circle(o, 16.0 + 3.0 * pulso, Color(1, 0.97, 0.8, 0.25))
	# reflexo (segue o ângulo animado: varre a cena enquanto o espelho gira)
	var tr := _trajeto(_ang); var fim: Vector2 = tr[0] - global_position; var acertou: bool = tr[1] and absf(_ang - ANGULOS[estado]) < 2.0
	var cor := Color(1, 0.7, 0.85) if acertou else Color(1, 0.92, 0.75)
	var largo: float = 18.0 + 30.0 * _flash + (6.0 if acertou else 0.0)
	var halo: float = 0.18 + 0.1 * pulso + 0.3 * _flash
	if resolvido and _flash <= 0.0: largo = 10.0; halo = 0.1  # depois de aceso, o feixe fica discreto para não disputar com o combate
	draw_line(o, fim, Color(cor, halo), largo, true)
	draw_line(o, fim, Color(cor, 0.85), 4.0 + 4.0 * _flash, true)
	if acertou: draw_line(o, fim, Color(1, 1, 1, 0.6 + 0.4 * _flash), 2.0, true)
	var dirv: Vector2 = (fim - o).normalized(); var comp: float = (fim - o).length()
	# setas correndo pelo reflexo: mostram para onde a luz vai
	if not resolvido:
		var passo := 46.0; var desl: float = fmod(_t * 120.0, passo)
		var n: int = int(comp / passo)
		for i in n:
			var d: float = i * passo + desl
			if d < 30.0 or d > comp - 18.0: continue
			var p: Vector2 = o + dirv * d; var a: float = 0.75 * sin(PI * d / comp)
			var ort := dirv.orthogonal() * 6.0
			draw_polyline(PackedVector2Array([p - dirv * 7.0 + ort, p, p - dirv * 7.0 - ort]), Color(1, 1, 1, a), 2.5, true)
	# onde a luz bate
	if not acertou:
		if absf(fim.y + global_position.y - CHAO) < 2.0:  # mancha de luz no chão
			var pts := PackedVector2Array()
			for a in 20: pts.append(fim + Vector2(cos(TAU * a / 20.0) * 22.0, sin(TAU * a / 20.0) * 5.0))
			draw_colored_polygon(pts, Color(1, 0.95, 0.75, 0.45 + 0.2 * pulso))
		else:
			draw_circle(fim, 9.0 + 3.0 * pulso, Color(cor, 0.5))
		for k in 4:  # cintilação em cruz
			var v := Vector2.RIGHT.rotated(k * PI / 2.0 + _t) * (10.0 + 4.0 * pulso)
			draw_line(fim, fim + v, Color(1, 1, 1, 0.7), 2.0, true)
	# pétalas discretas acompanhando o feixe (assinatura de Afrodite): pequenas, rosadas, sem brilho
	for i in 7:
		var fpos: float = fmod(i / 7.0 + _t * 0.06, 1.0)
		var pp: Vector2 = o + dirv * comp * fpos + dirv.orthogonal() * (10.0 * sin(_t * 1.7 + i * 2.1))
		var ang: float = _t * 1.3 + i
		var pet := PackedVector2Array()
		for a in 9: pet.append(pp + Vector2(cos(TAU * a / 8.0) * 7.0, sin(TAU * a / 8.0) * 3.4).rotated(ang))
		draw_colored_polygon(pet, Color(1, 0.6, 0.75, 0.85 * sin(fpos * PI)))
	var rc := receptor - global_position
	if _carga >= 0.0 and not resolvido:  # carregando: o anel se fecha em volta do disco
		var f: float = clampf(_carga / CARGA, 0.0, 1.0)
		draw_arc(rc, raio_receptor + 9.0, -PI / 2.0, -PI / 2.0 + TAU * f, 40, Color(1, 0.85, 0.95, 0.95), 5.0, true)
		draw_circle(rc, raio_receptor + 6.0 + 10.0 * f, Color(1, 0.7, 0.85, 0.18 + 0.2 * f))
	if resolvido:  # receptor aceso: halo pulsando, raios girando e anel que se expande na ativação
		draw_circle(rc, raio_receptor + 14.0 + 4.0 * pulso, Color(1, 0.7, 0.85, 0.22))
		for k in 8:
			var v := Vector2.RIGHT.rotated(_t * 0.6 + k * TAU / 8.0)
			draw_line(rc + v * (raio_receptor + 6.0), rc + v * (raio_receptor + 18.0 + 6.0 * pulso), Color(1, 0.85, 0.92, 0.45), 3.0, true)
		if _flash > 0.0: draw_arc(rc, raio_receptor + 10.0 + 90.0 * (1.0 - _flash), 0, TAU, 48, Color(1, 0.85, 0.95, _flash), 5.0, true)
	# alvo: anel pulsando em volta do disco enquanto não acende
	if not resolvido and _carga < 0.0:
		draw_arc(rc, raio_receptor + 8.0 + 4.0 * pulso, 0, TAU, 40, Color(1, 0.85, 0.5, 0.5), 3.0, true)
		draw_arc(rc, raio_receptor + 20.0 + 10.0 * fmod(_t * 0.8, 1.0), 0, TAU, 40, Color(1, 0.9, 0.6, 0.45 * (1.0 - fmod(_t * 0.8, 1.0))), 2.0, true)  # onda saindo do alvo
		if EstadoTeste.com_dicas():  # o tutorial diz o que é o disco
			var tx := "LEVE A LUZ ATÉ AQUI"; var w: float = _fonte.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string_outline(_fonte, rc + Vector2(-raio_receptor - 18.0 - w, 6.0), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 6, Color(0.05, 0.03, 0.02))
			draw_string(_fonte, rc + Vector2(-raio_receptor - 18.0 - w, 6.0), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.92, 0.65, 0.75 + 0.25 * pulso))
	# instrução no próprio objeto
	if _perto and not resolvido and _carga < 0.0:  # "E · Girar espelho" só enquanto dá para interagir
		var txt := "Girar espelho"; var tam := 18
		var kt := Controles.tecla("interagir"); var kw: float = maxf(30.0, _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 14.0)
		var w: float = _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var total: float = kw + 8.0 + w
		var x0: float = -total / 2.0; var y0: float = -168.0 - 2.0 * pulso
		var tecla := Rect2(x0, y0 - 22, kw, 30)
		draw_rect(tecla.grow(2), Color(0.05, 0.03, 0.02, 0.85)); draw_rect(tecla, Color(1, 0.9, 0.6)); draw_rect(tecla, Color(0.4, 0.25, 0.1), false, 2.0)
		draw_string(_fonte, Vector2(x0 + (kw - _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) / 2.0, y0), kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.2, 0.1, 0.05))
		draw_string_outline(_fonte, Vector2(x0 + kw + 8, y0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.05, 0.03, 0.02))
		draw_string(_fonte, Vector2(x0 + kw + 8, y0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 0.92, 0.65))
