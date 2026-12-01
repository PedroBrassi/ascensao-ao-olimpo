extends Node2D
## Desfecho de Zeus no Trono dos Céus (roteiro aprovado por Pedro em 29/11; História Completa, Área 10).
## A · com 1 de vida Zeus cai de joelhos FORA do círculo de contenção: o círculo apaga. O herói põe a folha de bronze
##     amassada no degrau do trono. Zeus admite a pressa e revela o que as cinco essências fazem (sem dizer o nome de
##     quem está embaixo); a VOZ pede "um último golpe".
## B · golpe final só com um toque NOVO na tecla de ataque configurada (também depois de pular a fala). O herói
##     recolhe a folha antes de golpear.
## C · absorção: a quinta marca acende no peito e as outras quatro respondem girando em volta (nenhuma volta aos
##     guardiões). Preço: "o próprio silêncio" — dali até a escolha a VOZ interrompe com frases curtas num canto
##     (voz_interrompe.gd), sem cobrir avisos nem painéis. A quinta essência é salva UMA vez (cena_atual = este
##     salão; jornada só termina na escolha).
## D · depois do painel: o círculo racha em raios, os pilares de luz apagam um a um, o piso cede no meio do círculo e
##     abre um poço (correntes e um brilho vermelho lá embaixo, dois olhos; nenhum nome). O herói entra na fenda e cai
##     direto na prisão (epílogo).
## Retomada: com a 5ª essência e sem escolha registrada, o salão abre JÁ QUEBRADO (sem Zeus, sem nova concessão) e o
## herói desce pela fenda.
signal fim_preco
const CENTRO := Vector2(640, 515)        # círculo de contenção pintado (area10_L2_meio)
const RX := 297.0; const RY := 52.0
const DEGRAU := Vector2(640, 449)        # degrau mais baixo do trono (onde fica a folha)
const PILARES := [Rect2(282, 0, 116, 410), Rect2(884, 0, 116, 410), Rect2(512, 0, 52, 400), Rect2(716, 0, 58, 400)]   # luz dos pilares e feixes
const EPILOGO := "res://cenas/historia/epilogo.tscn"
const COR_MARCAS := [Color(1.0, 0.55, 0.75), Color(1.0, 0.5, 0.25), Color(0.4, 1.0, 0.6), Color(0.35, 0.7, 1.0), Color(1.0, 0.88, 0.4)]
var arena: Node2D
var chefe: Node2D
var jogador: Node2D
var hud: CanvasLayer
var dialogo: CanvasLayer
var voz: CanvasLayer
var estado: String = ""   # luta, rendicao, armado, golpe, preco, quebrando, fenda, caindo, quebrado
var golpes_finais: int = 0   # testes
var rendicoes: int = 0       # testes
var concessoes: int = 0      # testes: quantas vezes a 5ª essência foi concedida nesta cena
var quedas: int = 0          # testes
var _t: float = 0.0
var _armar_em: float = -1.0
var _armado_desde: float = 0.0
var _insistiu: bool = false
var _folha: float = 0.0       # 0 sem folha no degrau, 1 folha no degrau
var _circulo_apagado: float = 0.0
var _rachas: float = 0.0       # 0 → 1 rachaduras correndo pelo círculo
var _pilares_apagados: Array = [0.0, 0.0, 0.0, 0.0]
var _poco: float = 0.0         # 0 → 1 o piso cede no meio do círculo
var _marcas: float = 0.0       # brilho das cinco marcas em volta do herói
var _detritos: Array = []
var _sobre: Node2D
## Salão Cedido (v14b): camadas pintadas alinhadas ao fundo (ferramentas/cenarios/salao_cedido_camadas.py, ComfyUI
## v14_salao_cedido_s17 com referência e6_poco): o poço com o círculo dourado partido junto com o mármore, placas
## caindo em perspectiva, borda interna em sombra e correntes em profundidade; e os pilares apagados pela forma.
var _tex_poco: Texture2D = preload("res://assets/cenario/zeus/salao_poco.png")
var _tex_pilares: Texture2D = preload("res://assets/cenario/zeus/salao_pilares_apagados.png")

