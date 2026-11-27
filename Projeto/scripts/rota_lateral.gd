extends Node2D
## Rota alta do Estige (filho da cena area05_hades). A alavanca, à direita, só funciona depois que as almas caem.
## Ao puxá-la, uma onda de luz verde corre pela água até a esquerda e as RUÍNAS EMERGEM do Estige: um toco de coluna
## rompe a calçada, duas colunas e um pórtico sobem da água, formando degraus até a porta do templo (saída).
## Sem correntes, pilares desenhados nem levadiça: tudo é arte pintada (assets/cenario/hades/ruina_*.png).
## Estado não é salvo: reiniciar a área ou retomar pelo menu reinicia a alavanca e as almas.
## Chão = calçada pintada (y 655); água pintada até y ≈ 548. Cada degrau sobe no máximo ~110 px (o pulo alcança 136).
const ALAVANCA := Vector2(1010, 655)
const AGUA_Y := 548.0
## [x0, x1, topo (y caminhável), arte, base (onde some: chão ou água), espelhar]
const RUINAS := [
	[380.0, 460.0, 545.0, "ruina_coluna_b", 652.0, false],   # toco que rompe a calçada (base no chão)
	[490.0, 570.0, 445.0, "ruina_coluna_a", 540.0, false],    # a água pintada está em perspectiva: quanto mais ao fundo,
	[600.0, 680.0, 350.0, "ruina_coluna_b", 500.0, true],     # mais alta a linha d'água (a base de cada ruína acompanha)
	[700.0, 830.0, 305.0, "ruina_capitel", 425.0, false],     # pórtico diante da porta do templo
]
## medidas da arte: largura da tex, x0 e x1 do capitel (parte caminhável), y do topo plano (px da textura)
const ARTE := {"ruina_coluna_a": [114.0, 396.0, 119.0], "ruina_coluna_b": [13.0, 428.0, 30.0], "ruina_capitel": [78.0, 938.0, 55.0]}  # medido no alfa (faixa >60% opaca)
const SAIDA_X := 790.0
var _ang_alavanca: float = -0.6
var arena: Node2D
var aberta: bool = false
var _t: float = 0.0
var _perto: bool = false
var _flash: float = 0.0
var _fonte: Font
var _sub: Array = []        # 0 submersa → 1 emersa, por ruína
var _spr: Array = []
var _col: Array = []
var _onda := -1.0           # luz correndo pela água (0 → 1), da alavanca até a primeira ruína
var _respingos: Array = []  # [pos, vel, vida, tam]
var _dica_dada := false
var reagiu := false          # as almas caíram: a alavanca acende e as ruínas espiam da água (mostra o que ela libera)
var _reacao := 0.0           # 1 → 0: feixe e anel na alavanca
var alcancou: Array = [false, false, false, false]   # degraus em que o herói já pisou (a luz forte vai para o próximo)

func _ready() -> void:
	arena = get_parent()
	z_index = 1
	_fonte = UiEstilo.fonte_titulo(700)
	call_deferred("_montar")

func _montar() -> void:
	for i in RUINAS.size():
		var r: Array = RUINAS[i]
		var s := Sprite2D.new(); s.texture = load("res://assets/cenario/hades/%s.png" % r[3]); s.centered = false
		s.region_enabled = true; s.flip_h = r[5]; s.modulate = Color(0.86, 0.92, 0.9); add_child(s); _spr.append(s)
		var corpo := StaticBody2D.new(); corpo.position = Vector2(r[0], r[2]); add_child(corpo)
		var c := CollisionShape2D.new(); var rr := RectangleShape2D.new(); rr.size = Vector2(r[1] - r[0], 24); c.shape = rr
		c.position = Vector2((r[1] - r[0]) / 2.0, 12); c.one_way_collision = true; c.disabled = true; corpo.add_child(c); _col.append(c)
		_sub.append(0.0)
		_posicionar(i)

