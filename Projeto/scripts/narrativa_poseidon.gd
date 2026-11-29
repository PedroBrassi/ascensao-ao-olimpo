extends Node2D
## Desfecho de Poseidon (roteiro aprovado pelo Pedro em 29/11; História Completa, Área 08).
## A · com 1 de vida Poseidon cai de joelhos e exige que o herói deixe a essência num guardião vivo; ao fundo, a
##     concha do elevador sagrado continua fechada.
## B · o golpe final só se arma depois da fala e só com um toque NOVO na tecla de ataque configurada (também quando a
##     fala é pulada com Esc: a tecla presa não conta).
## C · absorção: fios azuis entram pelo peito, a tela treme, marcas azuis se misturam às verdes. Preço: "o próprio
##     fôlego" — o herói passa a respirar curto (folego_curto.gd: só visual, os controles não mudam).
## D · depois do painel a cúpula cede: rachaduras correm, jatos d'água entram pelas fendas, a coluna de luz se parte e a
##     água sobe pelas bordas. A pressão abre a concha atrás do pilar e revela a corrente do elevador; bolhas no piso
##     correm até ela e o objetivo aponta para lá. Entrar na corrente leva às Fundações do Olimpo.
signal fim_preco
const ELEVADOR_X := 820.0     # pé do pilar central do fundo (area08_L1_fundo): a concha fica na base dele
const CONCHA_Y := 472.0
const FUNDACOES := "res://cenas/areas/fundacoes_olimpo.tscn"
const COR := Color(0.3, 0.62, 1.0)
var arena: Node2D
var chefe: Node2D
var jogador: Node2D
var hud: CanvasLayer
var dialogo: CanvasLayer
var estado: String = ""   # luta, rendicao, armado, golpe, preco, cupula, saida, saindo
var golpes_finais: int = 0     # testes
var rendicoes: int = 0         # testes
var toques_ignorados: int = 0  # testes: ataques apertados antes de armar (ou a tecla presa) que não valeram
var _t: float = 0.0
var _armar_em: float = -1.0
var _armado_desde: float = 0.0
var _insistiu: bool = false
var _fendas: float = 0.0      # 0 → 1: rachaduras correndo pela cúpula
var _agua: float = 0.0        # 0 → 1: água subindo pelas bordas
var _concha: float = 0.0      # 0 → 1: a concha atrás do pilar se abre
var _bolhas: Array = []       # [pos, vel, vida]
var _saida_desde: float = 0.0  # a corrente só leva depois de um instante: o olhar acompanha as bolhas primeiro
var _jatos: Array = []        # pontos das fendas de onde a água jorra
var _sobre: Node2D
var _fonte: Font

func iniciar(a: Node2D) -> void:
	arena = a; chefe = a.chefe; jogador = a.jogador; hud = a.hud
	z_index = -1
	_fonte = UiEstilo.fonte_titulo(700)
	dialogo = CanvasLayer.new(); dialogo.set_script(load("res://scripts/dialogo.gd")); dialogo.name = "Dialogo"; add_child(dialogo)
	_sobre = Node2D.new(); _sobre.z_index = 6; _sobre.z_as_relative = false; add_child(_sobre); _sobre.draw.connect(_desenhar_sobre)
	chefe.vida_minima = 1
	chefe.piso_atingido.connect(func(): _rendicao.call_deferred())
	var rng := RandomNumberGenerator.new(); rng.seed = 41
	for i in 7: _jatos.append(Vector2(rng.randf_range(260, 1020), rng.randf_range(70, 230)))
	estado = "luta"

func _controle(ligado: bool) -> void:
	jogador.set_physics_process(ligado)
	if jogador.has_node("Ataque"): jogador.get_node("Ataque").set_physics_process(ligado)
	if not ligado: jogador.velocity = Vector2.ZERO
	hud.bloquear_pausa = not ligado

