extends Node2D
## Desfecho de Hades (roteiro aprovado pelo Pedro em 28/11; História Completa, Áreas 05–07).
## A · com 1 de vida Hades para, abre caminho e diz "Os registros são autênticos. Leia o que veio buscar."
## B · o jogador caminha até o atril e examina (tecla de interagir configurada): três quadros em close —
##     a folha de bronze, o registro da mãe (o nome em tinta desgastada — ela segue sem nome —, chegada, "travessia concluída"), os cinco selos com Poseidon e a
##     rota até as Ruínas Alagadas em destaque. Os três quadros sempre passam (um toque cada; `Esc` também só passa
##     um e pula as falas seguintes); o objetivo das Ruínas aparece do mesmo jeito.
## C · só depois do exame o golpe final se arma, e só com um toque NOVO na tecla de ataque (como Ares).
## D · preço: "o calor das próprias mãos" — marcas frias sobem pelos braços e o herói aperta o pingente por um instante.
## E · depois do painel: os braseiros apagam em sequência e as almas seguem pela passagem atrás do trono; segui-las é a saída.
signal fim_preco
const ATRIL_X := 1040.0
const PASSAGEM := Vector2(640.0, 0.0)     # x da passagem atrás do trono (y = chão)
const AREA07 := "res://cenas/areas/area07_poseidon.tscn"
const CLOSE_FOLHA := "res://assets/cenario/hades/atril_close_folha.jpg"
## Atril v13 (ComfyUI v13b_atril_verde → ferramentas/cenarios/atril_v13_camadas.py): base de basalto no piso, ferragens
## de bronze, tampo inclinado com o registro aberto e a folha de bronze sobre o papel. Altura na tela ATRIL_ALT (o herói
## tem ~150 px). A folha fica em FOLHA_PX na textura (600×847).
const ATRIL_TEX := "res://assets/cenario/hades/atril_v13.png"
const ATRIL_ALT := 118.0
const FOLHA_PX := Vector2(418, 130)
var _atril_spr: Sprite2D
var _destaque: float = 0.0     # 0 discreto (luta: não disputa com os avisos) → 1 em destaque (depois da rendição)
var _tex_close: Texture2D
const HADES_X := 770.0                      # Hades recua para perto do trono e deixa o atril livre
var arena: Node2D
var chefe: Node2D
var jogador: Node2D
var hud: CanvasLayer
var dialogo: CanvasLayer
var estado: String = ""   # luta, rendicao, ler, exame, palavras, armado, golpe, preco, salao, saida, saindo
var examinou: bool = false
var quadro: int = -1
var golpes_finais: int = 0    # testes
var rendicoes: int = 0        # testes
var exames: int = 0           # testes
var quadros_vistos: Array = []
var brilho_folha: float = 0.0  # a folha do atril acende (chegada e exame)
var _t: float = 0.0
var _armar_em: float = -1.0
var _pulou_falas: bool = false   # Esc no exame: as falas depois dele também são puladas
var _armado_desde: float = 0.0
var _insistiu: bool = false
var _marcas: float = 0.0       # 0 → 1: marcas frias sobem pelos braços
var _aperto: float = 0.0       # > 0: o herói aperta o pingente
var _almas: Array = []         # [pos, alvo_x, fase, vida]
var _gerar_almas: float = -1.0
var _painel: CanvasLayer
var _quadro_no: Node2D
var _sobre: Node2D
var _fonte: Font
var _corpo: Font

func iniciar(a: Node2D) -> void:
	arena = a; chefe = a.chefe; jogador = a.jogador; hud = a.hud
	z_index = -1
	_fonte = UiEstilo.fonte_titulo(700); _corpo = ThemeDB.fallback_font
	dialogo = CanvasLayer.new(); dialogo.set_script(load("res://scripts/dialogo.gd")); dialogo.name = "Dialogo"; add_child(dialogo)
	_atril_spr = Sprite2D.new(); _atril_spr.texture = load(ATRIL_TEX); _atril_spr.centered = false
	var k: float = ATRIL_ALT / _atril_spr.texture.get_height(); _atril_spr.scale = Vector2.ONE * k
	var y0: float = arena.y_chao if arena else 574.0
	_atril_spr.position = Vector2(ATRIL_X - _atril_spr.texture.get_width() * k / 2.0, y0 + 2.0 - ATRIL_ALT); add_child(_atril_spr)
	_aplicar_destaque()
	_sobre = Node2D.new(); _sobre.z_index = 8; _sobre.z_as_relative = false; add_child(_sobre); _sobre.draw.connect(_desenhar_sobre)
	chefe.vida_minima = 1
	chefe.piso_atingido.connect(func(): _rendicao.call_deferred())
	estado = "luta"

