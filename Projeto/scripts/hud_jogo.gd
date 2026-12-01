extends CanvasLayer
## HUD do jogo (layout enxuto): vida e tentativas no canto, objetivo temporário, barra do chefe embaixo
## com rastro de dano, contador discreto de inimigos, dica de controles só na primeira vez,
## pausa (Esc) com objetivo, selos das essências e controles, telas de resultado e animação do selo.
signal pedido_reiniciar_area
signal pedido_menu
signal botao_resultado

const SELOS := ["afrodite", "ares", "hades", "poseidon", "zeus"]
const NOMES_SELO := ["Afrodite", "Ares", "Hades", "Poseidon", "Zeus"]


var _vidas: Array[TextureRect] = []
var _folhas: Array[TextureRect] = []
var _objetivo: Control
var _objetivo_txt: Label
var _obj_linha: Label   # depois que o painel some, o objetivo fica numa linha curta e discreta (painel completo na pausa)
var _contador: Label
var _barra: Control
var _barra_fill: ColorRect
var _barra_rastro: ColorRect
var _barra_larg: float = 0.0
var _valor: float = 1.0
var _rastro: float = 1.0
var _pausa: Control
var _resultado: Control
var _confirmar_reinicio: bool = false
var _pausa_painel: Panel
var _btn_reiniciar: Button
var _btn_continuar: Button
var objetivo: String = ""
var bloquear_pausa: bool = false
var reinicio_gasta_tentativa: bool = true  # false no Jardim (tutorial, tentativas livres)
var _livres: Label
var _tw_objetivo: Tween