# ---------- A · de joelhos ----------
func _rendicao() -> void:
	if estado != "luta": return
	estado = "rendicao"; rendicoes += 1
	chefe.contido = true
	_controle(false)
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree(): return
	chefe.set_physics_process(false)   # fica de joelhos: o quadro da queda em que ele apoia o tridente no chão
	chefe.sprite.play("derrota"); chefe.sprite.pause(); chefe.sprite.frame = 12
	# não há quadro de joelho no pacote: o quadro 12 (tridente atravessado, corpo baixo) afunda e inclina um pouco
	var tj := create_tween(); tj.tween_property(chefe.sprite, "position:y", chefe.sprite.position.y + 16.0, 0.35).set_trans(Tween.TRANS_QUAD)
	tj.parallel().tween_property(chefe.sprite, "rotation", -chefe.lado * 0.1, 0.35)
	Audio.tocar("onda_quebrar", -6.0, 0.0)
	Efeitos.tremer(4.0, 0.3)
	dialogo.falar([
		["poseidon", "Basta. Deixe a essência num guardião vivo. Ainda há tempo de recuar."],
		["heroi", "O elevador não se abre para quem recua."]])
	await dialogo.terminou
	if not is_inside_tree(): return
	hud.mostrar_objetivo("Poseidon está de joelhos. Termine o confronto (%s)." % Controles.tecla("atacar"), 9.0)
	estado = "armado"; _armar_em = 0.35
	_controle(true)
	jogador.get_node("Visual").scale.x = signf(chefe.global_position.x - jogador.global_position.x)

# ---------- B · golpe final ----------
func _process(delta: float) -> void:
	_t += delta
	if estado == "armado":
		if _armar_em > 0.0:
			if Input.is_action_pressed("atacar"): _armar_em = 0.35   # tecla presa (ou a que avançou a fala): espera soltar
			else:
				_armar_em -= delta
				if _armar_em <= 0.0:
					hud.dica("%s · golpe final" % Controles.tecla("atacar"), 600.0, "", true)
					_armado_desde = _t
		elif Input.is_action_just_pressed("atacar"):
			_golpe_final()
		elif not _insistiu and _t - _armado_desde > 7.0:
			_insistiu = true; hud.mostrar_objetivo("Poseidon espera o golpe final (%s)." % Controles.tecla("atacar"), 5.0)
	if estado in ["rendicao"] and Input.is_action_just_pressed("atacar"): toques_ignorados += 1
	if estado == "armado" and _armar_em > 0.0 and Input.is_action_just_pressed("atacar"): toques_ignorados += 1
	if estado == "saida" and _t - _saida_desde > 1.2 and is_instance_valid(jogador) and absf(jogador.global_position.x - ELEVADOR_X) < 40.0 and jogador.is_on_floor(): _subir()
	_mover_bolhas(delta)
	queue_redraw(); _sobre.queue_redraw()