func _controle(ligado: bool) -> void:
	jogador.set_physics_process(ligado)
	if jogador.has_node("Ataque"): jogador.get_node("Ataque").set_physics_process(ligado)
	if not ligado: jogador.velocity = Vector2.ZERO
	hud.bloquear_pausa = not ligado

# ---------- A · rendição ----------
func _rendicao() -> void:
	if estado != "luta": return
	estado = "rendicao"; rendicoes += 1
	chefe.contido = true; chefe.collision_layer = 0   # o herói passa por ele até o atril
	_controle(false)
	Audio.tocar("correntes_baixar", -4.0, 0.0)
	var tw := create_tween(); tw.tween_property(chefe, "global_position:x", HADES_X, 0.9).set_trans(Tween.TRANS_SINE)
	chefe.lado = 1.0
	await tw.finished
	if not is_inside_tree(): return
	dialogo.falar([["hades", "Os registros são autênticos. Leia o que veio buscar."]])
	await dialogo.terminou
	if not is_inside_tree(): return
	estado = "ler"
	_controle(true)
	hud.mostrar_objetivo("Hades parou. Examine os registros no atril, à direita (%s)." % Controles.tecla("interagir"), 9.0)
	create_tween().tween_property(self, "brilho_folha", 1.0, 0.6)
	create_tween().tween_property(self, "_destaque", 1.0, 0.8)   # o atril sai da penumbra

# ---------- B · exame no atril ----------
func perto_do_atril() -> bool:
	return is_instance_valid(jogador) and absf(jogador.global_position.x - ATRIL_X) < 75.0

func _exame() -> void:
	estado = "exame"; exames += 1
	_controle(false)
	jogador.get_node("Visual").scale.x = 1.0
	Audio.tocar("ui_navegar", -6.0, 0.0)
	_painel = CanvasLayer.new(); _painel.layer = 22; _painel.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_painel)
	var fundo := ColorRect.new(); fundo.color = Color(0, 0, 0, 0.0); fundo.set_anchors_preset(Control.PRESET_FULL_RECT); fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE; _painel.add_child(fundo)
	create_tween().tween_property(fundo, "color:a", 0.72, 0.4)
	_quadro_no = Node2D.new(); _painel.add_child(_quadro_no); _quadro_no.draw.connect(_desenhar_quadro)
	quadro = 0; quadros_vistos.append(0)

func _avancar_quadro(pular: bool) -> void:
	if pular or quadro >= 2:
		_fim_exame(pular or _pulou_falas); return
	quadro += 1; quadros_vistos.append(quadro)
	Audio.tocar("ui_navegar", -8.0, 0.0)

func _fim_exame(pulou: bool) -> void:
	quadro = -1; examinou = true
	if is_instance_valid(_painel): _painel.queue_free()
	estado = "palavras"
	# o próximo objetivo vem já, mesmo que as falas sejam puladas
	hud.mostrar_objetivo("Os selos mostram o caminho: sob o trono, a rota desce até as Ruínas Alagadas, onde Poseidon guarda a última passagem ao Olimpo. Termine com Hades.", 10.0)
	if not pulou:
		dialogo.falar([
			["heroi", "É o registro dela. A folha de bronze…"],
			["heroi", "Chegada… travessia concluída. Nem as últimas palavras."],
			["voz", "— Quem decidiu a morte dela ainda está no Olimpo."],
			["hades", "Matar os guardiões não a devolve. Abre as portas para quem não tem destino."],
			["heroi", "Não devolve. Mas cobra."]])
		await dialogo.terminou
		if not is_inside_tree(): return
	estado = "armado"; _armar_em = 0.35
	jogador.get_node("Visual").scale.x = signf(chefe.global_position.x - jogador.global_position.x)