## Chegada a um lugar novo: a tela sai de uma cor (a luz do portal) e o nome do lugar aparece e some.
func entrada(cor: Color, titulo: String, subtitulo: String) -> void:
	var c := CanvasLayer.new(); c.layer = 20; add_child(c)
	var f := ColorRect.new(); f.color = cor; f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(f)
	# faixa escura suave atrás do nome (legível sobre qualquer cenário)
	var gb := Gradient.new(); gb.colors = PackedColorArray([Color(0.12, 0.04, 0.06, 0.0), Color(0.12, 0.04, 0.06, 0.55), Color(0.12, 0.04, 0.06, 0.0)]); gb.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var gt := GradientTexture2D.new(); gt.gradient = gb; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1); gt.width = 4; gt.height = 64
	var faixa := TextureRect.new(); faixa.texture = gt; faixa.stretch_mode = TextureRect.STRETCH_SCALE; faixa.position = Vector2(0, 222); faixa.size = Vector2(1280, 150); faixa.modulate.a = 0.0; faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(faixa)
	var t := UiEstilo.rotulo_titulo(titulo.to_upper(), 46); t.size = Vector2(1280, 60); t.position = Vector2(0, 250); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_color_override("font_outline_color", Color(0.25, 0.08, 0.1, 0.9)); t.add_theme_constant_override("outline_size", 10); c.add_child(t)
	var s := Label.new(); s.text = subtitulo; s.size = Vector2(1280, 30); s.position = Vector2(0, 316); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_font_size_override("font_size", 22); s.add_theme_color_override("font_color", Color(1, 0.93, 0.85)); s.add_theme_color_override("font_outline_color", Color(0.2, 0.06, 0.08, 0.9)); s.add_theme_constant_override("outline_size", 6); c.add_child(s)
	var linha := ColorRect.new(); linha.color = Color(UiEstilo.OURO, 0.9); linha.size = Vector2(0, 2); linha.position = Vector2(640, 310); c.add_child(linha)
	t.modulate.a = 0.0; s.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(f, "color:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "modulate:a", 1.0, 0.6).set_delay(0.35)
	tw.tween_property(faixa, "modulate:a", 1.0, 0.5).set_delay(0.3)
	tw.tween_property(s, "modulate:a", 1.0, 0.6).set_delay(0.6)
	tw.tween_property(linha, "size:x", 360.0, 0.7).set_delay(0.45).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(linha, "position:x", 460.0, 0.7).set_delay(0.45).set_trans(Tween.TRANS_CUBIC)
	tw.chain().tween_interval(1.3)
	tw.chain().set_parallel().tween_property(t, "modulate:a", 0.0, 0.6)
	tw.tween_property(s, "modulate:a", 0.0, 0.6); tw.tween_property(linha, "modulate:a", 0.0, 0.6); tw.tween_property(faixa, "modulate:a", 0.0, 0.6)
	tw.chain().tween_callback(c.queue_free)

func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS
	var raiz := Control.new(); raiz.set_anchors_preset(Control.PRESET_FULL_RECT); raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = UiEstilo.tema(); add_child(raiz); raiz.name = "Raiz"
	# vida e tentativas (formas diferentes: não depende só de cor) sobre uma placa escura, legível em qualquer cenário
	var placa := Panel.new(); var sbp := StyleBoxFlat.new(); sbp.bg_color = Color(0.03, 0.02, 0.02, 0.6); sbp.set_corner_radius_all(10)
	sbp.border_color = Color(UiEstilo.OURO, 0.5); sbp.set_border_width_all(1); placa.add_theme_stylebox_override("panel", sbp)
	placa.position = Vector2(10, 8); placa.size = Vector2(156, 92); placa.mouse_filter = Control.MOUSE_FILTER_IGNORE; raiz.add_child(placa); placa.name = "Placa"
	for i in 3:
		var v := _icone("res://assets/interface/vida.png", Vector2(20 + i * 46, 16), 42); raiz.add_child(v); _vidas.append(v)
		var f := _icone("res://assets/interface/tentativa.png", Vector2(24 + i * 30, 62), 32); raiz.add_child(f); _folhas.append(f)
	_contador = Label.new(); _contador.position = Vector2(176, 70); _contador.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9)); _contador.add_theme_constant_override("outline_size", 5); _contador.add_theme_font_override("font", UiEstilo.fonte_titulo(700))
	_contador.add_theme_font_size_override("font_size", 16); _contador.add_theme_color_override("font_color", UiEstilo.OURO); raiz.add_child(_contador)
	# objetivo temporário
	# painel compacto (320 px): a altura acompanha o texto; some depois de alguns segundos e vira uma linha curta
	_objetivo = UiEstilo.painel(true); _objetivo.position = Vector2(18, 104); _objetivo.size = Vector2(320, 96); _objetivo.modulate.a = 0.0; raiz.add_child(_objetivo)
	var ot := UiEstilo.rotulo_titulo("OBJETIVO", 13); ot.position = Vector2(22, 14); _objetivo.add_child(ot)
	_objetivo_txt = Label.new(); _objetivo_txt.position = Vector2(22, 34); _objetivo_txt.size = Vector2(276, 48)
	_objetivo_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _objetivo_txt.add_theme_font_size_override("font_size", 15)
	_objetivo_txt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85)); _objetivo_txt.add_theme_constant_override("outline_size", 4); _objetivo.add_child(_objetivo_txt)
	_obj_linha = Label.new(); _obj_linha.position = Vector2(24, 104); _obj_linha.size = Vector2(420, 22); _obj_linha.modulate.a = 0.0
	_obj_linha.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; _obj_linha.add_theme_font_size_override("font_size", 15)
	_obj_linha.add_theme_color_override("font_color", Color(1, 0.93, 0.75)); _obj_linha.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_obj_linha.add_theme_constant_override("outline_size", 4); _obj_linha.mouse_filter = Control.MOUSE_FILTER_IGNORE; raiz.add_child(_obj_linha)
	# barra do chefe (embaixo, no centro)
	_barra = Control.new(); _barra.visible = false; raiz.add_child(_barra)
	var tex: Texture2D = load("res://assets/interface/barra_chefe.png")
	var w := 640.0; var h := w * tex.get_height() / tex.get_width()
	_barra.position = Vector2((1280 - w) / 2, 720 - h - 14); _barra.size = Vector2(w, h)
	var x0 := w * 0.065; var x1 := w * 0.925; _barra_larg = x1 - x0
	var fundo := ColorRect.new(); fundo.color = Color(0.05, 0.04, 0.04); fundo.position = Vector2(x0, h * 0.3); fundo.size = Vector2(_barra_larg, h * 0.32); _barra.add_child(fundo)
	_barra_rastro = ColorRect.new(); _barra_rastro.color = Color(1, 0.95, 0.85, 0.9); _barra_rastro.position = fundo.position; _barra_rastro.size = fundo.size; _barra.add_child(_barra_rastro)
	_barra_fill = ColorRect.new(); _barra_fill.position = fundo.position; _barra_fill.size = fundo.size; _barra.add_child(_barra_fill)
	var moldura := TextureRect.new(); moldura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; moldura.stretch_mode = TextureRect.STRETCH_SCALE
	moldura.texture = tex; moldura.size = Vector2(w, h); _barra.add_child(moldura)
	var nome := UiEstilo.rotulo_titulo("", 26); nome.name = "Nome"; nome.position = Vector2(0, -38); nome.size = Vector2(w, 30)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _barra.add_child(nome)
	_montar_pausa(raiz); _montar_resultado(raiz)
	Audio.ligar_botoes(raiz)

