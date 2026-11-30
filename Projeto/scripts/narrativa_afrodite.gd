extends Node2D
## Narrativa do Santuário de Afrodite (Historia_Completa.pdf, Área 02), montada pela arena_chefe quando fase_id == "afrodite".
##  A · antes da luta (só na 1ª vez, fica salvo): o herói exige o caminho até Zeus; Afrodite confirma o ataque e fala
##      da outra presença; a voz chama a contenção de "arrancar"; a rosácea escurece e a luta começa.
##  B · contenção (Afrodite com 1 de vida — nenhum golpe passa disso): ela para e ergue três espelhos com o rosto da mãe,
##      que começa a se desfazer; a voz ameaça a lembrança; Afrodite explica; o herói hesita; depois a tecla de ataque
##      aparece e o golpe final só sai com um NOVO toque (nem a tecla que avançou a fala, nem golpe já iniciado, nem tecla presa).
##  C · preço (depois do golpe): espelhos e rosácea partem, música corta, zumbido, folha de bronze; "a risada… como era?";
##      Afrodite: "Cada essência toma algo de você para abrir espaço." → ela se desfaz → selo e painel (arena).
##  D · mapa (ao clicar Continuar): pergaminho com a rota Santuário → Fortaleza de Ares → montanhas → Olimpo; a voz
##      pressiona; o herói não responde; o portal de Ares cai e abre.
signal fim_preco
const TEX_MOLDURA := "res://assets/cenario/afrodite/espelho_moldura.png"
const TEX_OFICINA := "res://assets/historia/a1_oficina.jpg"
const ROSTO_MAE := Rect2i(750, 30, 230, 323)  # recorte da mãe sorrindo na oficina (prólogo), na proporção do vidro
## vidro oval da moldura (espelho_moldura.png, 113×160): x 19–93, y 27–131 → largura e altura em fração da altura
const VIDRO := Vector2(74.0 / 160.0, 104.0 / 160.0)
const TEX_FOLHA := "res://assets/historia/a1b_folha.jpg"
const TEX_MAPA := "res://assets/cenario/afrodite/mapa_rota.png"
const TEX_CACOS := "res://assets/cenario/afrodite/cacos/"
const TEX_ROSACEA_PARTIDA := "res://assets/cenario/afrodite/rosacea_partida.png"
const ROSACEA := Rect2(430, 22, 420, 420)     # região da rosácea na tela (1280×720); = rosacea_v008.py

var arena: Node2D
var chefe: Node2D
var jogador: Node2D
var hud: CanvasLayer
var dialogo: CanvasLayer
var estado: String = ""        # "abertura", "luta", "contencao", "armado", "golpe", "preco", "fim"
var golpes_finais: int = 0     # testes: o golpe final acontece uma vez
var contencoes: int = 0        # testes: a contenção começa uma vez
var _espelhos: Array = []      # [Node2D raiz, Sprite2D reflexo]
var _sumir: float = 0.0
var _anel: float = 0.0
var _t: float = 0.0
var _armar_em: float = -1.0
var _armado_desde: float = 0.0
var _insistiu: bool = false
var _rosacea_escura: Sprite2D
var _rosacea_partida: Sprite2D
var _cacos: Array = []         # [Sprite2D, velocidade, giro]
var _voz_solta: Label

func iniciar(a: Node2D) -> void:
	arena = a; chefe = a.chefe; jogador = a.jogador; hud = a.hud
	z_index = 3
	dialogo = CanvasLayer.new(); dialogo.set_script(load("res://scripts/dialogo.gd")); dialogo.name = "Dialogo"; add_child(dialogo)
	chefe.vida_minima = 1
	chefe.piso_atingido.connect(func(): _contencao.call_deferred())
	_montar_rosacea()
	if not EstadoTeste.conversa_afrodite:
		_abertura()
	else:
		estado = "luta"

func _controle(ligado: bool) -> void:
	jogador.set_physics_process(ligado)
	if jogador.has_node("Ataque"): jogador.get_node("Ataque").set_physics_process(ligado)
	if not ligado: jogador.velocity = Vector2.ZERO
	hud.bloquear_pausa = not ligado

func _virar_para(no: Node2D, alvo_x: float) -> void:
	if no == jogador: jogador.get_node("Visual").scale.x = signf(alvo_x - jogador.global_position.x)
	else: no.lado = signf(alvo_x - no.global_position.x); no.sprite.flip_h = no.lado < 0