func _input(ev: InputEvent) -> void:
	if estado == "exame" and quadro >= 0 and ev.is_pressed() and not ev.is_echo():
		if ev.is_action("pausa"): _avancar_quadro(false); _pulou_falas = true; get_viewport().set_input_as_handled()   # os quadros ficam; Esc só passa
		elif ev.is_action("interagir") or ev.is_action("ui_accept") or ev.is_action("atacar") or ev.is_action("pular"):
			_avancar_quadro(false); get_viewport().set_input_as_handled()

# ---------- C · golpe final ----------
func _process(delta: float) -> void:
	_t += delta
	if estado == "ler" and perto_do_atril() and Input.is_action_just_pressed("interagir"): _exame()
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
			_insistiu = true; hud.mostrar_objetivo("Hades espera o golpe final (%s)." % Controles.tecla("atacar"), 5.0)
	if estado == "saida" and is_instance_valid(jogador) and absf(jogador.global_position.x - PASSAGEM.x) < 36.0 and jogador.is_on_floor(): _sair()
	_mover_almas(delta)
	queue_redraw(); _sobre.queue_redraw()
	if is_instance_valid(_quadro_no): _quadro_no.queue_redraw()

func _golpe_final() -> void:
	estado = "golpe"; golpes_finais += 1
	hud.esconder_dica()
	var v: Node2D = jogador.get_node("Visual")
	var lado: float = signf(chefe.global_position.x - jogador.global_position.x)
	v.scale.x = lado
	var tw := create_tween()
	tw.tween_property(jogador, "global_position:x", chefe.global_position.x - lado * 80.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	var spr: AnimatedSprite2D = v.get_node_or_null("Sprite")
	if spr: spr.play("atacar"); spr.speed_scale = 1.6
	Audio.tocar("espada_golpe", -1.0, 0.0)
	await get_tree().create_timer(0.16).timeout
	Engine.time_scale = 0.3
	_flash_tela(Color(0.75, 0.95, 0.9), 0.5)
	Audio.tocar("acerto", 0.0, 0.0)
	chefe.desintegracao_adiada = chefe.desintegracao; chefe.desintegracao = ""   # ele cai só depois da absorção
	chefe.contido = false; chefe.vida_minima = 0; chefe._protecao = 0.0
	chefe.receber_dano(chefe.vida)   # morreu → arena._vitoria → preco()
	await get_tree().create_timer(0.45 * 0.3).timeout
	Engine.time_scale = 1.0

func _flash_tela(cor: Color, dur: float) -> void:
	var c := CanvasLayer.new(); c.layer = 28; add_child(c)
	var f := ColorRect.new(); f.color = cor; f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(f)
	var tw := create_tween(); tw.tween_property(f, "color:a", 0.0, dur); tw.tween_callback(c.queue_free)

# ---------- D · absorção e preço ----------
## Chamado pela arena na vitória. Marcas frias sobem pelos braços; o herói aperta o pingente; Hades se desfaz.
func preco() -> void:
	estado = "preco"
	EstadoTeste.cena_atual = AREA07   # retomar pelo menu: a costa, com o Passo das Sombras
	jogador.get_node("Visual").scale.x = signf(chefe.global_position.x - jogador.global_position.x)
	for i in 7:   # fios frios saem do deus e entram pelas mãos
		var p := Polygon2D.new(); p.polygon = PackedVector2Array([Vector2(-6, 0), Vector2(0, -3), Vector2(6, 0), Vector2(0, 3)])
		p.color = Color(0.55, 1.0, 0.8, 0.9); p.global_position = chefe.global_position + Vector2(randf_range(-30, 30), randf_range(-150, -60)); arena.add_child(p)
		var ini: Vector2 = p.global_position; var fim: Vector2 = jogador.global_position + Vector2(jogador.get_node("Visual").scale.x * 18.0, -62.0)
		var meio: Vector2 = (ini + fim) / 2.0 + Vector2(0, -120.0 - 20.0 * i)
		var tw := create_tween(); tw.tween_interval(0.08 * i)
		tw.tween_method(func(k: float): p.global_position = ini.lerp(meio, k).lerp(meio.lerp(fim, k), k), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): Efeitos.faiscas(p.global_position, Color(0.55, 1, 0.8), 6); p.queue_free())
	Audio.tocar("aviso_carga", -6.0, 0.0)
	await get_tree().create_timer(1.25).timeout
	var tw2 := create_tween(); tw2.tween_property(self, "_marcas", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	Audio.tocar("correntes_afundar", -8.0, 0.0)
	await get_tree().create_timer(0.9).timeout
	_aperto = 1.0   # aperta o pingente por um instante
	var v: Node2D = jogador.get_node("Visual"); var esc0: Vector2 = v.scale
	var tw3 := create_tween(); tw3.tween_property(v, "scale", Vector2(esc0.x * 0.96, esc0.y * 0.98), 0.15); tw3.tween_interval(1.0); tw3.tween_property(v, "scale", esc0, 0.25)
	tw3.parallel().tween_property(self, "_aperto", 0.0, 0.4).set_delay(1.15)
	Audio.tocar("ui_navegar", -10.0, 0.0)
	chefe.set_physics_process(true)
	chefe.desintegracao = chefe.desintegracao_adiada; chefe._iniciar_desfazer()
	await get_tree().create_timer(1.6).timeout
	fim_preco.emit()

# ---------- E · o salão ----------
## Depois do botão do painel: os braseiros apagam da borda para o trono e as almas seguem pela passagem atrás dele.
func salao() -> void:
	estado = "salao"
	var amb: Node = arena.get_node_or_null("AmbienteTrono")
	for i in [0, 3, 1, 2]:
		if amb and amb.has_method("apagar"): amb.apagar(i)
		Audio.tocar("correntes_afundar", -14.0, 0.05)
		await get_tree().create_timer(0.55).timeout
	_gerar_almas = 0.0
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree(): return
	estado = "saida"
	_controle(true)
	hud.mostrar_objetivo("Os braseiros se apagaram e as almas seguem pela passagem atrás do trono. Siga-as: o caminho desce até as Ruínas Alagadas.", 9.0)

func _mover_almas(delta: float) -> void:
	if _gerar_almas >= 0.0 and estado in ["salao", "saida", "saindo"]:
		_gerar_almas -= delta
		if _gerar_almas <= 0.0:
			_gerar_almas = 0.55
			var de_esq: bool = randf() < 0.5
			_almas.append([Vector2(230.0 if de_esq else 1080.0, arena.y_chao - 4.0), PASSAGEM.x, randf() * TAU, 1.0])
	for a in _almas:
		var p: Vector2 = a[0]
		if absf(p.x - a[1]) > 8.0: p.x = move_toward(p.x, a[1], 95.0 * delta)   # pelo chão até o pé do trono
		else: p.y -= 60.0 * delta; a[3] -= delta * 0.55                          # sobe os degraus e some atrás do trono
		a[0] = p; a[2] += delta * 3.0
	_almas = _almas.filter(func(a): return a[3] > 0.0)

func _sair() -> void:
	estado = "saindo"
	_controle(false)
	EstadoTeste.entrada_pendente = "subterraneo"
	var c := CanvasLayer.new(); c.layer = 30; add_child(c)
	var f := ColorRect.new(); f.color = Color(0.02, 0.05, 0.05, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(f)
	var tw := create_tween(); tw.tween_property(f, "color:a", 1.0, 0.9)
	await tw.finished
	get_tree().change_scene_to_file(AREA07)

# ---------- desenho ----------
func _draw() -> void:
	var y: float = arena.y_chao if arena else 574.0
	var pulso: float = 0.5 + 0.5 * sin(_t * 2.6)
	_atril(Vector2(ATRIL_X, y), pulso)
	_aplicar_destaque()
	if estado == "ler": _luz_forte(Vector2(ATRIL_X, y - 70.0), pulso)
	if estado in ["salao", "saida", "saindo"]:   # a passagem atrás do trono: fresta fria que se abre
		var c := Vector2(PASSAGEM.x, y - 150.0)
		for i in 4: draw_rect(Rect2(c.x - 26 + i * 4, c.y - 60, 52 - i * 8, 150), Color(0.45, 0.9, 0.75, 0.05 + 0.03 * i))
		if estado == "saida": _luz_forte(Vector2(PASSAGEM.x, y - 4.0), pulso)
	for a in _almas:   # almas: chama pálida com rastro, seguindo para a passagem
		var p: Vector2 = a[0]; var al: float = clampf(a[3], 0.0, 1.0)
		for k in 4: draw_circle(p + Vector2(0, -40 - k * 9) + Vector2(sin(a[2] + k) * 3.0, 0), 10.0 - k * 2.0, Color(0.6, 1.0, 0.85, (0.16 - k * 0.03) * al))
		draw_circle(p + Vector2(0, -46), 5.0, Color(0.85, 1.0, 0.95, 0.5 * al))
	if estado == "ler" and perto_do_atril(): _tecla_prompt(Vector2(ATRIL_X, y - ATRIL_ALT - 40.0), Controles.tecla("interagir"), "Examinar os registros")

## Atril: sombra de contato no piso (o sprite fica por cima) e o brilho da folha sobre o registro.
func _atril(b: Vector2, pulso: float) -> void:
	draw_set_transform(b + Vector2(2, 1), 0.0, Vector2(1.0, 0.2))
	for i in 3: draw_circle(Vector2.ZERO, 52.0 - i * 13.0, Color(0, 0, 0, 0.16 + 0.1 * i))
	draw_set_transform(Vector2.ZERO)

func _ponto_folha() -> Vector2:
	return _atril_spr.position + FOLHA_PX * _atril_spr.scale.x

func _aplicar_destaque() -> void:
	if _atril_spr == null: return
	# na luta, frio e apagado como o resto do fundo; depois da rendição, a luz volta ao normal
	_atril_spr.modulate = Color(0.55, 0.6, 0.68).lerp(Color(1.0, 1.0, 1.0), _destaque)

func _folha(c: Vector2, r: float, ang: float, cor: Color, no: CanvasItem) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a: float = PI * i / 16.0
		pts.append(c + (Vector2(cos(a) * r, 0) + Vector2(0, -sin(a) * r * 0.5 * (1.0 - 0.25 * cos(a)))).rotated(ang))
	for i in range(16, -1, -1):
		var a2: float = PI * i / 16.0
		pts.append(c + (Vector2(cos(a2) * r, 0) + Vector2(0, sin(a2) * r * 0.5 * (1.0 - 0.25 * cos(a2)))).rotated(ang))
	no.draw_colored_polygon(pts, cor)
	no.draw_polyline(pts, cor.darkened(0.45), maxf(1.0, r * 0.04), true)
	no.draw_line(c + Vector2(-r, 0).rotated(ang), c + Vector2(r * 1.15, 0).rotated(ang), cor.darkened(0.5), maxf(1.0, r * 0.05), true)   # nervura
	if r > 40.0:
		for k in 5:   # nervuras secundárias
			var f: float = -0.7 + k * 0.35
			var base: Vector2 = c + Vector2(f * r, 0).rotated(ang)
			for s in [-1.0, 1.0]: no.draw_line(base, base + Vector2(r * 0.28, s * r * 0.3).rotated(ang), cor.darkened(0.4), r * 0.02, true)

## Campo do nome com a tinta desgastada: manchas desbotadas e traços partidos, sem letra legível.
func _tinta_gasta(n: Node2D, o: Vector2, tam: Vector2) -> void:
	var tinta := Color(0.24, 0.15, 0.09)
	for i in 7:   # manchas onde a tinta se espalhou e desbotou
		var c: Vector2 = o + Vector2(tam.x * (0.08 + 0.13 * i), tam.y * (0.5 + 0.18 * sin(i * 2.7)))
		n.draw_set_transform(c, 0.15 * sin(i * 1.3), Vector2(1.0, 0.45))
		n.draw_circle(Vector2.ZERO, 11.0 + 5.0 * absf(sin(i * 1.9)), Color(tinta, 0.1 + 0.05 * (i % 3)))
		n.draw_set_transform(Vector2.ZERO)
	for i in 14:   # restos de traços: começam e param, a pena perdida pela água
		if i % 4 == 3: continue
		var x0: float = o.x + 10.0 + i * 20.0
		var pts := PackedVector2Array()
		for k in 6: pts.append(Vector2(x0 + k * 2.6, o.y + tam.y * 0.55 + sin(i * 1.7 + k * 1.1) * 6.0 - k * 0.8))
		n.draw_polyline(pts, Color(tinta, 0.3 + 0.25 * absf(sin(i * 2.3))), 1.8, true)
	n.draw_line(o + Vector2(0, tam.y * 0.95), o + Vector2(tam.x, tam.y * 0.95), Color(0.45, 0.35, 0.22, 0.4), 1.0)   # a linha do formulário continua inteira

func _luz_forte(c: Vector2, pulso: float) -> void:
	var cor := Color(0.65, 0.9, 1.0)
	for i in 5:
		draw_set_transform(c, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, 80.0 - i * 13.0 + 5.0 * pulso, Color(cor, 0.035 + 0.02 * i))
		draw_set_transform(Vector2.ZERO)

func _tecla_prompt(pos: Vector2, kt: String, txt: String) -> void:
	var w: float = _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var kw: float = maxf(30.0, _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 14.0)
	var x0: float = pos.x - (kw + 8.0 + w) / 2.0
	var tecla := Rect2(x0, pos.y - 22, kw, 30)
	draw_rect(tecla.grow(2), Color(0.05, 0.03, 0.02, 0.85)); draw_rect(tecla, Color(1, 0.9, 0.6))
	draw_string(_fonte, Vector2(x0 + (kw - _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) / 2.0, pos.y), kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.2, 0.1, 0.05))
	draw_string_outline(_fonte, Vector2(x0 + kw + 8, pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.05, 0.03, 0.02))
	draw_string(_fonte, Vector2(x0 + kw + 8, pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.92, 0.65))

## Sobre o herói: marcas frias subindo pelos braços (ficam depois, mais fracas) e a mão fechada no pingente.
func _desenhar_sobre() -> void:
	if brilho_folha > 0.0 and _atril_spr and estado in ["ler", "exame", "palavras"]:   # a folha sobre o registro acende
		var pf := _ponto_folha(); var pulso: float = 0.5 + 0.5 * sin(_t * 2.6)
		for i in 4: _sobre.draw_circle(pf, 22.0 - i * 5.0 + 3.0 * pulso, Color(1.0, 0.72, 0.38, (0.05 + 0.05 * i) * brilho_folha))
		_sobre.draw_circle(pf, 2.5, Color(1.0, 0.92, 0.7, 0.8 * brilho_folha * (0.6 + 0.4 * pulso)))
	if not is_instance_valid(jogador) or _marcas <= 0.0: return
	var o: Vector2 = jogador.global_position; var lado: float = signf(jogador.get_node("Visual").scale.x)
	var a: float = 0.85 if estado in ["preco"] else 0.45
	for s in [-1.0, 1.0]:   # dois braços: das mãos (cintura) até os ombros
		var mao := o + Vector2(s * 20.0 * lado, -58.0); var ombro := o + Vector2(s * 12.0 * lado, -112.0)
		var pts := PackedVector2Array()
		for i in 9:
			var k: float = float(i) / 8.0
			if k > _marcas: break
			pts.append(mao.lerp(ombro, k) + Vector2(sin(k * 14.0 + s) * 3.0, 0))
		if pts.size() > 1:
			_sobre.draw_polyline(pts, Color(0.55, 1.0, 0.9, 0.18 * a), 12.0, true)   # brilho frio em volta
			_sobre.draw_polyline(pts, Color(0.1, 0.25, 0.3, 0.7 * a), 5.0, true)
			_sobre.draw_polyline(pts, Color(0.75, 1.0, 0.95, a), 2.4, true)
			for k in range(1, pts.size(), 2): _sobre.draw_line(pts[k], pts[k] + Vector2(s * lado * 6.0, -4.0), Color(0.75, 1.0, 0.95, 0.7 * a), 1.5, true)   # ramos da marca
	if _aperto > 0.0:   # a mão fecha no pingente: punho sobre o peito e o brilho do bronze entre os dedos
		var peito := o + Vector2(lado * 4.0, -98.0)
		for k in 3: _sobre.draw_circle(peito, 26.0 - k * 7.0, Color(1.0, 0.72, 0.4, (0.1 + 0.08 * k) * _aperto))   # o bronze aquece entre os dedos
		_sobre.draw_line(o + Vector2(lado * 18.0, -60.0), peito + Vector2(lado * 6.0, 4.0), Color(0.86, 0.66, 0.52, _aperto), 6.0, true)   # o braço sobe até o peito
		_sobre.draw_circle(peito, 9.0, Color(0.86, 0.66, 0.52, _aperto))   # punho fechado
		_sobre.draw_arc(peito, 9.0, 0, TAU, 14, Color(0.3, 0.2, 0.15, _aperto), 2.0, true)
		for k in 3: _sobre.draw_line(peito + Vector2(-5 + k * 4, -6), peito + Vector2(-5 + k * 4, 2), Color(0.3, 0.2, 0.15, 0.7 * _aperto), 1.2)   # dedos
		_folha(peito + Vector2(lado * 8.0, -8.0), 6.0, -0.4, Color(1.0, 0.8, 0.5, _aperto), _sobre)

## Os três quadros do atril (tela cheia, por cima de tudo).
func _desenhar_quadro() -> void:
	if quadro < 0: return
	var n := _quadro_no; var r := Rect2(240, 70, 800, 520)
	n.draw_rect(r.grow(4), Color(0.82, 0.62, 0.32)); n.draw_rect(r, Color(0.06, 0.05, 0.05))
	var cap := ""; var pulso: float = 0.5 + 0.5 * sin(_t * 3.0)
	match quadro:
		0:   # close do atril (ComfyUI v13_close_folha_s43): o registro aberto e a folha de bronze sobre o papel
			var img := Rect2(r.position + Vector2(16, 16), Vector2(r.size.x - 32, r.size.y - 92))
			if _tex_close == null: _tex_close = load(CLOSE_FOLHA)
			var ts: Vector2 = _tex_close.get_size(); var k: float = maxf(img.size.x / ts.x, img.size.y / ts.y)   # cobre o quadro, recortando o excesso no centro
			var src := Rect2((ts - img.size / k) / 2.0, img.size / k)
			n.draw_texture_rect_region(_tex_close, img, src, Color(1, 1, 1).lerp(Color(1.08, 1.02, 0.95), 0.3 * pulso))
			n.draw_rect(img, Color(0.82, 0.62, 0.32, 0.6), false, 1.5)
			cap = "A folha de bronze sobre o registro. O mesmo desenho do pingente — e do estandarte dos Arquivos."
		1:
			var pg := Rect2(r.position + Vector2(90, 28), Vector2(620, 400))
			n.draw_rect(pg, Color(0.8, 0.72, 0.56)); n.draw_rect(pg, Color(0.45, 0.35, 0.22), false, 3.0)
			for i in 9: n.draw_line(pg.position + Vector2(30, 120 + i * 30), pg.position + Vector2(pg.size.x - 30, 120 + i * 30), Color(0.55, 0.45, 0.3, 0.25), 1.0)
			var tx := pg.position + Vector2(40, 0); var esc := Color(0.2, 0.13, 0.08)
			n.draw_string(_fonte, tx + Vector2(0, 52), "CIDADE DOS CONDENADOS — REGISTRO DE CHEGADA", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, esc)
			n.draw_string(_corpo, tx + Vector2(0, 112), "Nome:", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, esc)
			_tinta_gasta(n, tx + Vector2(88, 84), Vector2(300, 32))   # o nome existe, mas a tinta se desfez (a mãe segue sem nome)
			n.draw_string(_corpo, tx + Vector2(0, 172), "Linhagem: da folha de bronze", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, esc)
			_folha(tx + Vector2(330, 165), 14.0, -0.4, Color(0.7, 0.46, 0.2), n)
			n.draw_string(_corpo, tx + Vector2(0, 232), "Chegada: antes da interrupção do rio", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, esc)
			n.draw_string(_corpo, tx + Vector2(0, 292), "Destino:", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, esc)
			n.draw_string(_fonte, tx + Vector2(110, 294), "TRAVESSIA CONCLUÍDA", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.45, 0.08, 0.06))
			n.draw_rect(Rect2(tx + Vector2(104, 262), Vector2(330, 44)), Color(0.45, 0.08, 0.06, 0.6), false, 2.5)
			# pista da herança (v14): a nota de um escrivão, em tinta mais clara; o nome de Cronos fica para o epílogo
			n.draw_string(_corpo, tx + Vector2(0, 356), "À margem: \"herança antiga — um fragmento que não é deles.\"", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.35, 0.24, 0.14, 0.85))
			cap = "O registro dela: nome, chegada, \"travessia concluída\". E uma nota à margem sobre a linhagem."
		2:
			var c := r.get_center() + Vector2(0, -78)
			n.draw_circle(c, 70.0, Color(0.1, 0.1, 0.12)); n.draw_arc(c, 70.0, 0, TAU, 40, Color(0.5, 0.45, 0.4), 3.0, true)
			n.draw_string(_corpo, c + Vector2(-38, 6), "prisão", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.7, 0.65, 0.6))
			var selos := [["Afrodite", Color(1, 0.6, 0.8), 0], ["Ares", Color(1, 0.5, 0.3), 0], ["Hades", Color(0.45, 1, 0.65), 1], ["Poseidon", Color(0.35, 0.75, 1), 2], ["Zeus", Color(1, 0.9, 0.5), 3]]
			var pos_poseidon := Vector2.ZERO; var pos_hades := Vector2.ZERO
			for i in 5:
				var ang: float = -PI / 2.0 + TAU * i / 5.0
				var p: Vector2 = c + Vector2(cos(ang), sin(ang)) * 150.0
				var cor: Color = selos[i][1]; var est: int = selos[i][2]
				if est == 0: cor = cor.darkened(0.6)
				if est == 1: cor = Color(cor, 0.4 + 0.5 * pulso)
				if est == 2: n.draw_circle(p, 44.0 + 6.0 * pulso, Color(cor, 0.25)); n.draw_arc(p, 40.0 + 6.0 * pulso, 0, TAU, 32, Color(1, 1, 1, 0.8), 3.0, true)
				n.draw_line(c + (p - c).normalized() * 72.0, p - (p - c).normalized() * 30.0, Color(0.4, 0.38, 0.35, 0.6), 2.0)
				n.draw_circle(p, 28.0, cor); n.draw_arc(p, 28.0, 0, TAU, 24, Color(0, 0, 0, 0.6), 2.0, true)
				if est == 0: n.draw_line(p + Vector2(-14, -14), p + Vector2(14, 14), Color(0.1, 0.1, 0.1), 3.0); n.draw_line(p + Vector2(14, -14), p + Vector2(-14, 14), Color(0.1, 0.1, 0.1), 3.0)
				var lw: float = _fonte.get_string_size(selos[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
				var ly: float = 52.0 if i in [0, 1, 4] else -38.0   # os de baixo têm o nome em cima (embaixo passa a rota)
				n.draw_string(_fonte, p + Vector2(-lw / 2.0, ly), selos[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.9, 0.8) if est >= 1 else Color(0.5, 0.48, 0.45))
				if i == 3: pos_poseidon = p
				if i == 2: pos_hades = p
			var rota := PackedVector2Array()   # a rota: do trono de Hades, por baixo, até as Ruínas Alagadas e o selo de Poseidon
			var ini: Vector2 = pos_hades + Vector2(0, 32); var fim: Vector2 = pos_poseidon + Vector2(0, 32); var meio: Vector2 = (ini + fim) / 2.0 + Vector2(0, 110)
			for i in 25:
				var k: float = i / 24.0
				rota.append(ini.lerp(meio, k).lerp(meio.lerp(fim, k), k))
			n.draw_polyline(rota, Color(0, 0, 0, 0.6), 8.0, true)
			var corte: int = int(fmod(_t * 12.0, 6.0))
			for i in range(corte, rota.size() - 1, 3): n.draw_line(rota[i], rota[mini(i + 1, rota.size() - 1)], Color(0.5, 0.85, 1.0, 0.95), 4.0, true)
			var rw: float = _fonte.get_string_size("Ruínas Alagadas", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			var rp: Vector2 = rota[16]   # perto de Poseidon, na curva de baixo
			n.draw_circle(rp, 7.0, Color(0.6, 0.9, 1.0)); n.draw_arc(rp, 12.0, 0, TAU, 20, Color(0.6, 0.9, 1.0, 0.5 + 0.4 * pulso), 2.0, true)
			n.draw_string(_fonte, rp + Vector2(-rw / 2.0, 34), "Ruínas Alagadas", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.6, 0.9, 1.0))
			n.draw_string(_corpo, ini + Vector2(14, 22), "trono", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.6, 0.9, 0.75, 0.8))
			cap = "Cinco selos. O de Poseidon guarda a última rota antiga até o Olimpo — e o caminho sob o trono desce até as Ruínas Alagadas."
	n.draw_multiline_string(_corpo, Vector2(r.position.x + 30, r.end.y - 52), cap, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60, 19, 2, Color(0.95, 0.88, 0.7))
	var dica := "%s · próximo (%d/3)" % [Controles.tecla("interagir"), quadro + 1]
	n.draw_string(_corpo, Vector2(r.end.x - 330, r.end.y + 26), dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.6))