## Coloca a arte da ruína i: capitel alinhado à plataforma, cortada na base (água ou chão) conforme emerge.
func _posicionar(i: int) -> void:
	var r: Array = RUINAS[i]; var s: Sprite2D = _spr[i]; var m: Array = ARTE[r[3]]
	var w_tex: float = s.texture.get_width(); var h_tex: float = s.texture.get_height()
	var esc: float = (r[1] - r[0]) / (m[1] - m[0])
	var topo: float = lerpf(r[4] + 4.0, r[2], _sub[i]) - m[2] * esc   # y do topo da textura
	var vis_px: float = clampf((r[4] - topo) / esc, 0.0, h_tex)
	s.scale = Vector2(esc, esc)
	s.region_rect = Rect2(0, 0, w_tex, vis_px)
	var x0: float = (w_tex - m[1]) if r[5] else m[0]
	s.position = Vector2(r[0] - x0 * esc, topo)
	s.visible = vis_px > 1.0

func _physics_process(delta: float) -> void:
	_t += delta; _flash = maxf(_flash - delta, 0.0)
	var j: Node2D = arena.jogador if arena and "jogador" in arena else null
	if j == null: return
	_perto = not aberta and absf(j.global_position.x - ALAVANCA.x) < 70 and absf(j.global_position.y - ALAVANCA.y) < 60
	_reacao = maxf(_reacao - delta * 0.6, 0.0)
	if not reagiu and liberada() and arena.get("almas_visiveis") == true: _reagir()
	if aberta and j.is_on_floor():
		for i in RUINAS.size():
			var r: Array = RUINAS[i]
			if not alcancou[i] and absf(j.global_position.y - r[2]) < 8.0 and j.global_position.x > r[0] - 10.0 and j.global_position.x < r[1] + 10.0: alcancou[i] = true
	if _perto and Input.is_action_just_pressed("interagir"):
		if liberada(): puxar()
		else: Audio.tocar("escudo_bloqueio", -8.0); arena.hud.dica("Travada pelas almas: derrote-as primeiro.", 2.5)
	for i in _spr.size(): _posicionar(i)
	for f in _respingos:
		f[1].y += 700.0 * delta; f[0] += f[1] * delta; f[2] -= delta * 1.4
	_respingos = _respingos.filter(func(f): return f[2] > 0.0)
	if aberta and not _dica_dada and absf(j.global_position.y - RUINAS[0][2]) < 6 and j.global_position.x > RUINAS[0][0]:
		_dica_dada = true; arena.hud.dica("%s · suba de coluna em coluna até a porta do templo" % Controles.tecla("pular"), 3.0, "salto_estige")
	if j.global_position.x > SAIDA_X - 12 and absf(j.global_position.y - RUINAS[3][2]) < 12:
		if arena.resultado == "": EstadoTeste.entrada_pendente = "trono"   # chega ao trono pela porta do templo
		arena.sair_por_rota("rota lateral")
	queue_redraw()

## A alavanca só funciona depois que todas as almas caem.
func liberada() -> bool:
	if arena and arena.has_method("almas_vencidas") and not arena.almas_vencidas(): return false   # antes de surgirem também não
	return get_tree().get_nodes_in_group(&"inimigos").is_empty()

## Índice do próximo ponto de passagem: 0–3 as ruínas, 4 a porta do templo.
func proximo() -> int:
	for i in alcancou.size():
		if not alcancou[i]: return i
	return alcancou.size()

