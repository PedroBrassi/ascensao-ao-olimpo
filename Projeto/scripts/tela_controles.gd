extends Control
## Tela "Controles" (menu e pausa): lista as ações; clique em uma tecla e aperte a nova. Se a tecla já era de
## outra ação, as duas trocam. "Restaurar padrão" volta às teclas originais. Tudo é salvo em user://opcoes.cfg.
signal fechou
var _botoes := {}
var _esperando: String = ""
var _aviso: Label
var _voltar: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT); theme = UiEstilo.tema(); mouse_filter = Control.MOUSE_FILTER_STOP
	var escuro := ColorRect.new(); escuro.color = Color(0, 0, 0, 0.75); escuro.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(escuro)
	var p := UiEstilo.painel(); p.position = Vector2(240, 30); p.size = Vector2(800, 660); add_child(p)
	var t := UiEstilo.rotulo_titulo("CONTROLES", 36); t.position = Vector2(0, 34); t.size = Vector2(800, 44); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(t)
	var sub := Label.new(); sub.text = "Clique na tecla de uma ação e aperte a nova tecla."; sub.position = Vector2(0, 82); sub.size = Vector2(800, 26)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sub.add_theme_font_size_override("font_size", 17); p.add_child(sub)
	var y := 120.0
	for a in Controles.ACOES:
		var l := Label.new(); l.text = a[1]; l.position = Vector2(90, y + 8); l.size = Vector2(330, 34); l.add_theme_font_size_override("font_size", 20); p.add_child(l)
		var b := Button.new(); b.position = Vector2(440, y); b.size = Vector2(270, 50); b.custom_minimum_size = Vector2(270, 50)
		b.pressed.connect(_escolher.bind(a[0])); p.add_child(b); _botoes[a[0]] = b
		y += 58.0
	_aviso = Label.new(); _aviso.position = Vector2(40, y + 2); _aviso.size = Vector2(720, 26); _aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 17); _aviso.add_theme_color_override("font_color", UiEstilo.OURO); p.add_child(_aviso)
	var r := Button.new(); r.text = "Restaurar padrão"; r.position = Vector2(90, 580); r.size = Vector2(300, 52); r.pressed.connect(_restaurar); p.add_child(r)
	_voltar = Button.new(); _voltar.text = "Voltar"; _voltar.position = Vector2(410, 580); _voltar.size = Vector2(300, 52); _voltar.pressed.connect(_fechar); p.add_child(_voltar)
	Audio.ligar_botoes(self)
	_atualizar()
	_voltar.grab_focus()

func _atualizar() -> void:
	for a in Controles.ACOES:
		_botoes[a[0]].text = "Nova tecla…" if _esperando == a[0] else Controles.tecla(a[0], true)

func _escolher(acao: String) -> void:
	_esperando = acao; _aviso.text = "Aperte a nova tecla para \"%s\"." % Controles.ACOES.filter(func(x): return x[0] == acao)[0][1]
	_atualizar()

func _input(ev: InputEvent) -> void:
	if not visible: return
	if _esperando != "" and ev is InputEventKey and ev.pressed and not ev.echo:
		var codigo: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		var acao := _esperando; _esperando = ""
		var trocou := Controles.definir(acao, codigo)
		_aviso.text = ("Tecla %s definida. \"%s\" ficou com a tecla antiga." % [Controles.nome_tecla(codigo), trocou]) if trocou != "" else "Tecla %s definida." % Controles.nome_tecla(codigo)
		Audio.tocar("ui_confirmar", -4.0, 0.0)
		_atualizar(); get_viewport().set_input_as_handled(); return
	if _esperando == "" and ev.is_action_pressed("pausa"):
		_fechar(); get_viewport().set_input_as_handled()

func _restaurar() -> void:
	Controles.restaurar_padrao(); _esperando = ""; _aviso.text = "Teclas padrão restauradas."; _atualizar()

func _fechar() -> void:
	fechou.emit(); queue_free()