func iniciar(a: Node2D) -> void:
	arena = a; chefe = a.chefe; jogador = a.jogador; hud = a.hud
	z_index = -1
	dialogo = CanvasLayer.new(); dialogo.set_script(load("res://scripts/dialogo.gd")); dialogo.name = "Dialogo"; add_child(dialogo)
	voz = CanvasLayer.new(); voz.set_script(load("res://scripts/voz_interrompe.gd")); voz.name = "Voz"; add_child(voz)
	_sobre = Node2D.new(); _sobre.z_index = 6; _sobre.z_as_relative = false; add_child(_sobre); _sobre.draw.connect(_desenhar_sobre)
	if EstadoTeste.fase_essencia >= 5 and EstadoTeste.ramo_final == "":
		_quebrado(); return
	chefe.vida_minima = 1
	chefe.piso_atingido.connect(func(): _rendicao.call_deferred())
	estado = "luta"

func _controle(ligado: bool) -> void:
	jogador.set_physics_process(ligado)
	if jogador.has_node("Ataque"): jogador.get_node("Ataque").set_physics_process(ligado)
	if not ligado: jogador.velocity = Vector2.ZERO
	hud.bloquear_pausa = not ligado

# ---------- retomada: o salão já quebrado ----------
func _quebrado() -> void:
	estado = "quebrado"
	arena.resultado = "vitoria"   # sem luta nem painel; a essência não é concedida de novo
	chefe.set_physics_process(false); chefe.contido = true; chefe.visible = false
	chefe.collision_layer = 0; chefe.remove_from_group(&"inimigos")
	_circulo_apagado = 1.0; _rachas = 1.0; _poco = 1.0; _pilares_apagados = [1.0, 1.0, 1.0, 1.0]; _marcas = 0.6
	for amb in arena.get_children():
		if amb.get_script() and str(amb.get_script().resource_path).ends_with("ambiente_trono_zeus.gd"): amb._calmaria = 1.0; amb.apagado = 1.0
	_controle(true)
	estado = "fenda"
	hud.mostrar_objetivo("O salão cedeu. Desça pela fenda no círculo.", 8.0)
	hud.ocultar_chefe.call_deferred()   # Zeus já caiu: a barra não volta ao retomar por Continuar
	voz.iniciar_interrupcoes()

