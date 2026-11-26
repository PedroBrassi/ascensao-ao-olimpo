extends Control
## Telas de história (abertura e epílogo): ilustração do cenário com zoom lento, texto que surge aos poucos,
## avançar com Espaço/J/Enter/clique, Esc pula. O epílogo tem a escolha final (o "Uma escolha" do menu).
## Fonte: Drive/_doc_base_/Historia_Completa.pdf (prólogo e desfecho), resumidos.
@export_enum("abertura", "epilogo") var modo: String = "abertura"

const C := "res://assets/cenario/"
const H := "res://assets/historia/"  # ilustrações (Drive/07_documentos/historia_ilustracoes)
## Prólogo (Fase 1, revisão de 26/11): a oficina com a mãe e a folha de bronze, os sonhos, Zeus tentando arrancar a
## força (o desabamento mata a mãe), a folha amassada nos escombros, a VOZ (sem nome: não revela Cronos) apontando os
## espelhos de Afrodite e a tarefa concreta. Chaves extras: "inset" (detalhe em moldura), "voz" (fala da voz, outro
## estilo e sussurro), "tarefa" (cartão de objetivo).
const ABERTURA := [
	{"fundo": H + "a1_oficina.jpg", "tom": Color(1, 1, 1), "inset": H + "a1b_folha.jpg", "texto": "Você consertava ferramentas com sua mãe. Quando a raiva vinha, ela batia duas vezes na bancada e esperava. No pescoço, levava a folha de bronze que você fez para ela."},
	{"fundo": H + "a2_sonhos.jpg", "tom": Color(1, 1, 1), "texto": "Vieram os sonhos: um gigante acorrentado e cinco luzes ao redor de um abismo. Ao acordar, algo pulsava no seu peito."},
	{"fundo": H + "a3_zeus_porta.jpg", "tom": Color(1, 1, 1), "raio": true, "texto": "Zeus surgiu à porta e tentou arrancar de você aquela força. Ela reagiu, e o raio partiu as vigas. A casa caiu sobre sua mãe."},
	{"fundo": H + "a4_ruinas.jpg", "tom": Color(1, 1, 1), "inset": H + "a1b_folha.jpg", "inset_tom": Color(0.55, 0.5, 0.55), "texto": "À noite, entre as pedras, você encontrou a folha de bronze, amassada. Então uma voz falou, clara pela primeira vez."},
	{"fundo": H + "a4_ruinas.jpg", "tom": Color(0.55, 0.45, 0.65), "voz": true, "texto": "— Os espelhos de Afrodite mostram o que seus olhos não viram. E podem mostrar o caminho até Zeus."},
	{"fundo": H + "a4_ruinas.jpg", "tom": Color(0.35, 0.3, 0.4), "tarefa": true, "texto": "Procure os espelhos no Jardim de Afrodite."},
]
const EPILOGO := [
	{"fundo": H + "e1_queda.jpg", "tom": Color(1, 1, 1), "texto": "A quinta essência se acendeu no seu peito. Zeus caiu — e o chão do salão se abriu sob os seus pés."},
	{"fundo": H + "e2_cronos.jpg", "tom": Color(1, 1, 1), "texto": "Lá embaixo, acorrentado, estava o gigante dos sonhos: Cronos, o Titã. Era a voz. Separadas, as essências o mantinham preso. Reunidas em você, eram a chave."},
	{"fundo": H + "e2_cronos.jpg", "tom": Color(0.8, 0.7, 0.7), "escolha": true, "texto": "As essências começaram a deixar o seu corpo. Cronos ordenou que você ficasse imóvel e prometeu um lugar na nova era. A escolha é sua."},
]
const FINAL_ROMPER := [
	{"fundo": H + "e3_romper.jpg", "tom": Color(1, 1, 1), "raio": true, "texto": "Você voltou o último poder conquistado contra o vínculo no próprio peito. A dor queimou o fragmento — e a voz se calou. Cronos não usaria mais as suas mãos."},
	{"fundo": H + "e4_reconstruir.jpg", "tom": Color(1, 1, 1), "texto": "As correntes já tinham se rompido: a era dos Titãs começou. Entre as ruínas, você se ajoelhou e ajudou a levantar uma viga. Consertar exige mais paciência que quebrar."},
]
const FINAL_ENTREGAR := [
	{"fundo": H + "e5_entregar.jpg", "tom": Color(1, 1, 1), "texto": "Você ficou imóvel. As cinco essências deixaram o seu peito e as correntes se partiram. Cronos cumpriu a promessa: um lugar ao lado do trono, como servo, como seus antepassados."},
	{"fundo": H + "e5_entregar.jpg", "tom": Color(0.6, 0.5, 0.55), "texto": "A folha de bronze escorregou da sua mão. A era dos Titãs começou, e desde então você nunca mais ouviu os próprios pensamentos sem ouvir a voz dele."},
]