func _icone(caminho: String, pos: Vector2, altura: float) -> TextureRect:
	var t := TextureRect.new(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.texture = load(caminho)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.position = pos
	t.size = Vector2(altura * t.texture.get_width() / t.texture.get_height(), altura)
	return t

# ---------- API ----------
func set_vida(atual: int, maxima: int) -> void:
	for i in _vidas.size():
		_vidas[i].visible = i < maxima
		_vidas[i].texture = load("res://assets/interface/vida.png" if i < atual else "res://assets/interface/vida_vazia.png")
		if i == atual:  # a que acabou de se perder pulsa
			var tw := create_tween(); _vidas[i].pivot_offset = _vidas[i].size / 2
			tw.tween_property(_vidas[i], "scale", Vector2(1.4, 1.4), 0.08); tw.tween_property(_vidas[i], "scale", Vector2.ONE, 0.2)

func set_tentativas(n: int) -> void:
	for i in _folhas.size():
		_folhas[i].modulate = Color(1.15, 1.1, 1.0) if i < n else Color(0.3, 0.27, 0.25, 0.45)

## Dica de tutorial no alto da tela (uma faixa com texto grande). `chave` evita repetir na mesma sessão.
## Prioridade do aviso: enquanto um golpe está sendo anunciado (inimigo preparando/golpeando, raio marcado no
## chão), a faixa de dica e o painel de objetivo recuam (quase transparentes) e dicas novas esperam o golpe passar.
var _aviso: bool = false
var _sem_aviso: float = 1.0
var _fila: Array = []

func _ha_aviso() -> bool:
	for e in get_tree().get_nodes_in_group(&"inimigos"):
		if "fase" in e and e.fase in [1, 2] and not e.derrotado: return true
	return not get_tree().get_nodes_in_group(&"raios_marcados").is_empty()

## sempre = true: aparece em qualquer dificuldade (ajuda depois de erros repetidos, ex.: corrente do Estige).
func dica(texto: String, duracao: float = 4.0, chave: String = "", fixa: bool = false, sempre: bool = false) -> void:
	if not sempre and not EstadoTeste.com_dicas(): return  # Médio e Difícil: sem dicas
	if chave != "":
		if EstadoTeste.dicas_vistas.has(chave): return
		EstadoTeste.dicas_vistas[chave] = true
	if _aviso and not fixa:  # espera o golpe anunciado passar
		_fila.append([texto, duracao]); return
	_mostrar_dica(texto, duracao)
	if fixa: $Raiz.get_node("Dica").set_meta("fixa", true)  # explica o próprio aviso (ex.: raio de demonstração): não recua

## Some com a dica atual antes do tempo (ex.: "mover" some assim que o jogador anda).
func esconder_dica() -> void:
	var d := $Raiz.get_node_or_null("Dica")
	if d == null: return
	d.name = "DicaSaindo"; var tw := create_tween(); tw.tween_property(d, "modulate:a", 0.0, 0.25); tw.tween_callback(d.queue_free)

func _recuar(no: CanvasItem, alvo: float, delta: float) -> void:  # self_modulate no nó e nos filhos (o modulate é do fade)
	no.self_modulate.a = move_toward(no.self_modulate.a, alvo, delta * 6.0)
	for f in no.get_children():
		if f is CanvasItem: _recuar(f, alvo, delta)

func _mostrar_dica(texto: String, duracao: float) -> void:
	var antiga := $Raiz.get_node_or_null("Dica")
	if antiga: antiga.free()
	var faixa := PanelContainer.new(); faixa.name = "Dica"
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.05, 0.03, 0.02, 0.78); sb.border_color = UiEstilo.OURO; sb.border_width_top = 2; sb.border_width_bottom = 2
	sb.content_margin_left = 28; sb.content_margin_right = 28; sb.content_margin_top = 10; sb.content_margin_bottom = 10; faixa.add_theme_stylebox_override("panel", sb)
	var l := Label.new(); l.text = texto; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UiEstilo.fonte_titulo(700)); l.add_theme_font_size_override("font_size", 22); l.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
	faixa.add_child(l); $Raiz.add_child(faixa); $Raiz.move_child(faixa, _pausa.get_index())
	faixa.reset_size(); faixa.position = Vector2((1280 - faixa.size.x) / 2, 14)  # faixa no topo: longe dos personagens e dos avisos
	faixa.modulate.a = 0.0
	var tw := create_tween(); tw.tween_property(faixa, "modulate:a", 1.0, 0.2); tw.tween_interval(duracao); tw.tween_property(faixa, "modulate:a", 0.0, 0.5); tw.tween_callback(faixa.queue_free)