# ---------- A · de joelhos fora do círculo ----------
func _rendicao() -> void:
	if estado != "luta": return
	estado = "rendicao"; rendicoes += 1
	chefe.contido = true
	_controle(false); hud.esconder_dica()
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree(): return
	chefe.set_physics_process(false); hud.esconder_dica()   # a dica de guarda aberta da luta não fica sobre a rendição
	# cambaleia para fora do círculo de contenção e cai de joelhos
	var fora: float = CENTRO.x + (RX + 70.0) * (1.0 if chefe.global_position.x >= CENTRO.x else -1.0)
	chefe.sprite.play("derrota"); chefe.sprite.pause(); chefe.sprite.frame = 8
	var tx := create_tween(); tx.tween_property(chefe, "global_position:x", fora, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tx.finished
	if not is_inside_tree(): return
	chefe.sprite.frame = 12
	var tj := create_tween(); tj.tween_property(chefe.sprite, "position:y", chefe.sprite.position.y + 10.0, 0.3).set_trans(Tween.TRANS_QUAD)
	# fora do círculo: o ritual apaga
	var tc := create_tween(); tc.tween_property(self, "_circulo_apagado", 1.0, 0.9)
	Audio.tocar("raio_dissipar", -2.0, 0.0); Efeitos.tremer(5.0, 0.3)
	await get_tree().create_timer(0.6).timeout
	# a folha de bronze no degrau do trono
	var tf := create_tween(); tf.tween_property(self, "_folha", 1.0, 0.6)
	Audio.tocar("ui_navegar", -6.0, 0.0)
	_mostrar_detalhe(true)
	dialogo.falar([
		["heroi", "Ela usava isto quando você veio."],
		["zeus", "Agi antes de explicar. Temi o que dormia em você, e a minha pressa o acordou. Sua mãe pagou pelo meu medo."],
		["zeus", "Separadas, as cinco essências seguram quem está sob este salão. Reunidas em você, abrem a prisão. A voz que você ouve é a dele."],
		["heroi", "Isso não desfaz o que você fez."],
		["voz_rotulo", "Um último golpe."]])
	await dialogo.terminou
	if not is_inside_tree(): return
	_mostrar_detalhe(false)
	hud.mostrar_objetivo("Zeus está de joelhos. Termine o confronto (%s)." % Controles.tecla("atacar"), 9.0)
	estado = "armado"; _armar_em = 0.35
	_controle(true)
	jogador.get_node("Visual").scale.x = signf(chefe.global_position.x - jogador.global_position.x)

## Detalhe em moldura (alto à direita, longe do HUD e da caixa de fala): a folha de bronze no degrau do trono.
var detalhe: Panel
func _mostrar_detalhe(ligar: bool) -> void:
	if detalhe == null:
		var cl := CanvasLayer.new(); cl.layer = 23; add_child(cl)
		detalhe = UiEstilo.painel(true); detalhe.position = Vector2(900, 40); detalhe.size = Vector2(340, 205); detalhe.modulate.a = 0.0; detalhe.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(detalhe)
		var tr := TextureRect.new(); tr.texture = load("res://assets/historia/z_folha_degrau.jpg"); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; tr.position = Vector2(14, 12); tr.size = Vector2(312, 181); detalhe.add_child(tr)
	var tw := create_tween(); tw.tween_property(detalhe, "modulate:a", 1.0 if ligar else 0.0, 0.6 if ligar else 0.35)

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
			_insistiu = true; hud.mostrar_objetivo("Zeus espera o golpe final (%s)." % Controles.tecla("atacar"), 5.0)
	if estado == "fenda" and is_instance_valid(jogador) and absf(jogador.global_position.x - CENTRO.x) < 70.0 and jogador.is_on_floor():
		_cair()
	for dd in _detritos: dd[1].y += 900.0 * delta; dd[0] += dd[1] * delta; dd[2] -= delta
	_detritos = _detritos.filter(func(dd): return dd[2] > 0.0)
	if _poco > 0.3 and randf() < delta * 6.0:
		_detritos.append([CENTRO + Vector2(randf_range(-RX * 0.5, RX * 0.5) * _poco, randf_range(-8, 8)), Vector2(randf_range(-20, 20), randf_range(20, 80)), 0.9])
	queue_redraw(); _sobre.queue_redraw()

func _golpe_final() -> void:
	estado = "golpe"; golpes_finais += 1
	hud.esconder_dica()
	_controle(false)
	# recolhe a folha antes de golpear
	var tf := create_tween(); tf.tween_property(self, "_folha", 0.0, 0.25)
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
	var c := CanvasLayer.new(); c.layer = 28; add_child(c)
	var f := ColorRect.new(); f.color = Color(1, 0.95, 0.75); f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(f)
	var tfl := create_tween(); tfl.tween_property(f, "color:a", 0.0, 0.5); tfl.tween_callback(c.queue_free)
	Audio.tocar("acerto", 0.0, 0.0)
	chefe.desintegracao_adiada = chefe.desintegracao; chefe.desintegracao = ""
	chefe.contido = false; chefe.vida_minima = 0; chefe._protecao = 0.0
	chefe.receber_dano(chefe.vida)   # → arena._vitoria → preco()
	await get_tree().create_timer(0.45 * 0.3).timeout
	Engine.time_scale = 1.0

# ---------- C · absorção e preço ----------
func preco() -> void:
	hud.ocultar_chefe(true)   # derrotado: a barra desbota antes do painel
	estado = "preco"
	var v: Node2D = jogador.get_node("Visual")
	for i in 7:   # fios de luz saem do deus e entram no peito
		var p := Polygon2D.new(); p.polygon = PackedVector2Array([Vector2(-6, 0), Vector2(0, -3), Vector2(6, 0), Vector2(0, 3)])
		p.color = Color(1.0, 0.9, 0.5, 0.95); p.global_position = chefe.global_position + Vector2(randf_range(-30, 30), randf_range(-160, -60)); arena.add_child(p)
		var ini: Vector2 = p.global_position; var fim: Vector2 = jogador.global_position + Vector2(v.scale.x * 6.0, -96.0)
		var meio: Vector2 = (ini + fim) / 2.0 + Vector2(0, -120.0 - 15.0 * i)
		var tw := create_tween(); tw.tween_interval(0.07 * i)
		tw.tween_method(func(k: float): p.global_position = ini.lerp(meio, k).lerp(meio.lerp(fim, k), k), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): Efeitos.faiscas(p.global_position, Color(1, 0.9, 0.5), 6); p.queue_free())
	Audio.tocar("raio_carga", -4.0, 0.0)
	await get_tree().create_timer(1.1).timeout
	# a quinta marca acende; as outras quatro respondem de dentro dele
	Efeitos.tremer(8.0, 0.5); Audio.tocar("raio_estalo", -4.0, 0.0)
	var tm := create_tween(); tm.tween_property(self, "_marcas", 1.0, 0.6)
	if EstadoTeste.fase_essencia < 5:
		concessoes += 1
		EstadoTeste.fase_essencia = 5
	EstadoTeste.cena_atual = arena.scene_file_path   # retomar: o salão já quebrado, antes da queda
	EstadoTeste.salvar()
	hud.mostrar_objetivo("Cinco marcas. Nenhuma voltou aos guardiões.", 4.0)
	await get_tree().create_timer(1.4).timeout
	chefe.set_physics_process(true)
	chefe.desintegracao = chefe.desintegracao_adiada; chefe._iniciar_desfazer()
	voz.iniciar_interrupcoes()   # o preço: o silêncio acabou
	await get_tree().create_timer(1.0).timeout
	fim_preco.emit()