var paginas: Array = []
var indice: int = -1
var _fundo: TextureRect
var _tom: ColorRect
var _flash: ColorRect
var _texto: Label
var _dica: Label
var _escolhas: HBoxContainer
var _tw: Tween
var _saindo: bool = false
## Poder de Zeus no epílogo (o último poder roubado não tem "próxima fase"): na escolha final o Raio de Zeus pulsa
## sobre os botões; romper o vínculo = usar o raio (botão ou K) e ele cai do céu; entregar = o raio se apaga e as
## faíscas escorrem para baixo junto com as essências.
var _raio: Control
var _raio_estado := ""      # "", "pulsa", "romper", "entregar"
var _raio_t := 0.0
var _tex_zeus: Texture2D
var _inset: TextureRect      # detalhe em moldura (a folha de bronze)
var _moldura: Panel
var _tw_inset: Tween
var _rotulo_tarefa: Label

func _ready() -> void:
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT); theme = UiEstilo.tema()
	var preto := ColorRect.new(); preto.color = Color.BLACK; preto.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(preto)
	_fundo = TextureRect.new(); _fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fundo.size = Vector2(1280, 720); _fundo.pivot_offset = Vector2(640, 360); add_child(_fundo)
	_tom = ColorRect.new(); _tom.set_anchors_preset(Control.PRESET_FULL_RECT); _tom.color = Color(0, 0, 0, 0.12); add_child(_tom)
	var faixa := ColorRect.new(); faixa.color = Color(0.02, 0.015, 0.01, 0.82); faixa.position = Vector2(0, 500); faixa.size = Vector2(1280, 220); add_child(faixa)
	var linha := ColorRect.new(); linha.color = UiEstilo.OURO; linha.position = Vector2(0, 500); linha.size = Vector2(1280, 2); add_child(linha)
	_texto = Label.new(); _texto.position = Vector2(150, 530); _texto.size = Vector2(980, 130); _texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _texto.add_theme_font_size_override("font_size", 25); add_child(_texto)
	_dica = Label.new(); _dica.position = Vector2(0, 680); _dica.size = Vector2(1280, 30); _dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_font_size_override("font_size", 16); _dica.modulate = Color(1, 1, 1, 0.65); _dica.text = "Espaço  continuar      Esc  pular"; add_child(_dica)
	_escolhas = HBoxContainer.new(); _escolhas.position = Vector2(160, 410); _escolhas.size = Vector2(960, 64); _escolhas.alignment = BoxContainer.ALIGNMENT_CENTER
	_escolhas.add_theme_constant_override("separation", 40); _escolhas.hide(); add_child(_escolhas)
	for d in [["Entregar as essências", "entregar"], ["Romper o vínculo", "romper"]]:
		var b := Button.new(); b.text = d[0]; b.custom_minimum_size = Vector2(400, 60); b.pressed.connect(_escolher.bind(d[1])); _escolhas.add_child(b)
	_moldura = UiEstilo.painel(true); _moldura.position = Vector2(856, 40); _moldura.size = Vector2(380, 230); _moldura.modulate.a = 0.0; _moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_moldura)
	_inset = TextureRect.new(); _inset.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _inset.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_inset.position = Vector2(16, 14); _inset.size = Vector2(348, 202); _moldura.add_child(_inset)
	_rotulo_tarefa = UiEstilo.rotulo_titulo("OBJETIVO", 22); _rotulo_tarefa.position = Vector2(0, 470); _rotulo_tarefa.size = Vector2(1280, 30)
	_rotulo_tarefa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _rotulo_tarefa.hide(); add_child(_rotulo_tarefa)
	_raio = Control.new(); _raio.set_anchors_preset(Control.PRESET_FULL_RECT); _raio.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_raio)
	_raio.draw.connect(_desenhar_raio); _tex_zeus = load("res://assets/portais/zeus/emblema.png")
	_flash = ColorRect.new(); _flash.set_anchors_preset(Control.PRESET_FULL_RECT); _flash.color = Color(1, 1, 0.9, 0); _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_flash)
	Audio.ligar_botoes(self)
	paginas = ABERTURA.duplicate() if modo == "abertura" else EPILOGO.duplicate()
	Audio.musica("menu" if modo == "abertura" else "encerramento")
	_avancar()

