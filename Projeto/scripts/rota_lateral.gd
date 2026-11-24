extends Node2D
## Rota lateral do Estige (filho da cena area05_hades): alternativa à ponte.
## Alavanca no chão à esquerda → a ponte levadiça baixa (correntes, som, poeira) → rota alta pela arquitetura do fundo:
## ressalto junto ao portão esquerdo → sacada do prédio da esquerda → levadiça → salto → terraço do templo → saída.
## A rota passa por cima da ponte, longe das almas e da água. Sair por aqui vale mesmo com almas vivas na ponte.
## Estado não é salvo: reiniciar a área ou retomar pelo menu reinicia a alavanca e as almas.
## Chão = calçada pintada (y 655). Cada degrau sobe no máximo ~115 px (o pulo alcança 136).
const ALAVANCA := Vector2(1010, 655)    # depois da ponte, à direita: só funciona quando as almas caem
const DEGRAU := Vector2(340, 655)       # bloco de pedra no lugar antigo da alavanca (tampo y 607 = degrau até as pedras)
const PLAT_1 := [125.0, 225.0, 540.0]   # margem de pedras à esquerda
const PLAT_2 := [215.0, 330.0, 432.0]   # base do templo da esquerda
const PLAT_2B := [300.0, 455.0, 335.0]  # topo da escadaria (onde a levadiça se apoia)
const LEVADICA := [455.0, 625.0, 335.0]  # ponte levadiça: x da dobradiça, x da ponta, y
const PLAT_3 := [700.0, 830.0, 305.0]   # terraço do templo do meio (longe demais da escadaria sem a levadiça)
const SAIDA_X := 790.0                  # porta do templo do meio
var _ang_alavanca: float = -0.6
var arena: Node2D
var aberta: bool = false
var _ang: float = -PI / 2.0  # levadiça em pé (-90°) → deitada (0°)
var _t: float = 0.0
var _perto: bool = false
var _corpo_levadica: StaticBody2D
var _spr_levadica: Sprite2D
var _flash: float = 0.0
var _dica_salto: bool = false
var _pousou: float = 0.0   # 1 → 0 depois que a levadiça encosta: destaque "já dá para atravessar"
var _fonte: Font

func _ready() -> void:
	arena = get_parent()
	z_index = 1
	_fonte = UiEstilo.fonte_titulo(700)
	call_deferred("_montar")

func _montar() -> void:
	_pedra(0, PLAT_1); _pedra(0, PLAT_2); _pedra(0, PLAT_2B); _pedra(2, PLAT_3)
	# o pedestal da alavanca é um degrau (só por cima)
	var deg := StaticBody2D.new(); deg.position = DEGRAU + Vector2(0, -48); add_child(deg)
	var cd := CollisionShape2D.new(); var rd := RectangleShape2D.new(); rd.size = Vector2(56, 10); cd.shape = rd; cd.position = Vector2(0, 5); cd.one_way_collision = true; deg.add_child(cd)
	# ponte levadiça: sprite da arte do piso girando na dobradiça; colisão só depois de baixar
	_spr_levadica = Sprite2D.new(); _spr_levadica.texture = load("res://assets/cenario/hades/lateral_plat_1.png"); _spr_levadica.centered = false
	var larg: float = LEVADICA[1] - LEVADICA[0]
	_spr_levadica.scale = Vector2.ONE * (larg / _spr_levadica.texture.get_width()); _spr_levadica.position = Vector2(LEVADICA[0], LEVADICA[2])
	_spr_levadica.rotation = _ang; add_child(_spr_levadica)
	_corpo_levadica = StaticBody2D.new(); _corpo_levadica.position = Vector2(LEVADICA[0], LEVADICA[2]); add_child(_corpo_levadica)
	var col := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(larg, 30); col.shape = r; col.position = Vector2(larg / 2, 15); col.one_way_collision = true; col.disabled = true; col.name = "C"
	_corpo_levadica.add_child(col)