# ---------- D · o salão cede ----------
func salao() -> void:
	estado = "quebrando"
	hud.bloquear_pausa = true
	Audio.tocar("correntes_irromper", -3.0, 0.0); Efeitos.tremer(7.0, 0.6)
	var tw := create_tween(); tw.tween_property(self, "_rachas", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	for amb in arena.get_children():   # a luz da vitória apaga junto com os pilares
		if amb.get_script() and str(amb.get_script().resource_path).ends_with("ambiente_trono_zeus.gd"):
			create_tween().tween_property(amb, "apagado", 1.0, 2.8).set_delay(1.2)
	for i in 4:   # os pilares de luz apagam um a um
		tw.tween_callback(func(): Audio.tocar("raio_dissipar", -6.0, 0.05))
		tw.tween_property(self, "_pilares_apagados", _vetor_apagado(i), 0.35)
	tw.tween_callback(func(): Audio.tocar("correntes_afundar", -2.0, 0.0); Efeitos.tremer(12.0, 0.8))
	tw.tween_property(self, "_poco", 1.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if not is_inside_tree(): return
	estado = "fenda"
	_controle(true)
	hud.mostrar_objetivo("O salão cedeu. Desça pela fenda no círculo.", 8.0)

func _vetor_apagado(ate: int) -> Array:
	var r: Array = []
	for k in 4: r.append(1.0 if k <= ate else 0.0)
	return r

func _cair() -> void:
	estado = "caindo"; quedas += 1
	_controle(false)
	voz.parar()
	EstadoTeste.cena_atual = EPILOGO; EstadoTeste.salvar()   # retomar no epílogo (volta à escolha)
	Audio.tocar("correntes_afundar", -2.0, 0.0)
	var c := CanvasLayer.new(); c.layer = 25; add_child(c)
	var f := ColorRect.new(); f.color = Color(0.05, 0.0, 0.02, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(f)
	var tw := create_tween()
	tw.tween_property(jogador, "global_position", Vector2(CENTRO.x, CENTRO.y + 10.0), 0.35).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(jogador, "global_position:y", CENTRO.y + 420.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(jogador.get_node("Visual"), "scale", jogador.get_node("Visual").scale * 0.6, 0.9)
	tw.parallel().tween_property(f, "color:a", 1.0, 0.8).set_delay(0.3)
	await tw.finished
	EstadoTeste.entrada_pendente = "queda"
	get_tree().change_scene_to_file(EPILOGO)

# ---------- desenho ----------
func _elipse(no: CanvasItem, c: Vector2, rx: float, ry: float, cor: Color) -> void:
	if rx < 1.5 or ry < 1.0: return
	var pts := PackedVector2Array()
	for i in 33: pts.append(c + Vector2(cos(TAU * i / 32.0) * rx, sin(TAU * i / 32.0) * ry))
	no.draw_colored_polygon(pts, cor)

func _irregular(c: Vector2, rx: float, ry: float, cor: Color, semente: int) -> void:
	if rx < 2.0 or ry < 1.5: return
	var rng := RandomNumberGenerator.new(); rng.seed = semente
	var pts := PackedVector2Array()
	for i in 28:
		var k: float = rng.randf_range(0.82, 1.08)
		pts.append(c + Vector2(cos(TAU * i / 28.0) * rx * k, sin(TAU * i / 28.0) * ry * k))
	draw_colored_polygon(pts, cor)

func _draw() -> void:
	# o círculo de contenção apagando (por cima da pintura, atrás dos personagens)
	if _circulo_apagado > 0.0: _elipse(self, CENTRO, RX + 6, RY + 4, Color(0.12, 0.1, 0.16, 0.55 * _circulo_apagado * (1.0 - _poco)))
	for i in 4:   # os pilares de luz apagam pela forma das colunas (camada pintada, atrás dos personagens)
		var kp: float = _pilares_apagados[i]
		if kp > 0.0: draw_texture_rect_region(_tex_pilares, PILARES[i], PILARES[i], Color(1, 1, 1, kp))
	if _rachas > 0.0 and _poco < 1.0:   # rachaduras em raio a partir do centro do círculo (somem dentro do poço pintado)
		var rng := RandomNumberGenerator.new(); rng.seed = 5
		for r in 14:
			var ang: float = TAU * r / 14.0 + rng.randf_range(-0.15, 0.15)
			var pts := PackedVector2Array([CENTRO]); var p := CENTRO
			for k in 7:
				if float(k) / 7.0 > _rachas: break
				p += Vector2(cos(ang + rng.randf_range(-0.35, 0.35)) * RX / 7.0, sin(ang) * RY / 7.0 * 1.2); pts.append(p)
			if pts.size() > 1:
				draw_polyline(pts, Color(0.05, 0.02, 0.04, 0.85 * (1.0 - _poco)), 4.0, true)
				draw_polyline(pts, Color(1.0, 0.85, 0.45, 0.8 * (1.0 - _poco)), 1.4, true)
	if _poco > 0.0:   # o poço pintado: o círculo e o mármore cedem juntos (cresce do centro e escurece por dentro)
		var e: float = _poco * _poco * (3.0 - 2.0 * _poco)
		draw_set_transform(CENTRO, 0.0, Vector2(lerpf(0.72, 1.0, e), lerpf(0.45, 1.0, e)))
		draw_texture(_tex_poco, -CENTRO, Color(1, 1, 1, clampf(_poco * 1.6, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO)
		if _poco > 0.8:   # o ponto de descida: a brasa lá embaixo respira devagar
			_elipse(self, CENTRO + Vector2(0, 14), RX * 0.32, RY * 0.38, Color(0.75, 0.12, 0.05, (0.1 + 0.08 * sin(_t * 1.7)) * (_poco - 0.8) * 5.0))
	if _folha > 0.0:   # a folha de bronze amassada no degrau do trono
		var c := DEGRAU; var a2: float = _folha
		draw_circle(c + Vector2(0, -3), 30.0, Color(1.0, 0.85, 0.5, 0.1 * a2))
		var pts := PackedVector2Array()
		for v in [Vector2(-10, 0), Vector2(-3, -6), Vector2(7, -5), Vector2(11, 0), Vector2(4, 4), Vector2(-6, 3)]: pts.append(c + v * 1.7)
		draw_colored_polygon(pts, Color(0.7, 0.45, 0.2, a2))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1.0, 0.8, 0.45, a2), 1.3, true)
		draw_line(c + Vector2(-13, 0), c + Vector2(15, -3), Color(0.45, 0.27, 0.1, a2), 1.4)
		draw_circle(c + Vector2(0, -2), 14.0, Color(1.0, 0.85, 0.5, 0.12 * a2 * (0.7 + 0.3 * sin(_t * 2.0))))

func _desenhar_sobre() -> void:
	for dd in _detritos: _sobre.draw_rect(Rect2(dd[0] - Vector2(3, 3), Vector2(6, 6)), Color(0.55, 0.5, 0.48, clampf(dd[2], 0.0, 1.0)))
	if _marcas > 0.0 and is_instance_valid(jogador):   # as cinco marcas girando em volta do herói
		var c: Vector2 = jogador.global_position + Vector2(0, -96)
		for i in 5:
			var ang: float = _t * 1.6 + TAU * i / 5.0
			var p := c + Vector2(cos(ang) * 34.0, sin(ang) * 12.0)
			_sobre.draw_circle(p, 5.0, Color(COR_MARCAS[i], 0.85 * _marcas))
			_sobre.draw_circle(p, 9.0, Color(COR_MARCAS[i], 0.2 * _marcas))