## Jardim (tutorial): as folhas somem e um rótulo explica que morrer não gasta tentativa.
func set_tentativas_livres() -> void:
	reinicio_gasta_tentativa = false
	for f in _folhas: f.visible = false
	if _livres == null:
		_livres = Label.new(); _livres.position = Vector2(24, 64); _livres.add_theme_font_override("font", UiEstilo.fonte_titulo(700))
		_livres.add_theme_font_size_override("font_size", 15); _livres.add_theme_color_override("font_color", UiEstilo.CREME)
		_livres.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9)); _livres.add_theme_constant_override("outline_size", 5)
		_livres.text = "TUTORIAL · TENTATIVAS LIVRES"; $Raiz.add_child(_livres)
	_contador.position.x = 300; $Raiz/Placa.size.x = 278

## Ícone do poder roubado ao lado da vida (um só: o do último deus vencido): emblema do deus dentro do selo, arco de
## recarga (ou do tempo que resta, com o escudo erguido) e a tecla; pulsa ao ficar pronto.
const COR_PODER := {"afrodite": Color(1, 0.5, 0.85), "ares": Color(1, 0.55, 0.25), "hades": Color(0.45, 1, 0.7), "poseidon": Color(0.45, 0.8, 1), "zeus": Color(1, 0.9, 0.45)}
const NO_PODER := {"afrodite": "Bencao", "ares": "Escudo", "hades": "Passo", "poseidon": "Salto"}
var _icone_bencao: Control
var _bencao_pronta: bool = false
var _emblemas := {}
func _atualizar_bencao() -> void:
	var j := get_tree().get_first_node_in_group(&"jogador")
	var poder: String = EstadoTeste.poder_atual()
	var b: Node = j.get_node_or_null(NO_PODER.get(poder, "-")) if j else null
	var ativo: bool = b != null
	if _icone_bencao == null:
		_icone_bencao = Control.new(); _icone_bencao.position = Vector2(174, 10); _icone_bencao.size = Vector2(56, 56)
		_icone_bencao.mouse_filter = Control.MOUSE_FILTER_IGNORE; $Raiz.add_child(_icone_bencao)
		_icone_bencao.draw.connect(_desenhar_bencao)
	_icone_bencao.visible = ativo
	if not ativo: return
	var pronta: bool = b.pronto()
	if pronta and not _bencao_pronta:
		var tw := create_tween(); _icone_bencao.pivot_offset = Vector2(28, 28)
		tw.tween_property(_icone_bencao, "scale", Vector2(1.25, 1.25), 0.08); tw.tween_property(_icone_bencao, "scale", Vector2.ONE, 0.18)
	_bencao_pronta = pronta
	_icone_bencao.set_meta("frac", b.fracao()); _icone_bencao.set_meta("poder", poder)
	_icone_bencao.queue_redraw()