func _pedra(i: int, p: Array) -> void:
	var corpo := StaticBody2D.new(); corpo.position = Vector2(p[0], p[2]); add_child(corpo)
	var larg: float = p[1] - p[0]
	var s := Sprite2D.new(); s.texture = load("res://assets/cenario/hades/lateral_plat_%d.png" % i); s.centered = false
	s.scale = Vector2.ONE * (larg / s.texture.get_width()); s.position = Vector2(0, 3); corpo.add_child(s)
	if i == 0: s.scale.y *= 0.55  # ressalto e sacada: lajes finas presas à arquitetura, não rochas flutuando
	s.modulate = Color(0.78, 0.84, 0.82)  # no tom frio das pedras pintadas (sem o violeta da arte original)
	var col := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(larg, 30); col.shape = r; col.position = Vector2(larg / 2, 15)
	col.one_way_collision = true; corpo.add_child(col)  # dá para passar por baixo e subir pulando

func _physics_process(delta: float) -> void:
	_t += delta; _flash = maxf(_flash - delta, 0.0); _pousou = maxf(_pousou - delta * 0.35, 0.0)
	var j: Node2D = arena.jogador if arena and "jogador" in arena else null
	if j == null: return
	_perto = not aberta and absf(j.global_position.x - ALAVANCA.x) < 70 and absf(j.global_position.y - ALAVANCA.y) < 60
	if _perto and Input.is_action_just_pressed("interagir"):
		if liberada(): puxar()
		else: Audio.tocar("escudo_bloqueio", -8.0); arena.hud.dica("Travada pelas almas: derrote-as primeiro.", 2.5)
	if aberta and _ang < 0.0:
		_ang = minf(_ang + delta * 2.2, 0.0); _spr_levadica.rotation = _ang
		if _ang >= 0.0:
			_corpo_levadica.get_node("C").disabled = false
			Audio.tocar("aterrissar", 2.0, 0.0); Efeitos.tremer(6.0, 0.25); _pousou = 1.0
			Efeitos.faiscas(Vector2(LEVADICA[1], LEVADICA[2]), Color(0.5, 1, 0.65), 16)
	# dica do salto quando o jogador chega à ponta da levadiça
	if aberta and not _dica_salto and j.global_position.x > LEVADICA[0] + 40 and absf(j.global_position.y - LEVADICA[2]) < 10:
		_dica_salto = true; arena.hud.dica("%s · salte até a trilha de pedra" % Controles.tecla("pular"), 3.0, "salto_estige")
	# saída lateral
	if j.global_position.x > SAIDA_X - 12 and absf(j.global_position.y - PLAT_3[2]) < 12:
		arena.sair_por_rota("rota lateral")
	queue_redraw()

## A alavanca só funciona depois que todas as almas caem.
func liberada() -> bool:
	return get_tree().get_nodes_in_group(&"inimigos").is_empty()