# ---------- A · antes da luta ----------
func _abertura() -> void:
	estado = "abertura"
	chefe.contido = true; _controle(false)
	await get_tree().create_timer(2.5).timeout  # o nome do lugar aparece primeiro
	if not is_inside_tree(): return
	_virar_para(jogador, chefe.global_position.x); _virar_para(chefe, jogador.global_position.x)
	dialogo.falar([
		["heroi", "Os espelhos viram aquela noite. Me mostre o caminho até Zeus."],
		["afrodite", "Zeus atacou você. Não vou defendê-lo."],
		["afrodite", "Mas há outra presença presa a essa força. Preciso contê-la para saber de onde ela vem."],
		["voz", "— Contenção. É assim que os deuses chamam arrancar."],
		["heroi", "O caminho. Sem tocar nas minhas lembranças."],
		["afrodite", "Não posso prometer isso."]])
	await dialogo.terminou
	EstadoTeste.conversa_afrodite = true; EstadoTeste.salvar()
	# os espelhos se fecham: a rosácea escurece e esfria
	Audio.tocar("correntes_baixar", -10.0, 0.0)
	create_tween().tween_property(_rosacea_escura, "modulate:a", 0.55, 0.9)
	Efeitos.tremer(4.0, 0.3)
	await get_tree().create_timer(0.6).timeout
	estado = "luta"
	chefe.contido = false; chefe.tempo = 0.9; _controle(true)
	hud.mostrar_objetivo(arena.objetivo, 6.0)

# ---------- B · a nova contenção ----------
func _contencao() -> void:
	if estado in ["contencao", "armado", "golpe", "preco", "fim"]: return
	estado = "contencao"; contencoes += 1
	chefe.contido = true; _controle(false); hud.esconder_dica()
	for n in arena.get_children():  # esferas ainda no ar se desfazem
		if n.get_script() and String(n.get_script().resource_path).get_file().begins_with("projetil"): n.queue_free()
	Audio.musica("", 2.5)
	Audio.tocar("aviso_carga", -6.0, 0.0)
	_virar_para(chefe, jogador.global_position.x)
	_criar_espelhos()
	create_tween().tween_property(self, "_anel", 1.0, 0.8)
	create_tween().tween_property(self, "_sumir", 0.45, 6.0).set_delay(1.0)  # o rosto começa a se desfazer
	await get_tree().create_timer(1.4).timeout
	_virar_para(jogador, _espelhos[1][0].global_position.x)
	dialogo.falar([
		["voz", "— Olhe. Essa é a próxima lembrança que você vai perder."],
		["afrodite", "Estou fechando o caminho que essa presença usa para alcançar suas lembranças. Fique parado."]])
	await dialogo.terminou
	# hesitação: olha os espelhos, a espada baixa, depois volta-se para ela
	await get_tree().create_timer(1.0).timeout
	_virar_para(jogador, chefe.global_position.x)
	create_tween().tween_property(self, "_sumir", 0.8, 14.0)  # se ele esperar, a imagem continua sumindo (sem consequência)
	_armar_em = 0.35  # arma só depois de soltar a tecla de ataque e passar este tempo
	estado = "armado"; _armado_desde = _t

func _armar_pronto() -> bool:
	return estado == "armado" and _armar_em <= 0.0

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
		elif not _insistiu and _t - _armado_desde > 9.0:
			_insistiu = true; _voz("— Ela está quase terminando.")
	for e in _espelhos:
		(e[1].material as ShaderMaterial).set_shader_parameter("sumir", _sumir)
		e[0].position.y += sin(_t * 1.6 + e[0].get_index()) * 0.15
	for c in _cacos:
		c[1].y += 700.0 * delta; c[0].position += c[1] * delta; c[0].rotation += c[2] * delta
		c[0].modulate.a = maxf(c[0].modulate.a - delta * 0.45, 0.0)
	queue_redraw()

func _draw() -> void:
	if _anel > 0.0 and estado in ["contencao", "armado"] and is_instance_valid(jogador):
		var c: Vector2 = jogador.global_position; var p := 0.5 + 0.5 * sin(_t * 3.0)
		for i in 3:
			var rx: float = (70.0 + i * 16.0 + p * 6.0) * _anel
			var pts := PackedVector2Array()
			for k in 41: pts.append(c + Vector2(cos(TAU * k / 40.0) * rx, sin(TAU * k / 40.0) * rx * 0.22))
			draw_polyline(pts, Color(1, 0.6, 0.85, (0.55 - i * 0.15) * _anel), 3.0, true)
		var lin := chefe.global_position + Vector2(0, -110)
		for e in _espelhos: draw_line(lin, e[0].global_position, Color(1, 0.7, 0.9, 0.18 * _anel), 2.0, true)