func _desenhar_bencao() -> void:
	var c := Vector2(28, 28); var fr: float = _icone_bencao.get_meta("frac", 1.0)
	var poder: String = _icone_bencao.get_meta("poder", "afrodite"); var cor: Color = COR_PODER.get(poder, Color.WHITE)
	var pronta: bool = fr >= 1.0
	if not _emblemas.has(poder): _emblemas[poder] = load("res://assets/portais/%s/emblema.png" % poder)
	_icone_bencao.draw_circle(c, 26, Color(0.03, 0.02, 0.02, 0.7))
	_icone_bencao.draw_circle(c, 21, Color(cor, 0.35 if pronta else 0.12))
	_icone_bencao.draw_texture_rect(_emblemas[poder], Rect2(c - Vector2(19, 19), Vector2(38, 38)), false, Color(1, 1, 1, 1.0 if pronta else 0.4))
	_icone_bencao.draw_arc(c, 24, -PI / 2, -PI / 2 + TAU * fr, 32, cor.lightened(0.3) if pronta else Color(cor, 0.9), 4.0, true)
	var f: Font = UiEstilo.fonte_titulo(800)
	var kt := Controles.tecla("magia")
	_icone_bencao.draw_string_outline(f, Vector2(37, 54), kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0))
	_icone_bencao.draw_string(f, Vector2(37, 54), kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.95, 0.8) if pronta else Color(0.7, 0.65, 0.6))

func set_contador(restantes: int, total: int) -> void:
	_contador.text = "" if total <= 0 else ("INIMIGOS  %d / %d" % [restantes, total] if restantes > 0 else "CAMINHO LIVRE  →")

## Objetivo: o texto completo aparece na 1ª vez (e fica sempre na pausa); nas vezes seguintes da sessão (reinício,
## nova tentativa) o painel mostra só a 1ª frase, mais curta.
func mostrar_objetivo(texto: String, duracao: float = 4.5) -> void:
	objetivo = texto
	var chave := "obj_" + str(texto.hash())
	var curto := texto
	if EstadoTeste.dicas_vistas.has(chave):
		var fim := texto.find(". ")
		if fim > 0: curto = texto.substr(0, fim + 1)
		duracao = minf(duracao, 2.5)
	EstadoTeste.dicas_vistas[chave] = true
	_objetivo_txt.text = curto
	var linhas: int = maxi(_objetivo_txt.get_line_count(), 1)
	_objetivo_txt.size.y = linhas * 20.0; _objetivo.size.y = 34.0 + linhas * 20.0 + 16.0
	var fim1 := texto.find(". ")
	_obj_linha.text = "▸ " + (texto.substr(0, fim1 + 1) if fim1 > 0 else texto)
	if _tw_objetivo and _tw_objetivo.is_valid(): _tw_objetivo.kill()  # objetivo novo substitui o anterior sem piscar
	var tw := create_tween(); _tw_objetivo = tw
	tw.tween_property(_obj_linha, "modulate:a", 0.0, 0.2); tw.tween_property(_objetivo, "modulate:a", 1.0, 0.35)
	tw.tween_interval(duracao); tw.tween_property(_objetivo, "modulate:a", 0.0, 0.6)
	tw.tween_property(_obj_linha, "modulate:a", 0.95, 0.5)

## Lembrete do poder carregado (só no Fácil, uma vez por sessão por poder): tecla, nome e uso.
func lembrar_poder() -> void:
	var p: String = EstadoTeste.poder_atual()
	if p == "" or p == "zeus": return
	dica("%s · %s: %s" % [Controles.tecla("magia"), EstadoTeste.NOMES_PODER[p], EstadoTeste.USO_PODER[p]], 5.0, "poder_" + p)

func mostrar_dica_controles() -> void:
	if not EstadoTeste.com_dicas(): return
	var d := Label.new(); d.text = Controles.resumo(); d.position = Vector2(0, 96); d.size = Vector2(1280, 30)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; d.add_theme_font_size_override("font_size", 19)
	$Raiz.add_child(d); $Raiz.move_child(d, _pausa.get_index())  # fica atrás da pausa e dos resultados
	var tw := create_tween(); tw.tween_interval(9.0); tw.tween_property(d, "modulate:a", 0.0, 1.2); tw.tween_callback(d.queue_free)

func configurar_chefe(nome: String, cor: Color, maxima: int) -> void:
	_barra.visible = true; _barra.get_node("Nome").text = nome.to_upper()
	_barra_fill.color = cor.lightened(0.15); _valor = 1.0; _rastro = 1.0