func puxar() -> void:
	if aberta or not liberada(): return
	aberta = true; _flash = 1.0
	create_tween().tween_property(self, "_ang_alavanca", 0.75, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.tocar("checkpoint", 0.0); Audio.tocar("correntes_baixar", 0.0)  # catraca dura o tempo da descida
	Efeitos.faiscas(ALAVANCA + Vector2(0, -60), Color(0.5, 1, 0.65), 20)
	arena.hud.dica("A levadiça baixou: volte à esquerda e suba pelas pedras.", 3.5)
	arena.hud.mostrar_objetivo("Trilha aberta: suba pelas pedras até a escadaria, cruze a levadiça e entre no portal da porta do templo.", 6.0)

func _draw() -> void:
	var verde := Color(0.45, 1, 0.6)
	var pulso: float = 0.5 + 0.5 * sin(_t * 3.0)
	_desenhar_apoios()
	_desenhar_alavanca(verde, pulso)
	var b := ALAVANCA
	# correntes da levadiça (do topo da coluna até a ponta)
	var topo := Vector2(LEVADICA[0] - 8, LEVADICA[2] - 150)
	var ponta_lev := Vector2(LEVADICA[0], LEVADICA[2]) + Vector2(cos(_ang), sin(_ang)) * (LEVADICA[1] - LEVADICA[0])
	draw_rect(Rect2(topo.x - 10, topo.y - 10, 20, LEVADICA[2] - topo.y + 20), Color(0.16, 0.18, 0.17))
	for k in 12:
		var p := topo.lerp(ponta_lev, k / 11.0)
		_elo(p, Color(0.35, 0.38, 0.36) if not aberta else Color(0.55, 0.85, 0.6))
	# bordas caminháveis com musgo luminoso (lê-se a trilha no fundo escuro); pontas do salto marcadas
	for pl in [PLAT_1, PLAT_2, PLAT_2B, PLAT_3]: _borda(pl[0], pl[1], pl[2], pulso)
	if _ang >= 0.0:
		_borda(LEVADICA[0], LEVADICA[1], LEVADICA[2], pulso)
		if _pousou > 0.0:  # levadiça acabou de encostar: brilho e setas mostrando o caminho
			draw_rect(Rect2(LEVADICA[0], LEVADICA[2] - 6, LEVADICA[1] - LEVADICA[0], 8), Color(0.7, 1, 0.8, 0.5 * _pousou))
			for i in 3:
				var xs: float = LEVADICA[0] + 30.0 + i * 40.0 + fmod(_t * 40.0, 40.0)
				draw_polyline(PackedVector2Array([Vector2(xs - 6, LEVADICA[2] - 30), Vector2(xs + 4, LEVADICA[2] - 22), Vector2(xs - 6, LEVADICA[2] - 14)]), Color(0.8, 1, 0.85, 0.9 * _pousou), 3.0, true)
	elif aberta:  # descendo: a ponta deixa um rastro claro (lê-se o movimento)
		var pl := Vector2(LEVADICA[0], LEVADICA[2]) + Vector2(cos(_ang), sin(_ang)) * (LEVADICA[1] - LEVADICA[0])
		draw_arc(Vector2(LEVADICA[0], LEVADICA[2]), LEVADICA[1] - LEVADICA[0], _ang - 0.35, _ang, 10, Color(0.7, 1, 0.8, 0.5), 4.0, true)
		draw_circle(pl, 6.0, Color(0.8, 1, 0.85, 0.9))
	if aberta and _ang >= 0.0:  # arco tracejado do salto: da ponta da levadiça até a trilha de cima
		var a0 := Vector2(LEVADICA[1] - 6.0, LEVADICA[2] - 8.0); var a1 := Vector2(PLAT_3[0] + 14.0, PLAT_3[2] - 8.0)
		for i in 9:
			if i % 2 == 1: continue
			var f0: float = i / 9.0; var f1: float = (i + 1) / 9.0
			var p0 := a0.lerp(a1, f0) + Vector2(0, -70.0 * sin(PI * f0)); var p1 := a0.lerp(a1, f1) + Vector2(0, -70.0 * sin(PI * f1))
			draw_line(p0, p1, Color(0.75, 1, 0.82, 0.45 + 0.25 * pulso), 3.0, true)
	if aberta:  # área de pouso do salto: faixa verde viva no começo do terraço
		draw_rect(Rect2(PLAT_3[0] + 4, PLAT_3[2] - 4, 70, 6), Color(0.6, 1, 0.7, 0.45 + 0.3 * pulso))
		for x in [LEVADICA[1] - 6.0, PLAT_3[0] + 6.0]:
			draw_circle(Vector2(x, (LEVADICA[2] if x < LEVADICA[1] + 1.0 else PLAT_3[2]) - 6.0), 5.0 + 1.5 * pulso, Color(0.6, 1, 0.7, 0.9))
	# brilho na abertura
	if _flash > 0.0: draw_circle(b + Vector2(0, -50), 30.0 + 60.0 * (1.0 - _flash), Color(verde, 0.4 * _flash))
	# saída: a porta do templo do meio acende (a pintura já tem a porta)
	var ax := SAIDA_X; var ay: float = PLAT_3[2]
	draw_rect(Rect2(ax - 18, ay - 78, 36, 78), Color(verde, (0.22 + 0.14 * pulso) if aberta else 0.08))
	draw_arc(Vector2(ax, ay - 78), 18.0, PI, TAU, 16, Color(verde, (0.35 + 0.2 * pulso) if aberta else 0.12), 3.0, true)
	_texto(Vector2(ax, ay - 96), "SAÍDA", 15, Color(0.8, 1, 0.85, 0.9 if aberta else 0.45))
	if aberta:  # portal para a próxima fase na porta do templo (fim da trilha)
		var pc := Vector2(ax, ay - 40)
		for i in 4: draw_arc(pc, 26.0 + i * 7.0 + pulso * 4.0, -PI, PI, 32, Color(verde, 0.5 - i * 0.11), 4.0, true)
	# instrução na alavanca, só ao alcance
	if _perto:
		var txt := "Puxar alavanca" if liberada() else "Derrote as almas"; var w: float = _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var kt := Controles.tecla("interagir"); var kw: float = maxf(30.0, _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 14.0)
		var x0: float = b.x - (kw + 8.0 + w) / 2.0; var y0: float = b.y - 120.0 - 2.0 * pulso
		var tecla := Rect2(x0, y0 - 22, kw, 30)
		draw_rect(tecla.grow(2), Color(0.05, 0.03, 0.02, 0.85)); draw_rect(tecla, Color(1, 0.9, 0.6)); draw_rect(tecla, Color(0.4, 0.25, 0.1), false, 2.0)
		draw_string(_fonte, Vector2(x0 + (kw - _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) / 2.0, y0), kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.2, 0.1, 0.05))
		draw_string_outline(_fonte, Vector2(x0 + kw + 8, y0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.05, 0.03, 0.02))
		draw_string(_fonte, Vector2(x0 + kw + 8, y0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.92, 0.65))