func _avancar() -> void:
	if _saindo: return
	if _texto.visible_ratio < 1.0:  # primeiro toque completa o texto
		if _tw: _tw.kill()
		_texto.visible_ratio = 1.0; _mostrar_escolha(); return
	if indice >= 0 and paginas[indice].get("escolha", false): return  # espera a escolha
	indice += 1
	if indice >= paginas.size(): _terminar(); return
	var p: Dictionary = paginas[indice]
	var nova: Texture2D = _brasa() if p.fundo == "brasa" else load(p.fundo)
	var t := create_tween()
	if _fundo.texture != nova:
		t.tween_property(_fundo, "modulate:a", 0.0, 0.35 if indice > 0 else 0.0)
		t.tween_callback(func(): _fundo.texture = nova; _fundo.scale = Vector2.ONE)
		t.tween_property(_fundo, "modulate", Color(p.tom, 1.0), 0.6)
	else:
		t.tween_property(_fundo, "modulate", Color(p.tom, 1.0), 0.6)
	var z := create_tween(); z.tween_property(_fundo, "scale", Vector2(1.08, 1.08), 14.0).set_trans(Tween.TRANS_SINE)
	if p.get("raio", false):
		var f := create_tween(); f.tween_interval(0.7); f.tween_property(_flash, "color:a", 0.9, 0.05); f.tween_property(_flash, "color:a", 0.0, 0.5)
		f.tween_callback(func(): Audio.tocar("raio_queda", -4.0))
	if has_node("Fagulhas"): get_node("Fagulhas").emitting = p.fundo == "brasa"
	# detalhe em moldura (folha de bronze): entra devagar depois do fundo
	if _tw_inset and _tw_inset.is_valid(): _tw_inset.kill()  # avançar rápido não deixa a moldura da página anterior aparecer
	if p.has("inset"):
		_inset.texture = load(p.inset); _inset.modulate = p.get("inset_tom", Color.WHITE)
		_tw_inset = create_tween(); _tw_inset.tween_interval(0.9); _tw_inset.tween_property(_moldura, "modulate:a", 1.0, 0.6)
	else: _moldura.modulate.a = 0.0
	# a voz: violeta, em itálico (outra fonte não; cor e sussurro marcam quem fala), sem nome
	_texto.add_theme_color_override("font_color", Color(0.82, 0.7, 1.0) if p.get("voz", false) else (UiEstilo.OURO if p.get("tarefa", false) else Color(1, 0.96, 0.88)))
	_texto.add_theme_font_size_override("font_size", 30 if p.get("tarefa", false) else 25)
	if p.get("tarefa", false): _texto.add_theme_font_override("font", UiEstilo.fonte_titulo(700))
	else: _texto.remove_theme_font_override("font")
	_rotulo_tarefa.visible = p.get("tarefa", false)
	if p.get("voz", false): Audio.tocar("correntes_afundar", -14.0, 0.0); Audio.tocar("raio_dissipar", -18.0, 0.0)
	if p.get("tarefa", false): Audio.tocar("checkpoint", -6.0, 0.0); EstadoTeste.dicas_vistas["tarefa_prologo"] = true
	_texto.text = p.texto; _texto.visible_ratio = 0.0; _escolhas.hide()
	_tw = create_tween(); _tw.tween_property(_texto, "visible_ratio", 1.0, p.texto.length() / 55.0); _tw.tween_callback(_mostrar_escolha)

## Oficina destruída (sem ilustração): brilho de brasa e fagulhas subindo.
var _tex_brasa: Texture2D
func _brasa() -> Texture2D:
	if _tex_brasa == null:
		var g := Gradient.new(); g.colors = PackedColorArray([Color(0.55, 0.24, 0.08), Color(0.18, 0.07, 0.03), Color(0.02, 0.01, 0.01)]); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.85); t.fill_to = Vector2(1.1, 0.0)
		t.width = 640; t.height = 360; _tex_brasa = t
		var p := CPUParticles2D.new(); p.position = Vector2(640, 520); p.amount = 70; p.lifetime = 5.0; p.preprocess = 4.0
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; p.emission_rect_extents = Vector2(560, 10)
		p.direction = Vector2(0, -1); p.spread = 25; p.gravity = Vector2(0, -12); p.initial_velocity_min = 25; p.initial_velocity_max = 70
		p.scale_amount_min = 1.5; p.scale_amount_max = 3.5; p.color = Color(1, 0.6, 0.25, 0.9); p.name = "Fagulhas"
		add_child(p); move_child(p, _tom.get_index() + 1)
	return _tex_brasa

func _mostrar_escolha() -> void:
	if indice < 0 or not paginas[indice].get("escolha", false) or _escolhas.visible: return
	_escolhas.show(); _escolhas.get_child(1).grab_focus(); _dica.text = "Escolha  ·  %s  usar o Raio de Zeus (romper)" % Controles.tecla("magia")
	(_escolhas.get_child(1) as Button).text = "Romper com o Raio de Zeus"
	_raio_estado = "pulsa"; _raio_t = 0.0; Audio.tocar("raio_carga", -10.0)