## A última alma caiu: a alavanca responde (feixe, anel, som) e a luz corre pela água até onde as ruínas dormem;
## as pontas delas aparecem acima da água — o jogador vê o que a alavanca vai erguer antes de puxá-la.
func _reagir() -> void:
	reagiu = true; _reacao = 1.0
	Audio.tocar("checkpoint", -6.0); Audio.tocar("aviso_carga", -10.0, 0.0)
	Efeitos.faiscas(ALAVANCA + Vector2(0, -110), Color(0.5, 1, 0.65), 26)
	var tw := create_tween(); tw.tween_interval(0.5)
	tw.tween_callback(func(): _onda = 0.0)
	tw.tween_property(self, "_onda", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): _onda = -1.0)
	for i in RUINAS.size():
		tw.tween_callback(func():
			if aberta: return
			var t2 := create_tween(); t2.tween_method(func(v: float): if not aberta: _sub[i] = v, 0.0, 0.26, 0.4).set_trans(Tween.TRANS_SINE)
			t2.tween_method(func(v: float): if not aberta: _sub[i] = v, 0.26, 0.14, 0.7)
			Audio.tocar("onda_quebrar", -16.0, 0.1))
		tw.tween_interval(0.22)
	arena.hud.mostrar_objetivo("A alavanca acendeu. Puxe-a (%s): as ruínas que espiam da água vão subir até a porta do templo." % Controles.tecla("interagir"), 7.0)

func puxar() -> void:
	if aberta or not liberada(): return
	aberta = true; _flash = 1.0
	create_tween().tween_property(self, "_ang_alavanca", 0.75, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.tocar("checkpoint", 0.0)
	Efeitos.faiscas(ALAVANCA + Vector2(0, -60), Color(0.5, 1, 0.65), 20)
	var tw := create_tween()
	_onda = 0.0
	tw.tween_property(self, "_onda", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): _onda = -1.0)
	for i in RUINAS.size():  # emergem uma a uma, da esquerda para a direita (a ordem da subida)
		tw.tween_callback(_emergir.bind(i))
		tw.tween_interval(0.45)
	tw.tween_callback(func():
		arena.hud.dica("As ruínas emergiram do Estige: suba por elas até a porta do templo.", 3.5)
		arena.hud.mostrar_objetivo("Suba pelas colunas que emergiram até a porta do templo e entre no portal.", 6.0))

func _emergir(i: int) -> void:
	var r: Array = RUINAS[i]
	Audio.tocar("onda_quebrar" if r[4] < 640.0 else "aterrissar", -6.0 if i > 0 else 0.0)
	Efeitos.tremer(4.0 + i, 0.3)
	var tw := create_tween()
	tw.tween_method(func(v: float): _sub[i] = v, _sub[i], 1.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _col[i].disabled = false)
	for k in 26:  # respingos (água) ou lascas de pedra (calçada)
		var x: float = randf_range(r[0] - 10.0, r[1] + 10.0)
		_respingos.append([Vector2(x, r[4] - 2.0), Vector2(randf_range(-90, 90), randf_range(-380, -140)), 1.0, randf_range(2, 4.5), r[4] < 640.0])