## Alavanca: pedestal de pedra lavrada com runa, braço de bronze com punho e cristal, corrente presa à parede.
func _desenhar_alavanca(verde: Color, pulso: float) -> void:
	var b := ALAVANCA
	var esc := Color(0.04, 0.05, 0.05)
	# corrente do mecanismo: sai do pedestal e sobe pela parede até a coluna da levadiça
	# corrente do mecanismo: sobe do pedestal pela parede e corre no alto da caverna até a coluna da levadiça
	var c0 := b + Vector2(18, -30); var c_alto := Vector2(b.x + 18, 150); var c1 := Vector2(LEVADICA[0] - 8, LEVADICA[2] - 160)
	var cor_c: Color = Color(0.32, 0.35, 0.33) if not aberta else Color(0.5, 0.75, 0.55)
	for k in 12: _elo(c0.lerp(c_alto, k / 11.0), cor_c)
	for k in 34: _elo(c_alto.lerp(c1, k / 33.0) + Vector2(0, 28.0 * sin(PI * k / 33.0) * (0.4 if aberta else 1.0)), cor_c)
	# degrau de pedra no lugar antigo da alavanca (leva às pedras da esquerda)
	var dg := DEGRAU
	draw_colored_polygon(PackedVector2Array([dg + Vector2(-34, 0), dg + Vector2(34, 0), dg + Vector2(28, -48), dg + Vector2(-28, -48)]), Color(0.16, 0.18, 0.18))
	draw_line(dg + Vector2(-28, -48), dg + Vector2(28, -48), Color(0.72, 0.82, 0.8, 0.4), 2.0)
	draw_polyline(PackedVector2Array([dg + Vector2(-34, 0), dg + Vector2(-28, -48), dg + Vector2(28, -48), dg + Vector2(34, 0)]), Color(0.04, 0.05, 0.05), 3.0, true)
	# pedestal: base larga, corpo e tampo chanfrado
	draw_colored_polygon(PackedVector2Array([b + Vector2(-34, 0), b + Vector2(34, 0), b + Vector2(30, -10), b + Vector2(-30, -10)]), Color(0.13, 0.15, 0.15))
	draw_rect(Rect2(b.x - 25, b.y - 40, 50, 30), Color(0.17, 0.19, 0.19))
	draw_colored_polygon(PackedVector2Array([b + Vector2(-30, -40), b + Vector2(30, -40), b + Vector2(24, -48), b + Vector2(-24, -48)]), Color(0.26, 0.29, 0.28))
	draw_polyline(PackedVector2Array([b + Vector2(-34, 0), b + Vector2(-30, -10), b + Vector2(-25, -10), b + Vector2(-25, -40), b + Vector2(-30, -40), b + Vector2(-24, -48), b + Vector2(24, -48), b + Vector2(30, -40), b + Vector2(25, -40), b + Vector2(25, -10), b + Vector2(30, -10), b + Vector2(34, 0)]), esc, 3.0, true)
	draw_line(b + Vector2(-22, -38), b + Vector2(22, -38), Color(0.4, 0.44, 0.42, 0.6), 1.5)  # luz no chanfro
	for k in 5: draw_line(b + Vector2(-25, -12 - k * 6), b + Vector2(25, -12 - k * 6), Color(0, 0, 0, 0.08 + 0.03 * k), 6.0)  # sombra subindo
	draw_line(b + Vector2(-25, -40), b + Vector2(-25, -10), Color(0.32, 0.36, 0.34, 0.8), 2.0)  # aresta iluminada
	draw_polyline(PackedVector2Array([b + Vector2(12, -40), b + Vector2(16, -30), b + Vector2(13, -22)]), Color(0.05, 0.06, 0.05, 0.7), 1.5)  # rachadura
	# runa do Estige no pedestal: acesa enquanto a alavanca espera
	var cr: Color = Color(verde, 0.55 + 0.35 * pulso) if not aberta else Color(0.3, 0.42, 0.36, 0.6)
	if not aberta and not liberada(): cr = Color(0.75, 0.25, 0.2, 0.75)  # travada: runa apagada em vermelho
	draw_arc(b + Vector2(0, -25), 8.0, 0, TAU, 16, cr, 2.0, true)
	draw_line(b + Vector2(0, -33), b + Vector2(0, -17), cr, 2.0); draw_line(b + Vector2(-6, -22), b + Vector2(6, -28), cr, 2.0)
	# fenda e braço de bronze
	draw_rect(Rect2(b.x - 5, b.y - 50, 10, 6), esc)
	var eixo := b + Vector2(0, -48)
	var dir := Vector2(sin(_ang_alavanca), -cos(_ang_alavanca))
	var ponta := eixo + dir * 58.0
	draw_line(eixo, ponta, esc, 11.0, true); draw_line(eixo, ponta, Color(0.62, 0.45, 0.2), 7.0, true)
	draw_line(eixo + dir.orthogonal() * 2.0, ponta + dir.orthogonal() * 2.0, Color(0.9, 0.72, 0.4, 0.7), 2.0, true)  # brilho do metal
	draw_circle(eixo, 7.0, esc); draw_circle(eixo, 5.0, Color(0.55, 0.4, 0.18))
	# punho com cristal
	draw_circle(ponta, 11.0, esc); draw_circle(ponta, 8.5, Color(0.55, 0.4, 0.18))
	var livre: bool = liberada()
	draw_circle(ponta, 5.5, (verde if livre else Color(0.55, 0.2, 0.16)) if not aberta else Color(0.3, 0.42, 0.36))
	if not aberta and livre: draw_circle(ponta, 15.0 + 4.0 * pulso, Color(verde, 0.22))  # acesa só quando as almas caem

