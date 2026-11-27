extends Node2D
## Vitória de Ares (Historia_Completa.pdf, Área 03; roteiro aprovado em 27/11), montada pela arena_chefe na arena de Ares.
##  A · rendição: com 1 de vida (nenhum golpe passa disso — golpe forte e acertos simultâneos param em 1) Ares para de
##      lutar, fica de joelho e diz "Vá. Não vou te seguir."; os soldados do fundo param. O golpe final só sai com um
##      NOVO toque da tecla de ataque configurada, depois de soltá-la (vale também depois de avançar ou pular a fala).
##      Se o jogador esperar, a voz: "— Ele vai se levantar."
##  B · absorção (preco): fragmentos do escudo voam e se fundem ao braço do herói, fissuras vermelhas sobem pela pele,
##      duas batidas secas (o gesto da mãe na bancada) — ele não espera; Ares se desfaz em brasas. A arena então dá a
##      essência UMA vez (fase_essencia = 2 → Escudo de Ares) e o painel diz "Perdeu: o medo que o fazia recuar".
##  C · fortaleza (ao Continuar): um bloco da estátua cai a um passo dele e ele não recua — "Antes eu recuava." /
##      "— Antes você tinha medo."; a fortaleza cede (a pintura passa para a arena em ruínas: portão soterrado, estrada
##      caída, brecha à direita); dois soldados viram cinza, um baixa a lança; a brecha leva aos Arquivos.
signal fim_preco
const SALA_ARQUIVOS := "res://cenas/areas/sala_arquivos.tscn"
const RUINAS := "res://assets/cenario/ares/arena_ruinas.png"
const BLOCO := "res://assets/cenario/ares/bloco_estatua.png"
const SAIDA_X := 1010.0                         # brecha na muralha da direita (arena_ruinas s19, centro ~1050)
const SOLDADOS := [Vector2(520, 560), Vector2(650, 556), Vector2(880, 562)]
var arena: Node2D
var chefe: Node2D
var jogador: Node2D
var hud: CanvasLayer
var dialogo: CanvasLayer
var estado: String = ""        # "luta", "rendicao", "armado", "golpe", "preco", "fortaleza", "saida", "saindo"
var golpes_finais: int = 0     # testes: o golpe final acontece uma vez
var rendicoes: int = 0         # testes: a rendição começa uma vez
var nao_recuou: bool = false   # testes: o herói não se moveu quando o bloco caiu
var _t: float = 0.0
var _armar_em: float = -1.0
var _armado_desde: float = 0.0
var _insistiu: bool = false
var _voz_solta: Label
var _fissuras: float = 0.0     # 0 → 1: as fissuras sobem pela pele
var _fragmentos: Array = []
var _soldados: Array = []      # AnimatedSprite2D

func iniciar(a: Node2D) -> void:
	arena = a; chefe = a.chefe; jogador = a.jogador; hud = a.hud
	z_index = 3
	dialogo = CanvasLayer.new(); dialogo.set_script(load("res://scripts/dialogo.gd")); dialogo.name = "Dialogo"; add_child(dialogo)
	chefe.vida_minima = 1
	chefe.piso_atingido.connect(func(): _rendicao.call_deferred())
	_montar_soldados()
	estado = "luta"

## Soldados de brasas ao fundo, presos ao comando de Ares: repetem o golpe de uma batalha antiga.
func _montar_soldados() -> void:
	var sf: SpriteFrames = load("res://assets/characters/inimigo_ares/personagem.tres")
	for i in SOLDADOS.size():
		var s := AnimatedSprite2D.new(); s.sprite_frames = sf; s.position = SOLDADOS[i]; s.scale = Vector2.ONE * 0.42
		s.flip_h = i == 2; s.modulate = Color(0.55, 0.42, 0.38); s.z_index = -8
		s.play("atacar"); s.speed_scale = 0.55 + 0.1 * i; s.frame = i * 2
		arena.add_child(s); _soldados.append(s)

func _controle(ligado: bool) -> void:
	jogador.set_physics_process(ligado)
	if jogador.has_node("Ataque"): jogador.get_node("Ataque").set_physics_process(ligado)
	if not ligado: jogador.velocity = Vector2.ZERO
	hud.bloquear_pausa = not ligado