func _draw() -> void:
	if _spr.size() < RUINAS.size(): return  # monta no quadro seguinte (call_deferred)
	var verde := Color(0.45, 1, 0.6)
	var pulso: float = 0.5 + 0.5 * sin(_t * 3.0)
	_desenhar_alavanca(verde, pulso)
	var b := ALAVANCA
	for i in RUINAS.size():
		var r: Array = RUINAS[i]; var cx: float = (r[0] + r[1]) / 2.0; var lw: float = (r[1] - r[0])
		if _sub[i] < 0.02 and EstadoTeste.com_dicas():  # antes: brilho fraco onde a ruína dorme (água ou rachadura na calçada)
			var a0: float = (0.18 + 0.1 * pulso) if liberada() else 0.08
			draw_set_transform(Vector2(cx, r[4] - 2.0), 0.0, Vector2(1.0, 0.25))
			draw_arc(Vector2.ZERO, lw * 0.45 + 6.0 * pulso, 0, TAU, 24, Color(verde, a0), 3.0, true)
			draw_set_transform(Vector2.ZERO)
		else:  # depois: a pedra sai da água (reflexo e ondas) ou da calçada (poeira) — lê-se apoiada, não flutuando
			if r[4] < 640.0: _reflexo(i, pulso)
			else:
				draw_set_transform(Vector2(cx, r[4] - 1.0), 0.0, Vector2(1.0, 0.22))
				draw_circle(Vector2.ZERO, lw * 0.55, Color(0.2, 0.22, 0.2, 0.35))
				draw_set_transform(Vector2.ZERO)
			if _sub[i] > 0.98: _borda(r[0], r[1], r[2], pulso)
	if _onda >= 0.0:  # a luz corre pela água, da alavanca até a primeira ruína
		var x: float = lerpf(ALAVANCA.x, RUINAS[0][0], _onda)
		draw_set_transform(Vector2(x, AGUA_Y - 2.0), 0.0, Vector2(1.0, 0.2))
		for k in 3: draw_arc(Vector2.ZERO, 30.0 + k * 16.0, 0, TAU, 24, Color(verde, 0.5 - k * 0.14), 3.0, true)
		draw_set_transform(Vector2.ZERO)
	for f in _respingos:
		var cor: Color = Color(0.55, 0.85, 0.75, f[2]) if f[4] else Color(0.25, 0.27, 0.26, f[2])
		draw_circle(f[0], f[3], cor)
	if _reacao > 0.0:   # a alavanca responde quando a última alma cai: feixe subindo e anel que se abre
		var k: float = _reacao
		for i in 6: draw_rect(Rect2(b.x - 10 + i * 2, b.y - 60 - 260 * (1.0 - k * 0.3), 20 - i * 4, 260 * (1.0 - k * 0.3)), Color(verde, 0.05 * k))
		draw_set_transform(b + Vector2(0, -4), 0.0, Vector2(1.0, 0.28))
		draw_arc(Vector2.ZERO, 40.0 + 140.0 * (1.0 - k), 0, TAU, 32, Color(verde, 0.6 * k), 4.0, true)
		draw_set_transform(Vector2.ZERO)
	if _flash > 0.0: draw_circle(b + Vector2(0, -50), 30.0 + 60.0 * (1.0 - _flash), Color(verde, 0.4 * _flash))
	# luz forte só no próximo ponto de passagem: a alavanca (antes), depois cada degrau, por fim a porta do templo
	if not aberta and reagiu: _luz_forte(ALAVANCA + Vector2(0, -48), 1.0, pulso)
	var prox: int = proximo()
	if aberta and prox < RUINAS.size() and _sub[prox] > 0.98:
		var rp: Array = RUINAS[prox]; _luz_forte(Vector2((rp[0] + rp[1]) / 2.0, rp[2]), 0.8, pulso)
	# saída: a porta do templo acende (a pintura já tem a porta); forte só quando é o próximo passo
	var ax := SAIDA_X; var ay: float = RUINAS[3][2]
	var porta: float = 1.0 if (aberta and prox >= RUINAS.size() - 1) else (0.35 if aberta else 0.0)
	draw_rect(Rect2(ax - 18, ay - 78, 36, 78), Color(verde, 0.08 + (0.14 + 0.14 * pulso) * porta))
	draw_arc(Vector2(ax, ay - 78), 18.0, PI, TAU, 16, Color(verde, 0.12 + (0.23 + 0.2 * pulso) * porta), 3.0, true)
	_texto(Vector2(ax, ay - 96), "SAÍDA", 15, Color(0.8, 1, 0.85, 0.9 if aberta else 0.45))
	if aberta and porta >= 1.0:
		var pc := Vector2(ax, ay - 40)
		for i in 4: draw_arc(pc, 26.0 + i * 7.0 + pulso * 4.0, -PI, PI, 32, Color(verde, 0.5 - i * 0.11), 4.0, true)
	if _perto:
		var txt := "Puxar alavanca" if liberada() else "Derrote as almas"; var w: float = _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var kt := Controles.tecla("interagir"); var kw: float = maxf(30.0, _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 14.0)
		var x0: float = b.x - (kw + 8.0 + w) / 2.0; var y0: float = b.y - 120.0 - 2.0 * pulso
		var tecla := Rect2(x0, y0 - 22, kw, 30)
		draw_rect(tecla.grow(2), Color(0.05, 0.03, 0.02, 0.85)); draw_rect(tecla, Color(1, 0.9, 0.6)); draw_rect(tecla, Color(0.4, 0.25, 0.1), false, 2.0)
		draw_string(_fonte, Vector2(x0 + (kw - _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) / 2.0, y0), kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.2, 0.1, 0.05))
		draw_string_outline(_fonte, Vector2(x0 + kw + 8, y0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.05, 0.03, 0.02))
		draw_string(_fonte, Vector2(x0 + kw + 8, y0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.92, 0.65))