func _borda(x0: float, x1: float, y: float, pulso: float) -> void:
	# quina caminhável: fio frio e discreto (lê-se a borda sem competir com a alavanca, o pouso e a saída)
	draw_line(Vector2(x0 + 4, y + 2), Vector2(x1 - 4, y + 2), Color(0, 0, 0, 0.5), 5.0)
	draw_line(Vector2(x0 + 4, y), Vector2(x1 - 4, y), Color(0.72, 0.82, 0.8, 0.32 + 0.08 * pulso), 2.0)

## Apoios: cada laje se prende à arquitetura — pilar de pedra até o chão, mísulas cravadas na parede do templo
## da esquerda e correntes presas ao alto; o terraço do templo do meio tem colunas até a água.
func _desenhar_apoios() -> void:
	var pedra := Color(0.14, 0.17, 0.17); var luz := Color(0.27, 0.32, 0.31); var esc := Color(0.04, 0.05, 0.05, 0.8)
	var pilar := func(x: float, y0: float, y1: float, larg: float) -> void:  # some na névoa embaixo (não é um bloco)
		var n: int = int((y1 - y0) / 12.0)
		for k in n:
			var a: float = 1.0 - smoothstep(0.45, 1.0, float(k) / n)
			var yy: float = y0 + k * 12.0
			draw_rect(Rect2(x - larg / 2, yy, larg, 12.5), Color(pedra, 0.95 * a))
			draw_line(Vector2(x - larg / 2 + 2, yy), Vector2(x - larg / 2 + 2, yy + 12), Color(luz, 0.8 * a), 2.0)
			draw_line(Vector2(x + larg / 2 - 1, yy), Vector2(x + larg / 2 - 1, yy + 12), Color(esc, 0.7 * a), 2.0)
			if k % 2 == 1: draw_line(Vector2(x - larg / 2, yy), Vector2(x + larg / 2, yy), Color(esc, 0.6 * a), 1.5)
		draw_rect(Rect2(x - larg / 2 - 4, y0 - 2, larg + 8, 7), luz)  # capitel
	var misula := func(x: float, y: float, lado: float) -> void:  # suporte triangular preso à parede
		draw_colored_polygon(PackedVector2Array([Vector2(x, y + 4), Vector2(x + lado * 46, y + 4), Vector2(x, y + 44)]), pedra)
		draw_polyline(PackedVector2Array([Vector2(x + lado * 46, y + 4), Vector2(x, y + 44)]), esc, 2.0, true)
	var corrente := func(a: Vector2, b: Vector2) -> void:
		for k in 9: _elo(a.lerp(b, k / 8.0), Color(0.3, 0.33, 0.32))
	pilar.call(175.0, PLAT_1[2] + 8.0, 655.0, 26.0)                        # margem de pedras: pilar até o chão
	misula.call(PLAT_2[0] + 2.0, PLAT_2[2] + 4.0, 1.0)                     # base do templo: mísula na parede
	corrente.call(Vector2(PLAT_2[1] - 12.0, PLAT_2[2] - 4.0), Vector2(PLAT_2[1] + 8.0, PLAT_2[2] - 120.0))
	pilar.call(PLAT_2B[1] - 30.0, PLAT_2B[2] + 8.0, PLAT_2[2] + 40.0, 26.0)  # topo da escadaria apoiado num pilar curto
	misula.call(PLAT_2B[0] + 4.0, PLAT_2B[2] + 4.0, 1.0)
	corrente.call(Vector2(PLAT_2B[0] + 16.0, PLAT_2B[2] - 4.0), Vector2(PLAT_2B[0] + 40.0, PLAT_2B[2] - 130.0))
	for x in [PLAT_3[0] + 24.0, PLAT_3[1] - 24.0]: pilar.call(x, PLAT_3[2] + 8.0, 560.0, 18.0)  # terraço: colunas até a água

func _elo(p: Vector2, c: Color) -> void:
	var pts := PackedVector2Array()
	for a in 13: pts.append(p + Vector2(cos(TAU * a / 12.0) * 4.0, sin(TAU * a / 12.0) * 6.0))
	draw_polyline(pts, Color(0, 0, 0, 0.6), 4.0, true); draw_polyline(pts, c, 2.0, true)

func _texto(pos: Vector2, txt: String, tam: int, c: Color) -> void:
	var w: float = _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string_outline(_fonte, pos - Vector2(w / 2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.03, 0.05, 0.04))
	draw_string(_fonte, pos - Vector2(w / 2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)