func _criar_espelhos() -> void:
	var mold: Texture2D = load(TEX_MOLDURA)
	# textura própria do recorte (com AtlasTexture o UV do shader seria o da ilustração inteira e o oval não fecha)
	var img: Image = (load(TEX_OFICINA) as Texture2D).get_image()
	if img.is_compressed(): img.decompress()
	var rosto := ImageTexture.create_from_image(img.get_region(ROSTO_MAE))
	var hx: float = clampf(jogador.global_position.x, 300.0, 980.0)
	var pos := [Vector2(hx - 170, 300), Vector2(hx, 236), Vector2(hx + 170, 300)]
	for i in 3:
		var r := Node2D.new(); r.position = pos[i]; r.scale = Vector2.ONE * 0.2; r.modulate.a = 0.0; add_child(r)
		var alt: float = 150.0 if i == 1 else 120.0
		var m := Sprite2D.new(); m.texture = mold; m.scale = Vector2.ONE * (alt / mold.get_height())
		var sh := ShaderMaterial.new(); sh.shader = load("res://shaders/reflexo_mae.gdshader")
		var f := Sprite2D.new(); f.texture = rosto; f.material = sh
		f.scale = Vector2(alt * VIDRO.x / ROSTO_MAE.size.x, alt * VIDRO.y / ROSTO_MAE.size.y)   # o rosto preenche o vidro oval
		r.add_child(m); r.add_child(f)   # o rosto por cima do vidro da moldura (a moldura do Jardim já tem vidro pintado)
		_espelhos.append([r, f])
		var tw := create_tween().set_parallel()
		tw.tween_property(r, "scale", Vector2.ONE, 0.6).set_delay(i * 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(r, "modulate:a", 1.0, 0.4).set_delay(i * 0.15)
		Efeitos.faiscas(pos[i], Color(1, 0.75, 0.9), 10)

func _voz(texto: String) -> void:  # fala solta da voz (não bloqueia): violeta, no alto, com o sussurro
	if is_instance_valid(_voz_solta): _voz_solta.queue_free()
	var c := CanvasLayer.new(); c.layer = 24; add_child(c)
	_voz_solta = Label.new(); _voz_solta.text = texto; _voz_solta.position = Vector2(0, 150); _voz_solta.size = Vector2(1280, 40)
	_voz_solta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _voz_solta.add_theme_font_size_override("font_size", 24)
	_voz_solta.add_theme_color_override("font_color", Color(0.82, 0.7, 1.0)); _voz_solta.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_voz_solta.add_theme_constant_override("outline_size", 6); c.add_child(_voz_solta)
	Audio.tocar("correntes_afundar", -16.0, 0.0); Audio.tocar("raio_dissipar", -20.0, 0.0)
	var tw := create_tween(); tw.tween_property(_voz_solta, "modulate:a", 1.0, 0.3).from(0.0); tw.tween_interval(3.2); tw.tween_property(_voz_solta, "modulate:a", 0.0, 0.6)

# ---------- C · o golpe e o preço ----------
func _golpe_final() -> void:
	estado = "golpe"; golpes_finais += 1
	hud.esconder_dica()
	if is_instance_valid(_voz_solta): _voz_solta.get_parent().queue_free()
	var v: Node2D = jogador.get_node("Visual")
	var lado: float = signf(chefe.global_position.x - jogador.global_position.x)
	v.scale.x = lado
	var alvo: float = chefe.global_position.x - lado * 78.0
	var spr: AnimatedSprite2D = v.get_node_or_null("Sprite") if v.has_node("Sprite") else (v as AnimatedSprite2D)
	var tw := create_tween()
	tw.tween_property(jogador, "global_position:x", alvo, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if spr: spr.play("atacar"); spr.speed_scale = 1.6
	Audio.tocar("espada_golpe", -1.0, 0.0)
	await get_tree().create_timer(0.16).timeout
	Engine.time_scale = 0.3
	_flash_tela(Color(1, 0.95, 0.97), 0.5)
	Audio.tocar("acerto", 0.0, 0.0)
	chefe.desintegracao_adiada = chefe.desintegracao; chefe.desintegracao = ""  # ela fica de joelhos até a última fala
	chefe.contido = false; chefe.vida_minima = 0; chefe._protecao = 0.0
	chefe.receber_dano(chefe.vida)   # morreu → arena._vitoria → preco()
	await get_tree().create_timer(0.45 * 0.3).timeout
	Engine.time_scale = 1.0

func _flash_tela(cor: Color, dur: float) -> void:
	var c := CanvasLayer.new(); c.layer = 28; add_child(c)
	var f := ColorRect.new(); f.color = cor; f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(f)
	var tw := create_tween(); tw.tween_property(f, "color:a", 0.0, dur); tw.tween_callback(c.queue_free)

## Chamado pela arena na vitória (no lugar da espera fixa): espelhos partem, a perda, a fala dela, ela se desfaz.
func preco() -> void:
	estado = "preco"
	_controle(false)
	await get_tree().create_timer(0.5).timeout
	# o feixe da essência vai dela até ele; os espelhos e a rosácea partem
	arena._brilho = 1.0
	Audio.tocar("vidro_partir", -2.0, 0.0); Efeitos.tremer(9.0, 0.45)
	_partir_espelhos()
	create_tween().tween_property(_rosacea_partida, "modulate:a", 1.0, 0.25)
	create_tween().tween_property(self, "_anel", 0.0, 0.5)
	await get_tree().create_timer(1.4).timeout
	# a perda: o som muda (música e ambiente somem, fica o zumbido) e aparece a folha de bronze
	Audio.ambiente("")
	Audio.tocar("zumbido_perda", -8.0, 0.0)
	var escuro := _escurecer(0.35)
	var inset := _inset_folha()
	var v: Node2D = jogador.get_node("Visual")
	var tw := create_tween().set_parallel()
	tw.tween_property(v, "rotation", -0.12 * signf(v.scale.x), 0.6)
	tw.tween_property(v, "modulate", Color(0.85, 0.82, 0.86), 0.6)
	await get_tree().create_timer(1.0).timeout
	dialogo.falar([["heroi", "Eu ainda vejo o rosto dela. Mas a risada… como era?"],
		["afrodite", "Cada essência toma algo de você para abrir espaço."]])
	await dialogo.terminou
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(inset, "modulate:a", 0.0, 0.6); tw2.tween_property(escuro, "color:a", 0.0, 0.8)
	tw2.tween_property(v, "rotation", 0.0, 0.5); tw2.tween_property(v, "modulate", Color.WHITE, 0.5)
	# só agora ela se desfaz
	chefe.desintegracao = chefe.desintegracao_adiada; chefe._iniciar_desfazer()
	await get_tree().create_timer(2.2).timeout
	estado = "fim"
	fim_preco.emit()

func _partir_espelhos() -> void:
	var texs: Array = []
	for i in 8:
		var p := TEX_CACOS + "caco_%d.png" % i
		if ResourceLoader.exists(p): texs.append(load(p))
	for e in _espelhos:
		var c: Vector2 = e[0].global_position
		e[0].queue_free()
		Efeitos.faiscas(c, Color(1, 0.8, 0.92), 16)
		for k in 5: _caco(texs, c)
	_espelhos.clear()
	for k in 10: _caco(texs, Vector2(randf_range(ROSACEA.position.x + 60, ROSACEA.end.x - 60), randf_range(120, 300)))

func _caco(texs: Array, pos: Vector2) -> void:
	var s := Sprite2D.new(); s.position = pos; add_child(s)
	if texs.is_empty():
		var img := Image.create(8, 14, false, Image.FORMAT_RGBA8); img.fill(Color(1, 0.8, 0.9, 0.9)); s.texture = ImageTexture.create_from_image(img)
	else:
		s.texture = texs[randi() % texs.size()]; s.scale = Vector2.ONE * randf_range(18.0, 34.0) / s.texture.get_height()
	_cacos.append([s, Vector2(randf_range(-260, 260), randf_range(-320, -80)), randf_range(-8, 8)])

func _escurecer(alvo: float) -> ColorRect:
	var c := CanvasLayer.new(); c.layer = 20; add_child(c)
	var f := ColorRect.new(); f.color = Color(0.05, 0.03, 0.06, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(f)
	create_tween().tween_property(f, "color:a", alvo, 0.8)
	return f

## A folha de bronze do prólogo, na mesma moldura pequena (sem o risco vermelho, pedido do Pedro em 30/11).
func _inset_folha() -> Control:
	var c := CanvasLayer.new(); c.layer = 21; add_child(c)
	var raiz := Control.new(); raiz.position = Vector2(856, 40); raiz.size = Vector2(380, 230); raiz.modulate.a = 0.0; c.add_child(raiz)
	var p := Panel.new(); p.size = raiz.size
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.08, 0.05, 0.03); sb.border_color = Color(0.82, 0.62, 0.32); sb.set_border_width_all(3); sb.set_corner_radius_all(4)
	p.add_theme_stylebox_override("panel", sb); raiz.add_child(p)
	var folha := AtlasTexture.new(); folha.atlas = load(TEX_FOLHA); folha.region = Rect2(472, 300, 480, 290)   # recorte na folha amassada
	# expand_mode ANTES do tamanho: senão o tamanho mínimo vira o da textura e a imagem vaza da moldura
	var tr := TextureRect.new(); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; tr.clip_contents = true
	tr.texture = folha; tr.position = Vector2(6, 6); tr.size = raiz.size - Vector2(12, 12); tr.modulate = Color(0.72, 0.62, 0.62); raiz.add_child(tr)
	var tw := create_tween(); tw.tween_property(raiz, "modulate:a", 1.0, 0.7)
	return raiz

# ---------- D · mapa e a voz ----------
## Chamado pela arena no "Continuar" da vitória, antes de o portal cair.
func mapa() -> void:
	_controle(false)
	var c := CanvasLayer.new(); c.layer = 22; add_child(c)
	var fundo := ColorRect.new(); fundo.color = Color(0.03, 0.02, 0.02, 0.0); fundo.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(fundo)
	var raiz := Control.new(); raiz.name = "Mapa"; raiz.position = Vector2(170, 46); raiz.size = Vector2(940, 508); raiz.modulate.a = 0.0; c.add_child(raiz)
	var tr := TextureRect.new(); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_SCALE   # (antes do tamanho)
	tr.texture = load(TEX_MAPA) if ResourceLoader.exists(TEX_MAPA) else null; tr.size = raiz.size; raiz.add_child(tr)
	var marcas := Node2D.new(); marcas.set_script(load("res://scripts/mapa_rota.gd")); raiz.add_child(marcas)
	var tw := create_tween().set_parallel()
	tw.tween_property(fundo, "color:a", 0.55, 0.5); tw.tween_property(raiz, "modulate:a", 1.0, 0.6)
	Audio.tocar("ui_navegar", -6.0, 0.0)
	await get_tree().create_timer(1.6).timeout
	dialogo.falar([["voz", "— Se parar agora, tudo o que você perdeu terá sido por nada."]])
	await dialogo.terminou
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(fundo, "color:a", 0.0, 0.5); tw2.tween_property(raiz, "modulate:a", 0.0, 0.5)
	await tw2.finished
	c.queue_free()

# ---------- rosácea (escurecer na abertura, partida na vitória) ----------
func _montar_rosacea() -> void:
	_rosacea_escura = Sprite2D.new(); _rosacea_escura.centered = false; _rosacea_escura.position = ROSACEA.position
	var img := Image.create(int(ROSACEA.size.x), int(ROSACEA.size.y), false, Image.FORMAT_RGBA8)
	var c := ROSACEA.size / 2.0
	for y in img.get_height():
		for x in img.get_width():
			var d: float = Vector2((x - c.x) / (c.x * 0.95), (y - c.y) / (c.y * 0.98)).length()
			img.set_pixel(x, y, Color(0.12, 0.08, 0.2, clampf(1.0 - smoothstep(0.85, 1.0, d), 0.0, 1.0) * 0.8))
	_rosacea_escura.texture = ImageTexture.create_from_image(img); _rosacea_escura.modulate.a = 0.55 if EstadoTeste.conversa_afrodite else 0.0
	arena._cen.add_child(_rosacea_escura)  # junto dos fundos: atrás dos personagens
	_rosacea_partida = Sprite2D.new(); _rosacea_partida.centered = false; _rosacea_partida.modulate.a = 0.0
	if ResourceLoader.exists(TEX_ROSACEA_PARTIDA):
		_rosacea_partida.texture = load(TEX_ROSACEA_PARTIDA); _rosacea_partida.position = ROSACEA.position
		_rosacea_partida.scale = ROSACEA.size / _rosacea_partida.texture.get_size()
	arena._cen.add_child(_rosacea_partida)

## Atalho só para testes automatizados antigos (vitória "imediata"): pula as falas, leva Afrodite à contenção e dá
## o golpe final pelo mesmo caminho do jogo (o preço, o selo e o salvamento continuam iguais).
func vencer_para_teste() -> void:
	while estado == "abertura":
		if dialogo.ativo: dialogo.pular()
		await get_tree().process_frame
	if estado == "luta":
		chefe._protecao = 0.0; chefe.receber_dano(999)
	while estado != "armado":
		if dialogo.ativo: dialogo.pular()
		await get_tree().process_frame
	while _armar_em > 0.0: await get_tree().process_frame
	_golpe_final()
	while estado != "fim":
		if dialogo.ativo: dialogo.pular()
		await get_tree().process_frame