func _virar_para(no: Node2D, alvo_x: float) -> void:
	if no == jogador: jogador.get_node("Visual").scale.x = signf(alvo_x - jogador.global_position.x)
	else: no.lado = signf(alvo_x - no.global_position.x); no.sprite.flip_h = no.lado < 0

# ---------- A · rendição ----------
func _rendicao() -> void:
	if estado != "luta": return
	estado = "rendicao"; rendicoes += 1
	chefe.contido = true; _controle(false); hud.esconder_dica()
	Audio.musica("", 2.0)
	await get_tree().process_frame
	# de joelho: o deus para de lutar (física desligada para a pose ficar)
	chefe.set_physics_process(false); chefe.velocity = Vector2.ZERO
	_virar_para(chefe, jogador.global_position.x)
	chefe.sprite.play("dano"); chefe.sprite.speed_scale = 0.6
	await chefe.sprite.animation_finished
	chefe.sprite.pause(); chefe.sprite.rotation = -chefe.lado * 0.12
	var tw := create_tween(); tw.tween_property(chefe.sprite, "position:y", chefe.sprite.position.y + 14.0, 0.4)
	Audio.tocar("escudo_bloqueio", -6.0, 0.0); Efeitos.faiscas(chefe.global_position + Vector2(chefe.lado * 40, -60), Color(1, 0.7, 0.35), 10)
	for s in _soldados: s.pause()   # os soldados param no meio do golpe
	_virar_para(jogador, chefe.global_position.x)
	await get_tree().create_timer(0.6).timeout
	dialogo.falar([["ares", "Vá. Não vou te seguir."]])
	await dialogo.terminou
	_armar_em = 0.35   # arma só depois de soltar a tecla de ataque e passar este tempo
	estado = "armado"; _armado_desde = _t

func _process(delta: float) -> void:
	_t += delta
	if estado == "armado":
		if _armar_em > 0.0:
			if Input.is_action_pressed("atacar"): _armar_em = 0.35  # tecla presa (ou a que avançou a fala): espera soltar
			else:
				_armar_em -= delta
				if _armar_em <= 0.0:
					hud.dica("%s · golpe final" % Controles.tecla("atacar"), 600.0, "", true)
					_armado_desde = _t
		elif Input.is_action_just_pressed("atacar"):
			_golpe_final()
		elif not _insistiu and _t - _armado_desde > 6.0:
			_insistiu = true; _voz("— Ele vai se levantar.")
	if estado == "saida" and is_instance_valid(jogador) and jogador.global_position.x > SAIDA_X: _sair()
	for f in _fragmentos:
		if is_instance_valid(f): f.rotation += delta * 9.0
	queue_redraw()

func _draw() -> void:
	if _fissuras > 0.0 and is_instance_valid(jogador):
		# fissuras vermelhas: do antebraço ao pescoço, como metal em brasa trincando
		var b: Vector2 = jogador.global_position; var l: float = signf(jogador.get_node("Visual").scale.x)
		var a: float = clampf(_fissuras, 0.0, 1.0)
		var tracos := [[Vector2(-10, -62), Vector2(-14, -74), Vector2(-9, -84), Vector2(-13, -95)], [Vector2(-9, -84), Vector2(-3, -92)],
			[Vector2(-4, -98), Vector2(0, -108), Vector2(-3, -116)], [Vector2(6, -70), Vector2(10, -80), Vector2(7, -88)]]
		for tr in tracos:
			var pts := PackedVector2Array()
			for k in tr.size():
				if float(k) / tr.size() > a: break
				pts.append(b + Vector2(tr[k].x * l, tr[k].y))
			if pts.size() >= 2:
				draw_polyline(pts, Color(1.0, 0.35, 0.15, 0.35 * minf(_fissuras, 1.0)), 6.0, true)
				draw_polyline(pts, Color(1.0, 0.7, 0.4, 0.9 * minf(_fissuras, 1.0)), 2.0, true)
	if estado == "saida":   # a brecha da direita chama: brilho pulsando e seta
		var p := 0.5 + 0.5 * sin(_t * 3.0)
		var c := Vector2(1050, 500)
		draw_circle(c, 60.0 + 8.0 * p, Color(1.0, 0.6, 0.3, 0.12 + 0.08 * p))
		var x: float = 1110.0 + 10.0 * p
		draw_colored_polygon(PackedVector2Array([Vector2(x, 470), Vector2(x + 26, 488), Vector2(x, 506)]), Color(1.0, 0.85, 0.6, 0.8))