## Some com a barra do chefe (Zeus depois da derrota e na retomada do salão quebrado). Com `suave`, desbota em 0,6 s.
func ocultar_chefe(suave: bool = false) -> void:
	if not suave or not _barra.visible: _barra.visible = false; _barra.modulate.a = 1.0; return
	var tw := create_tween(); tw.tween_property(_barra, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): _barra.visible = false; _barra.modulate.a = 1.0)

func barra_chefe_visivel() -> bool:
	return _barra.visible

func set_vida_chefe(atual: int, maxima: int) -> void:
	_valor = float(atual) / maxf(maxima, 1)

func _process(delta: float) -> void:
	_atualizar_bencao()
	_aviso = _ha_aviso()
	_sem_aviso = 0.0 if _aviso else _sem_aviso + delta
	var alvo: float = 0.12 if _aviso else 1.0  # a dica e o objetivo recuam durante o aviso do golpe
	var d := $Raiz.get_node_or_null("Dica")
	if d: _recuar(d, 1.0 if d.has_meta("fixa") else alvo, delta)
	_recuar(_objetivo, alvo, delta)
	_recuar(_obj_linha, alvo, delta)
	if not _fila.is_empty() and _sem_aviso > 0.35:
		var item: Array = _fila.pop_front(); _mostrar_dica(item[0], item[1])
	if _barra.visible:
		_rastro = move_toward(_rastro, _valor, delta * (0.35 if _rastro - _valor < 0.2 else 0.8)) if _rastro > _valor else _valor
		_barra_fill.size.x = _barra_larg * _valor
		_barra_rastro.size.x = _barra_larg * _rastro

# ---------- pausa ----------
func _montar_pausa(raiz: Control) -> void:
	_pausa = Control.new(); _pausa.set_anchors_preset(Control.PRESET_FULL_RECT); _pausa.visible = false; raiz.add_child(_pausa)
	var escuro := ColorRect.new(); escuro.color = Color(0, 0, 0, 0.7); escuro.set_anchors_preset(Control.PRESET_FULL_RECT); _pausa.add_child(escuro)
	var p := UiEstilo.painel(); p.position = Vector2(290, 40); p.size = Vector2(700, 640); _pausa.add_child(p); _pausa_painel = p
	var t := UiEstilo.rotulo_titulo("PAUSA", 40); t.position = Vector2(0, 34); t.size = Vector2(700, 50); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(t)
	var o := Label.new(); o.name = "Objetivo"; o.position = Vector2(60, 100); o.size = Vector2(580, 50); o.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; p.add_child(o)
	var selos := HBoxContainer.new(); selos.name = "Selos"; selos.position = Vector2(110, 160); selos.size = Vector2(480, 110)
	selos.alignment = BoxContainer.ALIGNMENT_CENTER; selos.add_theme_constant_override("separation", 18); p.add_child(selos)
	for i in 5:
		var c := VBoxContainer.new(); var s := TextureRect.new(); s.texture = load("res://assets/interface/selo_%s.png" % SELOS[i])
		s.custom_minimum_size = Vector2(72, 72); s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var n := Label.new(); n.text = NOMES_SELO[i]; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; n.add_theme_font_size_override("font_size", 15)
		c.add_child(s); c.add_child(n); selos.add_child(c)
	var vol := Audio.criar_controles_volume(); vol.position = Vector2(170, 280); p.add_child(vol)
	var ctl := Label.new(); ctl.name = "Controles"; ctl.text = Controles.resumo(); ctl.position = Vector2(0, 340); ctl.size = Vector2(700, 30); ctl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctl.add_theme_font_size_override("font_size", 17); p.add_child(ctl)
	var col := VBoxContainer.new(); col.position = Vector2(200, 378); col.size = Vector2(300, 190); col.add_theme_constant_override("separation", 6); p.add_child(col)
	for d in [["Continuar", _retomar], ["Reiniciar área", _reiniciar], ["Controles", _abrir_controles], ["Voltar ao menu", func(): get_tree().paused = false; pedido_menu.emit()]]:
		var b := Button.new(); b.text = d[0]; b.custom_minimum_size = Vector2(300, 42); b.pressed.connect(d[1]); col.add_child(b)
		if d[0] == "Continuar": _btn_continuar = b
		if d[0] == "Reiniciar área": _btn_reiniciar = b

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("pausa") and not ev.is_echo() and not has_node("Raiz/TelaControles"):
		if _pausa.visible: _retomar()
		elif not bloquear_pausa and not _resultado.visible: _abrir_pausa()
		get_viewport().set_input_as_handled()