func _golpe_final() -> void:
	estado = "golpe"; golpes_finais += 1
	hud.esconder_dica()
	_controle(false)
	var v: Node2D = jogador.get_node("Visual")
	var lado: float = signf(chefe.global_position.x - jogador.global_position.x)
	v.scale.x = lado
	var tw := create_tween()
	tw.tween_property(jogador, "global_position:x", chefe.global_position.x - lado * 90.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	var spr: AnimatedSprite2D = v.get_node_or_null("Sprite")
	if spr: spr.play("atacar"); spr.speed_scale = 1.6
	Audio.tocar("espada_golpe", -1.0, 0.0)
	await get_tree().create_timer(0.16).timeout
	Engine.time_scale = 0.3
	_flash_tela(Color(0.7, 0.85, 1.0), 0.5)
	Audio.tocar("acerto", 0.0, 0.0)
	chefe.desintegracao_adiada = chefe.desintegracao; chefe.desintegracao = ""   # ele se desfaz só depois da absorção
	chefe.contido = false; chefe.vida_minima = 0; chefe._protecao = 0.0
	chefe.receber_dano(chefe.vida)   # morreu → arena._vitoria → preco()
	await get_tree().create_timer(0.45 * 0.3).timeout
	Engine.time_scale = 1.0

func _flash_tela(cor: Color, dur: float) -> void:
	var c := CanvasLayer.new(); c.layer = 28; add_child(c)
	var f := ColorRect.new(); f.color = cor; f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(f)
	var tw := create_tween(); tw.tween_property(f, "color:a", 0.0, dur); tw.tween_callback(c.queue_free)

# ---------- C · absorção e preço ----------
## Chamado pela arena na vitória: a 4ª essência entra com pressão; o herói perde o próprio fôlego.
func preco() -> void:
	estado = "preco"
	EstadoTeste.cena_atual = FUNDACOES   # retomar pelo menu: as Fundações, já com o Salto da Maré
	var v: Node2D = jogador.get_node("Visual")
	v.scale.x = signf(chefe.global_position.x - jogador.global_position.x)
	for i in 9:   # fios d'água saem do deus e entram pelo peito
		var p := Polygon2D.new(); p.polygon = PackedVector2Array([Vector2(-7, 0), Vector2(0, -3), Vector2(7, 0), Vector2(0, 3)])
		p.color = Color(0.45, 0.75, 1.0, 0.95); p.global_position = chefe.global_position + Vector2(randf_range(-30, 30), randf_range(-170, -60)); arena.add_child(p)
		var ini: Vector2 = p.global_position; var fim: Vector2 = jogador.global_position + Vector2(v.scale.x * 6.0, -96.0)
		var meio: Vector2 = (ini + fim) / 2.0 + Vector2(0, -110.0 - 18.0 * i)
		var tw := create_tween(); tw.tween_interval(0.07 * i)
		tw.tween_method(func(k: float): p.global_position = ini.lerp(meio, k).lerp(meio.lerp(fim, k), k), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): Efeitos.faiscas(p.global_position, Color(0.5, 0.8, 1), 6); p.queue_free())
	Audio.tocar("onda_acumular", -4.0, 0.0)
	await get_tree().create_timer(1.2).timeout
	# a pressão quase o parte: a tela treme, o herói se curva e a forma muda
	Efeitos.tremer(9.0, 0.6); Audio.tocar("onda_impacto", -3.0, 0.0)
	_flash_tela(Color(0.3, 0.55, 1.0, 0.7), 0.6)
	var esc0: Vector2 = v.scale
	var tw2 := create_tween(); tw2.tween_property(v, "scale", Vector2(esc0.x * 0.94, esc0.y * 0.9), 0.18); tw2.tween_interval(0.5); tw2.tween_property(v, "scale", esc0, 0.35)
	EstadoTeste.fase_essencia = maxi(EstadoTeste.fase_essencia, 4)
	var spr = v.get_node_or_null("Sprite")
	if spr and spr.has_method("atualizar_forma"): spr.atualizar_forma()
	await get_tree().create_timer(0.9).timeout
	# o preço: o fôlego encurta (respiração rápida e rasa; só visual)
	if not jogador.has_node("Folego"):
		var fo := Node2D.new(); fo.set_script(load("res://scripts/folego_curto.gd")); fo.name = "Folego"; jogador.add_child(fo)
	jogador.get_node("Folego").ofegar(2.2)
	chefe.set_physics_process(true)
	chefe.desintegracao = chefe.desintegracao_adiada; chefe._iniciar_desfazer()
	dialogo.falar([["heroi", "…O ar… não chega até o fundo."]])
	await dialogo.terminou
	if not is_inside_tree(): return
	await get_tree().create_timer(0.4).timeout
	fim_preco.emit()

