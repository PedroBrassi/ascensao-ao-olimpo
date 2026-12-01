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
## Alavanca v14 (ComfyUI v14b_alavanca_base_verde + v14_alavanca_haste_verde → estige_v14_camadas.py): pedestal de pedra
## com bochechas e cubo de bronze; a haste gira no olho do pé, encaixada no cubo. Medidas na textura.
const BASE_TEX := "res://assets/cenario/hades/estige_alavanca_base_v14.png"
const HASTE_TEX := "res://assets/cenario/hades/estige_alavanca_haste_v14.png"
const BASE_EIXO := Vector2(400.0, 112.0)   # centro do encaixe no cubo
const BASE_CANTO := 923.0                  # canto da frente da sapata (encosta no cais)
const BASE_RUNA := Vector2(505.0, 523.0)   # glifo no painel da frente
const BASE_ALT := 74.0                     # px na tela, do cais ao topo do cubo (o herói tem ~150)
## Assentamento (rodada 2): centro do losango de apoio da base no chão (entre os cantos laterais) e meia-largura/altura.
const BASE_APOIO := Vector2(373.0, 669.0)
const BASE_MEIA := Vector2(373.0, 255.0)
const PROF := 4.0                          # o centro do apoio fica 4 px à frente da linha dos pés do herói
const HASTE_PE := Vector2(78.0, 930.0)     # olho do pé (pivô)
const HASTE_COMP := 70.0                   # px na tela, do pivô ao cristal
var _tex_base: Texture2D
var _tex_haste: Texture2D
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
var _onda := -1.0           # luz correndo pela água (0 → 1), da alavanca até a ruína _onda_alvo
var _onda_alvo := 0
var catraca: Array = []     # v14: ângulo da alavanca no instante em que cada ruína começa a subir (testes/sincronia)
var _respingos: Array = []  # [pos, vel, vida, tam]
var _dica_dada := false
var reagiu := false          # as almas caíram: a alavanca acende e as ruínas espiam da água (mostra o que ela libera)
var _reacao := 0.0           # 1 → 0: feixe e anel na alavanca
var alcancou: Array = [false, false, false, false]   # degraus em que o herói já pisou (a luz forte vai para o próximo)

func _ready() -> void:
	arena = get_parent()
	z_index = 1
	_fonte = UiEstilo.fonte_titulo(700)
	_tex_base = load(BASE_TEX); _tex_haste = load(HASTE_TEX)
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

## v14: a alavanca desce em quatro dentes de catraca, um por ruína. Cada dente: estalo, a luz corre da base até a
## ruína e ela começa a subir no mesmo instante — o braço só chega ao fim quando a última ruína emerge.
func puxar() -> void:
	if aberta or not liberada(): return
	aberta = true; _flash = 1.0; catraca.clear()
	Audio.tocar("checkpoint", 0.0)
	Efeitos.faiscas(ALAVANCA + Vector2(0, -60), Color(0.5, 1, 0.65), 20)
	var tw := create_tween()
	tw.tween_property(self, "_ang_alavanca", -0.2, 0.14).set_trans(Tween.TRANS_SINE)   # a trava cede
	for i in RUINAS.size():   # emergem uma a uma, da esquerda para a direita (a ordem da subida)
		var alvo: float = lerpf(-0.2, 0.75, float(i + 1) / RUINAS.size())
		tw.tween_callback(func(): _onda_alvo = i; _onda = 0.0; Audio.tocar("escudo_bloqueio", -12.0, 0.08); Efeitos.tremer(2.0, 0.08))
		tw.tween_property(self, "_ang_alavanca", alvo, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(self, "_onda", 1.0, 0.32).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): _onda = -1.0; catraca.append(_ang_alavanca); _emergir(i))
		tw.tween_interval(0.26)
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
	if _onda >= 0.0:  # a luz corre da base da alavanca até a ruína que vai subir
		var ra: Array = RUINAS[_onda_alvo]
		var x: float = lerpf(ALAVANCA.x, (ra[0] + ra[1]) / 2.0, _onda)
		var y: float = lerpf(ALAVANCA.y - 2.0, ra[4] - 2.0, _onda)
		draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.2))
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

## Estado da alavanca: "bloqueada" (almas de pé: barra de ferro no cubo, glifo vermelho, cristal apagado),
## "disponivel" (glifo e cristal verdes, pulsando) ou "acionada" (puxada: glifo frio e a luz escorrendo pelas rachaduras).
func estado_alavanca() -> String:
	if aberta: return "acionada"
	return "disponivel" if liberada() else "bloqueada"