func _voz(texto: String) -> void:  # fala solta da voz (não bloqueia): violeta, no alto, com o sussurro
	if is_instance_valid(_voz_solta): _voz_solta.queue_free()
	var c := CanvasLayer.new(); c.layer = 24; add_child(c)
	_voz_solta = Label.new(); _voz_solta.text = texto; _voz_solta.position = Vector2(0, 150); _voz_solta.size = Vector2(1280, 40)
	_voz_solta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _voz_solta.add_theme_font_size_override("font_size", 24)
	_voz_solta.add_theme_color_override("font_color", Color(0.82, 0.7, 1.0)); _voz_solta.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_voz_solta.add_theme_constant_override("outline_size", 6); c.add_child(_voz_solta)
	Audio.tocar("correntes_afundar", -16.0, 0.0); Audio.tocar("raio_dissipar", -20.0, 0.0)
	var tw := create_tween(); tw.tween_property(_voz_solta, "modulate:a", 1.0, 0.3).from(0.0); tw.tween_interval(3.2); tw.tween_property(_voz_solta, "modulate:a", 0.0, 0.6)

func _golpe_final() -> void:
	estado = "golpe"; golpes_finais += 1
	hud.esconder_dica()
	if is_instance_valid(_voz_solta): _voz_solta.get_parent().queue_free()
	var v: Node2D = jogador.get_node("Visual")
	var lado: float = signf(chefe.global_position.x - jogador.global_position.x)
	v.scale.x = lado
	var alvo: float = chefe.global_position.x - lado * 80.0
	var spr: AnimatedSprite2D = v.get_node_or_null("Sprite")
	var tw := create_tween()
	tw.tween_property(jogador, "global_position:x", alvo, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if spr: spr.play("atacar"); spr.speed_scale = 1.6
	Audio.tocar("espada_golpe", -1.0, 0.0)
	await get_tree().create_timer(0.16).timeout
	Engine.time_scale = 0.3
	_flash_tela(Color(1, 0.9, 0.8), 0.5)
	Audio.tocar("acerto", 0.0, 0.0)
	chefe.desintegracao_adiada = chefe.desintegracao; chefe.desintegracao = ""   # ele cai só depois da absorção
	chefe.contido = false; chefe.vida_minima = 0; chefe._protecao = 0.0; chefe.escudo_frontal = false   # o escudo já caiu
	chefe.receber_dano(chefe.vida)   # morreu → arena._vitoria → preco()
	await get_tree().create_timer(0.45 * 0.3).timeout
	Engine.time_scale = 1.0

func _flash_tela(cor: Color, dur: float) -> void:
	var c := CanvasLayer.new(); c.layer = 28; add_child(c)
	var f := ColorRect.new(); f.color = cor; f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(f)
	var tw := create_tween(); tw.tween_property(f, "color:a", 0.0, dur); tw.tween_callback(c.queue_free)

# ---------- B · absorção ----------
## Chamado pela arena na vitória: o escudo dele vira placas que se fundem ao braço do herói; fissuras; ele se desfaz.
func preco() -> void:
	estado = "preco"
	_controle(false)
	EstadoTeste.cena_atual = SALA_ARQUIVOS   # retomar pelo menu depois da vitória: a fortaleza já caiu
	await get_tree().create_timer(0.4).timeout
	var lado_h: float = signf(jogador.get_node("Visual").scale.x)
	var braco: Vector2 = jogador.global_position + Vector2(-lado_h * 6.0, -78.0)
	var escudo: Vector2 = chefe.global_position + Vector2(chefe.lado * 50.0, -86.0)
	Audio.tocar("vidro_partir", -8.0, 0.0); Efeitos.tremer(6.0, 0.3)
	Efeitos.faiscas(escudo, Color(1, 0.7, 0.3), 24)
	var n := 8
	for i in n:
		var f := Polygon2D.new()
		var r: float = randf_range(9.0, 15.0)
		var pts := PackedVector2Array()
		for k in 5: pts.append(Vector2.RIGHT.rotated(TAU * k / 5.0 + randf_range(-0.4, 0.4)) * r * randf_range(0.6, 1.0))
		f.polygon = pts; f.color = Color(0.78, 0.52, 0.22).lerp(Color(1.0, 0.75, 0.4), randf()); f.position = escudo + Vector2(randf_range(-20, 20), randf_range(-24, 24))
		add_child(f); _fragmentos.append(f)
		var meio: Vector2 = (f.position + braco) * 0.5 + Vector2(0, -120.0 - 40.0 * randf())
		var tw := create_tween()
		tw.tween_interval(0.08 * i)
		var ini: Vector2 = f.position
		tw.tween_method(func(k: float): f.position = _bezier(ini, meio, braco, k), 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(f, "scale", Vector2.ONE * 0.35, 0.75)
		tw.tween_callback(func(): Efeitos.faiscas(braco, Color(1, 0.65, 0.3), 5); Audio.tocar("escudo_bloqueio", -16.0, 0.08); f.queue_free())
	await get_tree().create_timer(0.08 * n + 0.8).timeout
	_flash_tela(Color(1.0, 0.45, 0.2, 0.6), 0.6)
	create_tween().tween_property(self, "_fissuras", 1.0, 1.2)
	# duas batidas secas: o ritmo da mãe na bancada; ele não espera para respirar
	Audio.tocar("acerto", -10.0, 0.0)
	await get_tree().create_timer(0.34).timeout
	Audio.tocar("acerto", -10.0, 0.0)
	await get_tree().create_timer(0.9).timeout
	# Ares se desfaz em brasas e cinza
	chefe.set_physics_process(true)
	chefe.desintegracao = chefe.desintegracao_adiada; chefe._iniciar_desfazer()
	await get_tree().create_timer(2.2).timeout
	create_tween().tween_property(self, "_fissuras", 0.0, 2.5)
	estado = "fim_preco"
	fim_preco.emit()

func _bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)

# ---------- C · a fortaleza cede ----------
## Chamado pela arena no "Continuar" do painel de vitória.
func fortaleza() -> void:
	estado = "fortaleza"
	_controle(false)
	var v: Node2D = jogador.get_node("Visual")
	var lado: float = signf(v.scale.x) if v.scale.x != 0 else 1.0
	Audio.tocar("correntes_irromper", -4.0, 0.0); Efeitos.tremer(5.0, 1.2)
	await get_tree().create_timer(0.9).timeout
	# um bloco da estátua racha e cai a um passo dele
	var x_antes: float = jogador.global_position.x
	var bloco := Sprite2D.new()
	if ResourceLoader.exists(BLOCO): bloco.texture = load(BLOCO); bloco.scale = Vector2.ONE * (120.0 / bloco.texture.get_height())
	else: bloco.texture = _bloco_provisorio()
	var alvo := Vector2(clampf(jogador.global_position.x + lado * 92.0, 230.0, 1080.0), arena.y_chao - 52.0)
	bloco.position = Vector2(alvo.x + lado * 30.0, -90.0); bloco.rotation = 0.5; bloco.z_index = 2; arena.add_child(bloco)
	Audio.tocar("raio_queda", -8.0, 0.0)
	var tw := create_tween()
	tw.tween_property(bloco, "position", alvo, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(bloco, "rotation", 0.08, 0.55)
	await tw.finished
	Efeitos.tremer(16.0, 0.45); Audio.tocar("acerto", -2.0, 0.0)
	Efeitos.faiscas(alvo + Vector2(0, 40), Color(0.7, 0.62, 0.55), 30)
	_poeira(alvo + Vector2(0, 46), 46)
	# ele não recua nem se encolhe: o corpo não reage (antes, a pose de susto)
	await get_tree().create_timer(0.8).timeout
	nao_recuou = absf(jogador.global_position.x - x_antes) < 0.5
	dialogo.falar([["heroi", "Antes eu recuava."], ["voz", "— Antes você tinha medo."]])
	await dialogo.terminou
	# a fortaleza cede: poeira, a estrada desaba, a pintura passa para as ruínas; soldados livres
	Audio.tocar("correntes_irromper", -2.0, 0.0); Efeitos.tremer(10.0, 2.2)
	var c := CanvasLayer.new(); c.layer = 19; add_child(c)
	var po := ColorRect.new(); po.color = Color(0.45, 0.38, 0.32, 0.0); po.set_anchors_preset(Control.PRESET_FULL_RECT); po.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(po)
	var tw2 := create_tween(); tw2.tween_property(po, "color:a", 0.75, 0.9)
	_escombros()
	for i in _soldados.size():
		var s: AnimatedSprite2D = _soldados[i]
		if i < 2:   # cinza
			var t3 := create_tween(); t3.tween_property(s, "modulate", Color(0.35, 0.32, 0.3, 0.0), 1.6)
			_poeira(s.position + Vector2(0, -30), 18)
		else: s.play("parado")   # este baixa a lança: livre da repetição
	await tw2.finished
	if ResourceLoader.exists(RUINAS):
		# dentro dos fundos da arena, logo acima da pintura e ABAIXO da máscara `atenuar` da estátua: a mesma luz antes e depois
		var r := Sprite2D.new(); r.texture = load(RUINAS); r.centered = false; r.scale = Vector2(1280.0, 720.0) / r.texture.get_size(); r.name = "Ruinas"
		var cen: Node2D = arena.get("_cen")
		if cen:
			var antes: int = cen.get_child_count()
			for k in cen.get_child_count():
				var no := cen.get_child(k)
				if no is ColorRect and no.material is ShaderMaterial and str(no.material.shader.resource_path).ends_with("atenuar.gdshader"): antes = k; break
			cen.add_child(r); cen.move_child(r, antes)
		else: r.z_index = -9; arena.add_child(r)
	bloco.modulate = Color(0.85, 0.82, 0.8)
	await get_tree().create_timer(0.6).timeout
	var tw4 := create_tween(); tw4.tween_property(po, "color:a", 0.0, 1.4)
	await tw4.finished
	c.queue_free()
	estado = "saida"
	_controle(true)
	hud.mostrar_objetivo("A fortaleza caiu e a estrada para o Olimpo com ela. Desça pela brecha na muralha, à direita.", 8.0)

func _bloco_provisorio() -> Texture2D:
	var img := Image.create(110, 104, false, Image.FORMAT_RGBA8); img.fill(Color(0, 0, 0, 0))
	for y in 104:
		for x in 110:
			if absf(x - 55) + absf(y - 52) * 0.6 < 64: img.set_pixel(x, y, Color(0.32, 0.3, 0.3).lerp(Color(0.48, 0.44, 0.4), randf() * 0.5))
	return ImageTexture.create_from_image(img)

func _poeira(pos: Vector2, qtd: int) -> void:
	var p := CPUParticles2D.new(); p.position = pos; p.one_shot = true; p.explosiveness = 0.9; p.amount = qtd; p.lifetime = 1.6
	p.direction = Vector2(0, -1); p.spread = 80; p.initial_velocity_min = 30; p.initial_velocity_max = 140; p.gravity = Vector2(0, 60)
	p.scale_amount_min = 3; p.scale_amount_max = 7; p.color = Color(0.62, 0.56, 0.5, 0.6); p.z_index = 3; arena.add_child(p); p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)

func _escombros() -> void:
	var p := CPUParticles2D.new(); p.position = Vector2(640, -20); p.amount = 60; p.lifetime = 2.0; p.one_shot = true; p.explosiveness = 0.2
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; p.emission_rect_extents = Vector2(640, 10)
	p.direction = Vector2(0, 1); p.spread = 10; p.gravity = Vector2(0, 600); p.initial_velocity_min = 50; p.initial_velocity_max = 160
	p.scale_amount_min = 2; p.scale_amount_max = 6; p.color = Color(0.4, 0.36, 0.33); p.z_index = 4; arena.add_child(p); p.emitting = true
	get_tree().create_timer(2.6).timeout.connect(p.queue_free)

func _sair() -> void:
	estado = "saindo"; _controle(false)
	var c := CanvasLayer.new(); c.layer = 30; add_child(c)
	var f := ColorRect.new(); f.color = Color(0.06, 0.04, 0.03, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(f)
	var tw := create_tween(); tw.tween_property(jogador, "global_position:x", SAIDA_X + 70.0, 0.6)
	tw.parallel().tween_property(f, "color:a", 1.0, 0.6)
	tw.tween_callback(func(): EstadoTeste.entrada_pendente = "hades"; get_tree().change_scene_to_file(SALA_ARQUIVOS))