## Alavanca: pedestal de pedra lavrada com runa, braço de bronze com punho e cristal.
func _desenhar_alavanca(verde: Color, pulso: float) -> void:
	var b := ALAVANCA
	var esc := Color(0.04, 0.05, 0.05)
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

## Ruína que sai da água: reflexo escuro e espelhado da base, linha d'água clara rente à pedra e ondas finas em volta.
func _reflexo(i: int, pulso: float) -> void:
	var r: Array = RUINAS[i]; var s: Sprite2D = _spr[i]
	if not s.visible: return
	var reg: Rect2 = s.region_rect; var esc: float = s.scale.x
	var h: float = minf(reg.size.y, 90.0 / esc)
	var src := Rect2(0, reg.size.y - h, reg.size.x, h)
	var w: float = reg.size.x * esc
	var x0: float = s.position.x + (w if r[5] else 0.0)
	draw_set_transform(Vector2(x0, r[4]), 0.0, Vector2(-1.0 if r[5] else 1.0, -0.55))   # espelha abaixo da linha d'água, achatado
	draw_texture_rect_region(s.texture, Rect2(0, -h * esc, w, h * esc), src, Color(0.32, 0.46, 0.42, 0.38))
	draw_set_transform(Vector2.ZERO)
	var cx: float = (r[0] + r[1]) / 2.0; var lw: float = r[1] - r[0]
	draw_set_transform(Vector2(cx, r[4]), 0.0, Vector2(1.0, 0.2))
	draw_arc(Vector2.ZERO, lw * 0.5, 0, TAU, 28, Color(0.8, 0.95, 0.9, 0.35), 2.0, true)   # linha d'água rente à pedra
	for k in 2: draw_arc(Vector2.ZERO, lw * (0.65 + 0.2 * k) + 6.0 * pulso, 0, TAU, 28, Color(0.7, 0.9, 0.85, 0.16 - 0.06 * k), 1.5, true)
	draw_set_transform(Vector2.ZERO)

## Luz do próximo ponto de passagem (todas as dificuldades: é iluminação do cenário, não texto de ajuda).
func _luz_forte(c: Vector2, forca: float, pulso: float) -> void:
	var verde := Color(0.55, 1.0, 0.7)
	for i in 5:   # brilho em camadas, achatado sobre a pedra
		draw_set_transform(c, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 70.0 - i * 12.0 + 5.0 * pulso, Color(verde, (0.05 + 0.025 * i) * forca))
		draw_set_transform(Vector2.ZERO)
	for i in 4: draw_rect(Rect2(c.x - 14 + i * 3, c.y - 150, 28 - i * 6, 150), Color(verde, 0.04 * forca))   # coluna de luz fria
	draw_line(c + Vector2(-34, 0), c + Vector2(34, 0), Color(0.85, 1.0, 0.9, (0.45 + 0.25 * pulso) * forca), 3.0)

func _borda(x0: float, x1: float, y: float, pulso: float) -> void:
	if not EstadoTeste.com_dicas(): return  # destaques de caminho e textos de ajuda: só no Fácil
	# quina caminhável: fio frio e discreto sobre o capitel
	draw_line(Vector2(x0 + 4, y), Vector2(x1 - 4, y), Color(0.72, 0.9, 0.82, 0.28 + 0.08 * pulso), 2.0)

func _texto(pos: Vector2, txt: String, tam: int, c: Color) -> void:
	if not EstadoTeste.com_dicas(): return  # destaques de caminho e textos de ajuda: só no Fácil
	var w: float = _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string_outline(_fonte, pos - Vector2(w / 2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.03, 0.05, 0.04))
	draw_string(_fonte, pos - Vector2(w / 2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)