## Alavanca v14: sprites de pedestal e haste, com os três estados desenhados por cima.
func _desenhar_alavanca(verde: Color, pulso: float) -> void:
	var b := ALAVANCA
	if _tex_base == null: return
	var est: String = estado_alavanca()
	var kb: float = BASE_ALT / (BASE_CANTO - BASE_EIXO.y + 14.0)
	var c_apoio := Vector2(b.x, b.y + PROF)
	var pos: Vector2 = c_apoio - BASE_APOIO * kb   # o centro do apoio na profundidade do herói
	var eixo: Vector2 = pos + BASE_EIXO * kb
	load("res://scripts/corrente_estige.gd").sombra_apoio(self, c_apoio, BASE_MEIA.x * kb, BASE_MEIA.y * kb)
	if est == "acionada":   # a luz desce do pedestal pelas rachaduras do cais, em direção às ruínas
		var a: float = 0.35 + 0.25 * pulso
		for c in [[Vector2(-10, 2), Vector2(-46, 8), Vector2(-80, 4)], [Vector2(-4, 4), Vector2(-28, 14), Vector2(-60, 18)], [Vector2(8, 3), Vector2(30, 10)]]:
			var pts := PackedVector2Array(); for v in c: pts.append(b + v)
			draw_polyline(pts, Color(verde, a * 0.5), 5.0, true); draw_polyline(pts, Color(0.8, 1.0, 0.85, a), 1.5, true)
	# haste atrás do cubo: gira no olho do pé, encaixada no encaixe
	var kh: float = HASTE_COMP / (HASTE_PE.y - 20.0)
	draw_set_transform(eixo, _ang_alavanca, Vector2(kh, kh))
	draw_texture(_tex_haste, -HASTE_PE, Color(0.92, 0.95, 0.94))
	draw_set_transform(Vector2.ZERO)
	var dir := Vector2(sin(_ang_alavanca), -cos(_ang_alavanca))
	var cristal: Vector2 = eixo + dir * (HASTE_COMP - 2.0)
	draw_texture_rect(_tex_base, Rect2(pos, _tex_base.get_size() * kb), false, Color(0.9, 0.94, 0.93))
	# glifo do painel da frente
	var runa: Vector2 = pos + BASE_RUNA * kb
	var cr: Color = {"bloqueada": Color(0.95, 0.3, 0.22, 0.55 + 0.2 * pulso), "disponivel": Color(verde, 0.6 + 0.35 * pulso), "acionada": Color(0.45, 0.7, 0.6, 0.45)}[est]
	for i in 3: draw_circle(runa, 9.0 - i * 2.5, Color(cr, cr.a * (0.18 + 0.12 * i)))
	draw_line(runa + Vector2(0, -7), runa + Vector2(0, 7), cr, 1.6); draw_line(runa + Vector2(-5, -4), runa + Vector2(0, 1), cr, 1.4); draw_line(runa + Vector2(5, -4), runa + Vector2(0, 1), cr, 1.4)
	if est == "bloqueada":   # barra de ferro presa atravessada no cubo, com dois rebites
		draw_set_transform(eixo + Vector2(0, 1), -0.08, Vector2.ONE)
		draw_rect(Rect2(-27, -6, 54, 12), Color(0.04, 0.04, 0.05)); draw_rect(Rect2(-25, -4, 50, 8), Color(0.36, 0.34, 0.33))
		draw_rect(Rect2(-25, -4, 50, 2.5), Color(0.62, 0.6, 0.56)); draw_rect(Rect2(-25, 2, 50, 2), Color(0.45, 0.22, 0.12, 0.8))   # luz e ferrugem
		for xx in [-19.0, 19.0]: draw_circle(Vector2(xx, 0), 3.0, Color(0.05, 0.05, 0.05)); draw_circle(Vector2(xx, -0.6), 2.0, Color(0.7, 0.66, 0.6))
		draw_set_transform(Vector2.ZERO)
	# cristal do punho
	var cc: Color = {"bloqueada": Color(0.25, 0.3, 0.32, 0.0), "disponivel": Color(verde, 0.5), "acionada": Color(0.4, 0.7, 0.55, 0.18)}[est]
	if cc.a > 0.0:
		for i in 3: draw_circle(cristal, 13.0 - i * 4.0 + (3.0 * pulso if est == "disponivel" else 0.0), Color(cc, cc.a * (0.25 + 0.2 * i)))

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