func _escolher(ramo: String) -> void:
	EstadoTeste.ramo_final = ramo
	_raio_estado = ramo; _raio_t = 0.0
	if ramo == "romper": Audio.tocar("raio_queda", -2.0); Efeitos.tremer(10.0, 0.4)
	else: Audio.tocar("raio_dissipar", -4.0)
	_escolhas.hide(); _dica.text = "Espaço  continuar      Esc  pular"
	paginas = paginas.slice(0, indice + 1) + (FINAL_ROMPER if ramo == "romper" else FINAL_ENTREGAR)
	paginas[indice] = paginas[indice].duplicate(); paginas[indice].erase("escolha")
	Audio.tocar("ui_confirmar"); _avancar()

func _process(delta: float) -> void:
	if _raio_estado == "": return
	_raio_t += delta
	if _raio_estado != "pulsa" and _raio_t > 1.6: _raio_estado = ""
	_raio.queue_redraw()

func _desenhar_raio() -> void:
	if _raio_estado == "": return
	var c := Vector2(640, 330); var t := _raio_t
	var d: float = 92.0; var a: float = 1.0; var desce: float = 0.0
	if _raio_estado == "pulsa": d = 88.0 + 6.0 * sin(t * 6.0); a = minf(0.5 + t * 2.5, 1.0)
	elif _raio_estado == "romper": a = clampf(1.0 - (t - 0.35) * 2.0, 0.0, 1.0); d = 92.0 + 120.0 * clampf(t * 3.0, 0.0, 1.0)
	else: a = clampf(1.0 - t * 0.9, 0.0, 1.0); desce = 60.0 * t
	var cor_e := Color(1, 1, 1, a) if _raio_estado != "entregar" else Color(0.6, 0.6, 0.65, a)
	_raio.draw_circle(c + Vector2(0, desce), d * 0.62, Color(1.0, 0.92, 0.6, 0.18 * a))
	_raio.draw_texture_rect(_tex_zeus, Rect2(c + Vector2(0, desce) - Vector2(d, d) / 2.0, Vector2(d, d)), false, cor_e)
	if _raio_estado == "pulsa" or _raio_estado == "romper":  # arcos elétricos em volta do emblema
		for i in 5:
			var ang: float = TAU * randf(); var r0: float = d * 0.45; var r1: float = d * (0.7 + 0.4 * randf())
			var pts := PackedVector2Array([c + Vector2.from_angle(ang) * r0])
			for k in 4: pts.append(c + Vector2.from_angle(ang + randf_range(-0.3, 0.3)) * lerpf(r0, r1, (k + 1) / 4.0))
			_raio.draw_polyline(pts, Color(0.8, 0.92, 1.0, 0.8 * a), 2.0, true)
	if _raio_estado == "romper" and t < 0.45:  # o raio cai do céu sobre o emblema (o golpe contra o vínculo)
		var pts := PackedVector2Array([Vector2(c.x + randf_range(-40, 40), 0)])
		for k in 9: pts.append(Vector2(c.x + randf_range(-36, 36), lerpf(0.0, c.y, (k + 1) / 9.0)))
		_raio.draw_polyline(pts, Color(0.75, 0.88, 1.0, 0.6), 14.0, true); _raio.draw_polyline(pts, Color(1, 1, 1, 1), 4.0, true)
	if _raio_estado == "entregar":  # faíscas escorrendo para baixo, apagando
		for i in 14:
			var f: float = fmod(i * 0.137 + t * 0.6, 1.0)
			_raio.draw_circle(c + Vector2(sin(i * 2.3) * 50.0, 30.0 + f * 160.0 + desce), 2.2, Color(1.0, 0.9, 0.55, a * (1.0 - f)))

func _unhandled_input(ev: InputEvent) -> void:
	if _escolhas.visible:  # na escolha, só os botões (e K = usar o Raio de Zeus: romper)
		if ev.is_action_pressed("magia"): _escolher("romper"); accept_event()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE: _pular(); accept_event()
		elif ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_J]: _avancar(); accept_event()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_avancar()

func _pular() -> void:
	if modo == "epilogo" and EstadoTeste.ramo_final == "":
		# no epílogo, Esc leva direto à escolha (a decisão não é pulada)
		var i := -1
		for k in paginas.size(): if paginas[k].get("escolha", false): i = k
		if i >= 0 and indice < i:
			if _tw: _tw.kill()
			indice = i - 1; _texto.visible_ratio = 1.0; _avancar(); return
	_terminar()

func _terminar() -> void:
	if _saindo: return
	_saindo = true
	var t := create_tween(); t.tween_property(self, "modulate", Color.BLACK, 0.6); await t.finished
	if modo == "abertura":
		get_tree().change_scene_to_file("res://cenas/teste_afrodite.tscn")
	else:
		get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn")