# ---------- D · a cúpula cede ----------
## Depois do botão do painel (a arena chama salao() — mesmo gancho do desfecho de Hades).
func salao() -> void:
	estado = "cupula"
	hud.bloquear_pausa = true
	Audio.tocar("onda_quebrar", -2.0, 0.0); Efeitos.tremer(6.0, 0.5)
	var tw := create_tween(); tw.tween_property(self, "_fendas", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(self, "_agua", 0.55, 2.4).set_delay(0.6)
	await tw.finished
	Audio.tocar("onda_acumular", -4.0, 0.0)
	var tw2 := create_tween(); tw2.tween_property(self, "_concha", 1.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw2.parallel().tween_property(self, "_agua", 0.8, 1.6)
	await tw2.finished
	if not is_inside_tree(): return
	estado = "saida"; _saida_desde = _t
	_controle(true)
	hud.mostrar_objetivo("A cúpula cede. A concha se abriu atrás do pilar: entre na corrente do elevador.", 9.0)

func _mover_bolhas(delta: float) -> void:
	if estado in ["cupula", "saida", "saindo"] and _concha > 0.2:
		for i in 2:   # bolhas do piso correm até a corrente; na corrente, sobem
			var de_esq: bool = randf() < 0.5
			_bolhas.append([Vector2(randf_range(230, 560) if de_esq else randf_range(720, 1060), arena.y_chao - 3.0), 0.0, 1.0])
	for b in _bolhas:
		var p: Vector2 = b[0]
		if absf(p.x - ELEVADOR_X) > 14.0: p.x = move_toward(p.x, ELEVADOR_X, 170.0 * delta); p.y = arena.y_chao - 3.0 - 2.0 * sin(_t * 9.0 + p.x)
		else: p.y -= 260.0 * delta; p.x = ELEVADOR_X + sin(_t * 6.0 + p.y * 0.05) * 10.0; b[2] -= delta * 0.45
		b[0] = p
	_bolhas = _bolhas.filter(func(b): return b[2] > 0.0 and b[0].y > -20.0)
	if _bolhas.size() > 260: _bolhas = _bolhas.slice(_bolhas.size() - 260)

func _subir() -> void:
	estado = "saindo"
	_controle(false)
	hud.esconder_dica()
	jogador.global_position.x = ELEVADOR_X
	Audio.tocar("portal_abre", -3.0, 0.0)
	var c := CanvasLayer.new(); c.layer = 30; add_child(c)
	var f := ColorRect.new(); f.color = Color(0.75, 0.9, 1.0, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(f)
	var tw := create_tween()
	tw.tween_property(jogador, "global_position:y", jogador.global_position.y - 260.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "_agua", 1.0, 1.3)
	tw.parallel().tween_property(f, "color", Color(0.05, 0.25, 0.4, 0.7), 1.0).set_delay(0.3)
	await tw.finished
	# na subida, a voz (Cronos só se revela no epílogo: aqui ela é só "VOZ")
	if jogador.has_node("Folego"): jogador.get_node("Folego").ofegar(3.0)
	dialogo.falar([["voz_rotulo", "A passagem é nossa."], ["heroi", "Cale-se."]])
	await dialogo.terminou
	if not is_inside_tree(): return
	var tw2 := create_tween(); tw2.tween_property(f, "color", Color(0.75, 0.9, 1.0, 1.0), 0.7)
	await tw2.finished
	EstadoTeste.entrada_pendente = "elevador"
	get_tree().change_scene_to_file(FUNDACOES)

# ---------- desenho ----------
func _draw() -> void:
	if estado != "luta":
		_concha_elevador(Vector2(ELEVADOR_X, CONCHA_Y))

## A concha do elevador sagrado atrás do pilar: duas valvas que se abrem; dentro, a corrente que sobe do piso.
func _concha_elevador(b: Vector2) -> void:
	var a: float = _concha
	var alt: float = 110.0
	var y_chao: float = arena.y_chao
	if a > 0.05:   # a corrente: faixa de luz e água do piso até o alto da cúpula
		for i in 5: draw_rect(Rect2(b.x - 34 + i * 6, -10, 68 - i * 12, y_chao + 10), Color(0.55, 0.85, 1.0, (0.05 + 0.035 * i) * a))
		var pulso: float = 0.5 + 0.5 * sin(_t * 3.0)
		draw_rect(Rect2(b.x - 5, -10, 10, y_chao + 10), Color(0.9, 0.97, 1.0, (0.25 + 0.2 * pulso) * a))
	for s in [-1.0, 1.0]:   # valvas: metade esquerda e direita da concha, girando para fora a partir da base
		var ang: float = s * a * 1.1
		var pts := PackedVector2Array([b])
		for k in 9:
			var t: float = 1.5 * PI + s * (PI * 0.5) * float(k) / 8.0
			var r: float = alt * (0.94 + 0.06 * cos(k * 2.4))
			pts.append(b + Vector2(cos(t) * r * 0.62, sin(t) * r).rotated(ang))
		draw_colored_polygon(pts, Color(0.62, 0.72, 0.74, 0.6 - 0.2 * a))
		draw_polyline(pts, Color(0.92, 0.96, 0.95, 0.5), 2.0, true)
		for k in 4:   # raias
			var t: float = 1.5 * PI + s * (PI * 0.5) * (0.15 + 0.22 * k)
			draw_line(b, b + Vector2(cos(t) * alt * 0.58, sin(t) * alt * 0.95).rotated(ang), Color(0.95, 0.97, 0.95, 0.35), 1.6, true)

func _desenhar_sobre() -> void:
	var y: float = arena.y_chao if arena else 614.0
	if _fendas > 0.0:   # rachaduras correndo pela cúpula (de cima para os lados) e jatos d'água entrando pelas fendas
		var rng := RandomNumberGenerator.new(); rng.seed = 7
		# a coluna de luz do pilar se parte: um corte escuro atravessa o feixe e a parte de cima se apaga
		var kc: float = clampf(_fendas * 1.4 - 0.2, 0.0, 1.0)
		for i in 8:   # acima da fenda o feixe se apaga em degradê (sem caixa escura)
			_sobre.draw_rect(Rect2(ELEVADOR_X - 26, 40 + i * 21, 52, 21), Color(0.03, 0.1, 0.16, 0.05 * kc * (8 - i)))
		var fenda := PackedVector2Array([Vector2(ELEVADOR_X - 30, 206), Vector2(ELEVADOR_X - 8, 218), Vector2(ELEVADOR_X + 6, 202), Vector2(ELEVADOR_X + 30, 214), Vector2(ELEVADOR_X + 30, 226), Vector2(ELEVADOR_X + 6, 214), Vector2(ELEVADOR_X - 8, 230), Vector2(ELEVADOR_X - 30, 218)])
		_sobre.draw_colored_polygon(fenda, Color(0.02, 0.07, 0.12, 0.75 * kc))
		_sobre.draw_polyline(PackedVector2Array([fenda[0], fenda[1], fenda[2], fenda[3]]), Color(0.85, 0.97, 1.0, 0.9 * kc), 1.6, true)
		for i in 4:   # respingos onde o feixe partiu
			var a2: float = fmod(_t * 1.3 + i * 0.25, 1.0)
			_sobre.draw_circle(Vector2(ELEVADOR_X - 24 + i * 16, 222 + a2 * 60.0), 2.2, Color(0.85, 0.95, 1.0, (1.0 - a2) * 0.7 * kc))
		for r in 9:
			var o := Vector2(640.0 + rng.randf_range(-120, 120), 20.0 + rng.randf_range(0, 40))
			var dirv := Vector2(rng.randf_range(-1, 1), rng.randf_range(0.2, 0.7)).normalized()
			var pts := PackedVector2Array([o]); var p := o
			for k in 8:
				if float(k) / 8.0 > _fendas: break
				p += dirv.rotated(rng.randf_range(-0.6, 0.6)) * rng.randf_range(28, 46); pts.append(p)
			if pts.size() > 1:
				_sobre.draw_polyline(pts, Color(0.02, 0.06, 0.1, 0.6), 5.0, true)
				_sobre.draw_polyline(pts, Color(0.8, 0.95, 1.0, 0.85), 1.6, true)
		for j in _jatos:   # jatos: cortinas d'água caindo das fendas até o chão
			var a: float = clampf(_fendas * 1.5 - 0.5, 0.0, 1.0)
			if a <= 0.0: continue
			var x: float = j.x; var y0: float = j.y
			for k in 4: _sobre.draw_line(Vector2(x - 6 + k * 4, y0), Vector2(x - 10 + k * 7 + sin(_t * 5.0 + k) * 4.0, y), Color(0.6, 0.85, 1.0, 0.18 * a), 3.0, true)
			for k in 3:
				var fy: float = fmod(_t * 420.0 + k * 140.0 + x, y - y0) + y0
				_sobre.draw_circle(Vector2(x + sin(fy * 0.05) * 4.0, fy), 3.0, Color(0.9, 0.97, 1.0, 0.6 * a))
	if _agua > 0.0:   # a água sobe pelas bordas e avança para o centro (para longe do elevador nunca)
		var alt: float = 46.0 * _agua
		for s in [-1.0, 1.0]:
			var x0: float = 0.0 if s < 0.0 else 1280.0
			var x1: float = ELEVADOR_X + s * (160.0 + 330.0 * (1.0 - _agua))
			var topo := PackedVector2Array()
			var n := 24
			for k in n + 1:
				var x: float = lerpf(x0, x1, float(k) / n)
				topo.append(Vector2(x, y - alt + 4.0 * sin(_t * 3.0 + x * 0.03)))
			var poli := topo.duplicate(); poli.append(Vector2(x1, 720)); poli.append(Vector2(x0, 720))
			_sobre.draw_colored_polygon(poli, Color(0.08, 0.32, 0.52, 0.55))
			_sobre.draw_polyline(topo, Color(0.85, 0.96, 1.0, 0.8), 2.5, true)
	for b in _bolhas:   # bolhas: correm pelo piso até a corrente e sobem por ela
		var p: Vector2 = b[0]; var al: float = clampf(b[2], 0.0, 1.0)
		_sobre.draw_circle(p, 3.2, Color(0.55, 0.85, 1.0, 0.45 * al))
		_sobre.draw_arc(p, 3.2, 0, TAU, 10, Color(0.95, 1.0, 1.0, 0.8 * al), 1.2, true)
	if estado == "saida":   # marca da entrada da corrente: seta e anel no piso
		var pulso: float = 0.5 + 0.5 * sin(_t * 4.0)
		_sobre.draw_arc(Vector2(ELEVADOR_X, y - 2.0), 34.0 + 6.0 * pulso, PI, TAU, 18, Color(0.9, 0.97, 1.0, 0.7), 3.0, true)
		_sobre.draw_colored_polygon(PackedVector2Array([Vector2(ELEVADOR_X - 12, y - 190 - 8 * pulso), Vector2(ELEVADOR_X + 12, y - 190 - 8 * pulso), Vector2(ELEVADOR_X, y - 172 - 8 * pulso)]), Color(1, 1, 1, 0.85))
