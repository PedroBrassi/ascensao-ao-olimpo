extends Control
## Telas de história (abertura e epílogo): ilustração do cenário com zoom lento, texto que surge aos poucos,
## avançar com Espaço/J/Enter/clique, Esc pula. O epílogo tem a escolha final (o "Uma escolha" do menu).
## Fonte: Drive/_doc_base_/Historia_Completa.pdf (prólogo e desfecho), resumidos.
@export_enum("abertura", "epilogo") var modo: String = "abertura"

const C := "res://assets/cenario/"
const ABERTURA := [
	{"fundo": "brasa", "tom": Color(1, 1, 1), "texto": "Você era apenas um jovem mortal. Consertava ferramentas com sua mãe numa pequena oficina. Ela dizia que consertar exige mais paciência que quebrar."},
	{"fundo": C + "hades/area05_L1_fundo.png", "tom": Color(0.6, 0.6, 0.85), "texto": "Então vieram os sonhos: um gigante acorrentado na pedra escura e cinco luzes ao redor de um abismo. Ao acordar, algo pulsava sob o seu peito."},
	{"fundo": C + "zeus/area10_L1_ceu.png", "tom": Color(1, 1, 1), "raio": true, "texto": "Na terceira manhã, Zeus surgiu à porta e tentou arrancar de você uma força que você nem sabia carregar. O raio derrubou a casa. Sua mãe não sobreviveu."},
	{"fundo": C + "fundos/jardim_composto.jpg", "tom": Color(1, 0.92, 0.88), "texto": "Entre as ruínas, restou a folha de bronze que você fez para ela — e uma voz: cinco deuses guardam cinco essências. Absorva-as e terá poder para chegar a Zeus. O caminho começa nos jardins de Afrodite."},
]
const EPILOGO := [
	{"fundo": C + "zeus/area10_L1_ceu.png", "tom": Color(0.8, 0.75, 0.9), "texto": "A quinta essência se acendeu no seu peito. Zeus caiu — e o chão do salão se abriu sob os seus pés."},
	{"fundo": C + "hades/area05_L1_fundo.png", "tom": Color(1, 0.5, 0.4), "texto": "Lá embaixo, acorrentado, estava o gigante dos sonhos: Cronos, o Titã. Era a voz. Separadas, as essências o mantinham preso. Reunidas em você, eram a chave."},
	{"fundo": C + "hades/area05_L1_fundo.png", "tom": Color(0.85, 0.4, 0.35), "escolha": true, "texto": "As essências começaram a deixar o seu corpo. Cronos ordenou que você ficasse imóvel e prometeu um lugar na nova era. A escolha é sua."},
]
const FINAL_ROMPER := [
	{"fundo": C + "zeus/area10_L1_ceu.png", "tom": Color(1, 0.95, 0.8), "raio": true, "texto": "Você voltou o último poder conquistado contra o vínculo no próprio peito. A dor queimou o fragmento — e a voz se calou. Cronos não usaria mais as suas mãos."},
	{"fundo": C + "zeus/area09_L1_ceu.png", "tom": Color(0.9, 0.75, 0.65), "texto": "As correntes já tinham se rompido: a era dos Titãs começou. Entre as ruínas, você se ajoelhou e ajudou a levantar uma viga. Consertar exige mais paciência que quebrar."},
]
const FINAL_ENTREGAR := [
	{"fundo": C + "hades/area05_L1_fundo.png", "tom": Color(1, 0.45, 0.35), "texto": "Você ficou imóvel. As cinco essências deixaram o seu peito e as correntes se partiram. Cronos cumpriu a promessa: um lugar ao lado do trono, como servo, como seus antepassados."},
	{"fundo": C + "zeus/area09_L1_ceu.png", "tom": Color(0.55, 0.45, 0.5), "texto": "A folha de bronze escorregou da sua mão. A era dos Titãs começou, e desde então você nunca mais ouviu os próprios pensamentos sem ouvir a voz dele."},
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

func _ready() -> void:
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT); theme = UiEstilo.tema()
	var preto := ColorRect.new(); preto.color = Color.BLACK; preto.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(preto)
	_fundo = TextureRect.new(); _fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fundo.size = Vector2(1280, 720); _fundo.pivot_offset = Vector2(640, 360); add_child(_fundo)
	_tom = ColorRect.new(); _tom.set_anchors_preset(Control.PRESET_FULL_RECT); _tom.color = Color(0, 0, 0, 0.35); add_child(_tom)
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
	_escolhas.show(); _escolhas.get_child(1).grab_focus(); _dica.text = "Escolha"

func _escolher(ramo: String) -> void:
	EstadoTeste.ramo_final = ramo
	_escolhas.hide(); _dica.text = "Espaço  continuar      Esc  pular"
	paginas = paginas.slice(0, indice + 1) + (FINAL_ROMPER if ramo == "romper" else FINAL_ENTREGAR)
	paginas[indice] = paginas[indice].duplicate(); paginas[indice].erase("escolha")
	Audio.tocar("ui_confirmar"); _avancar()

func _unhandled_input(ev: InputEvent) -> void:
	if _escolhas.visible: return  # na escolha, só os botões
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
		EstadoTeste.abrir_creditos = true
		get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn")