func _abrir_pausa() -> void:
	_confirmar_reinicio = false
	var p := _pausa_painel
	p.get_node("Objetivo").text = (("Objetivo: " + objetivo) if objetivo != "" else "") + ("  ·  " if objetivo != "" else "") + "Dificuldade: " + EstadoTeste.NOMES_DIFICULDADE[EstadoTeste.dificuldade]
	p.get_node("Controles").text = Controles.resumo()
	var selos := p.get_node("Selos")
	for i in 5:
		var feito: bool = EstadoTeste.fase_essencia > i
		selos.get_child(i).modulate = Color.WHITE if feito else Color(0.35, 0.35, 0.4, 0.8)
	_btn_reiniciar.text = "Reiniciar área"
	_pausa.show(); get_tree().paused = true; Audio.tocar("ui_pausa", -4.0, 0.0)
	_btn_continuar.grab_focus()

func _abrir_controles() -> void:
	var tc := Control.new(); tc.set_script(load("res://scripts/tela_controles.gd")); tc.name = "TelaControles"; $Raiz.add_child(tc)
	tc.fechou.connect(func(): _pausa_painel.get_node("Controles").text = Controles.resumo(); _btn_continuar.grab_focus())

func _retomar() -> void:
	_pausa.hide(); get_tree().paused = false

func _reiniciar() -> void:
	var b := _btn_reiniciar
	if not _confirmar_reinicio:  # confirmação (gasta uma tentativa)
		_confirmar_reinicio = true; b.text = "Confirmar? (gasta 1 tentativa)" if reinicio_gasta_tentativa else "Reiniciar sem gastar tentativa?"; return
	get_tree().paused = false; pedido_reiniciar_area.emit()

# ---------- resultado ----------
func _montar_resultado(raiz: Control) -> void:
	_resultado = Control.new(); _resultado.set_anchors_preset(Control.PRESET_FULL_RECT); _resultado.visible = false; raiz.add_child(_resultado)
	var escuro := ColorRect.new(); escuro.color = Color(0, 0, 0, 0.6); escuro.set_anchors_preset(Control.PRESET_FULL_RECT); _resultado.add_child(escuro)
	var p := UiEstilo.painel(); p.name = "Painel"; p.position = Vector2(240, 220); p.size = Vector2(800, 290); _resultado.add_child(p)
	var t := UiEstilo.rotulo_titulo("", 34); t.name = "Titulo"; t.position = Vector2(0, 40); t.size = Vector2(800, 50); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(t)
	var d := Label.new(); d.name = "Descricao"; d.position = Vector2(80, 104); d.size = Vector2(640, 70); d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; p.add_child(d)
	var b := Button.new(); b.name = "Botao"; b.position = Vector2(240, 196); b.custom_minimum_size = Vector2(320, 54); b.size = Vector2(320, 54); p.add_child(b)
	b.pressed.connect(func(): botao_resultado.emit())

func mostrar_resultado(titulo: String, descricao: String, botao: String) -> void:
	var p := _resultado.get_node("Painel")
	p.get_node("Titulo").text = titulo; p.get_node("Descricao").text = descricao; p.get_node("Botao").text = botao
	_resultado.modulate.a = 0.0; _resultado.show(); create_tween().tween_property(_resultado, "modulate:a", 1.0, 0.4)
	p.get_node("Botao").grab_focus()

## Animação da absorção: o selo surge grande no centro, gira e voa até o personagem.
func animar_selo(indice: int, alvo_tela: Vector2) -> void:
	if indice < 1 or indice > 5: return
	var s := TextureRect.new(); s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.texture = load("res://assets/interface/selo_%s.png" % SELOS[indice - 1]); s.size = Vector2(160, 160); s.pivot_offset = Vector2(80, 80)
	s.position = Vector2(560, 200); s.scale = Vector2(0.2, 0.2); s.modulate.a = 0.0; $Raiz.add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "modulate:a", 1.0, 0.3); tw.parallel().tween_property(s, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "rotation", TAU, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "position", alvo_tela - Vector2(80, 80), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(s, "scale", Vector2(0.15, 0.15), 0.6)
	tw.tween_callback(s.queue_free)
	await tw.finished
