extends Node2D
## Arquivos militares da Fortaleza de Ares (Historia_Completa.pdf, fim da Área 03): sala curta, sem inimigos, entre a
## arena em ruínas e as Margens do Estige. Dois objetos para examinar com a tecla de interagir configurada:
##  · o ESTANDARTE com a folha de bronze — o mesmo desenho do pingente que a mãe pediu;
##  · o REGISTRO sobre a mesa — a linhagem do estandarte; as cópias completas foram para a Cidade dos Condenados, no
##    reino de Hades; um caminho antigo do Submundo até o litoral.
## A escada da direita (descida ao Estige) só libera depois dos dois. O objetivo diz o que fazer mesmo para quem pula as
## falas (Esc): ele muda a cada objeto examinado.
const SALA := "res://cenas/areas/sala_arquivos.tscn"
const ESTIGE := "res://cenas/areas/area05_hades.tscn"
const C := "res://assets/cenario/ares/"
const CHAO := 600.0
const ESCADA_X := 1110.0
const MESA_ALTURA := 86.0     # do tampo aos pés, em px de tela (o herói tem ~150)
const MESA_TAMPO_PX := 267.0  # linha do tampo em arquivos_mesa_v12.png (ferramentas/cenarios/arquivos_v12_camadas.py)
var OBJETOS := {
	"estandarte": {"x": 150.0, "nome": "estandarte", "img": C + "arquivos_estandarte.png",
		"legenda": "Estandarte de uma linhagem mortal da guerra contra os Titãs.",
		"falas": [["heroi", "A folha de bronze… o mesmo desenho que ela me pediu para copiar."], ["heroi", "Quem carregava isto?"]]},
	"registro": {"x": 400.0, "nome": "registro", "img": C + "arquivos_registro.png",
		"legenda": "Linhagem do estandarte da folha: cópias completas enviadas à Cidade dos Condenados, no reino de Hades. Caminho antigo: do Submundo ao litoral.",
		"falas": [["heroi", "Os registros da família dela foram mandados para a Cidade dos Condenados."], ["heroi", "E ela? Está lá embaixo?"],
			["voz", "— Talvez os registros saibam onde procurar. Desça."]]}}
var jogador: CharacterBody2D
var hud: CanvasLayer
var dialogo: CanvasLayer
var vistos: Dictionary = {}       # testes
var _perto: String = ""
var _ocupado := false
var _saindo := false
var _parede: StaticBody2D
var _t := 0.0
var _fonte: Font

func _enter_tree() -> void:
	for a in [["mover_esquerda", [KEY_A, KEY_LEFT]], ["mover_direita", [KEY_D, KEY_RIGHT]], ["pular", [KEY_SPACE, KEY_W, KEY_UP]], ["atacar", [KEY_J]], ["interagir", [KEY_E]], ["magia", [KEY_K]]]:
		if InputMap.has_action(a[0]): continue
		InputMap.add_action(a[0])
		for k in a[1]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a[0], e)

func _ready() -> void:
	_fonte = UiEstilo.fonte_titulo(700)
	var cam := Camera2D.new(); cam.position = Vector2(640, 360); add_child(cam); cam.make_current()
	var fundo := Sprite2D.new(); fundo.centered = false; fundo.z_index = -10; add_child(fundo)
	fundo.texture = load(C + "arquivos_fundo_v12.png"); fundo.scale = Vector2(1280, 720) / fundo.texture.get_size()
	# v12 (30/11): a mesa pintada era do tamanho do herói. Agora é peça própria, na escala dele: tampo na altura da
	# cintura (MESA_ALTURA do tampo aos pés), centrada no registro e um pouco atrás da linha do chão do herói.
	var mesa := Sprite2D.new(); mesa.texture = load(C + "arquivos_mesa_v12.png"); mesa.centered = false; mesa.z_index = -9
	var k: float = MESA_ALTURA / (mesa.texture.get_height() - MESA_TAMPO_PX)
	mesa.scale = Vector2.ONE * k; mesa.modulate = Color(0.86, 0.8, 0.74)
	mesa.position = Vector2(OBJETOS.registro.x - mesa.texture.get_width() * k / 2.0, CHAO - 4.0 - mesa.texture.get_height() * k); add_child(mesa)
	var chao := StaticBody2D.new(); chao.position = Vector2(0, CHAO); chao.collision_mask = 6; add_child(chao)
	var col := CollisionShape2D.new(); var rs := RectangleShape2D.new(); rs.size = Vector2(1400, 52); col.shape = rs; col.position = Vector2(640, 26); chao.add_child(col)
	_parede_em(70.0)
	_parede = _parede_em(ESCADA_X - 30.0)   # a escada só libera depois dos dois objetos
	jogador = load("res://cenas/jogador_referencia.tscn").instantiate(); jogador.position = Vector2(270, CHAO - 54); jogador.z_index = 2; add_child(jogador)
	jogador.ponto_de_retorno = jogador.position
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); hud.name = "HUD"; add_child(hud)
	dialogo = CanvasLayer.new(); dialogo.set_script(load("res://scripts/dialogo.gd")); dialogo.name = "Dialogo"; add_child(dialogo)
	EstadoTeste.entrar_cena(SALA, "hades")
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima); hud.set_tentativas(EstadoTeste.tentativas)
	jogador.vida_alterada.connect(func(a, m): hud.set_vida(a, m))
	hud.pedido_menu.connect(func(): get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn"))
	hud.pedido_reiniciar_area.connect(func(): get_tree().reload_current_scene())
	Audio.musica("hades", 2.0); Audio.ambiente("amb_ares_brasas", -26.0)
	if EstadoTeste.entrada_pendente != "":
		EstadoTeste.entrada_pendente = ""
		hud.entrada(Color(0.85, 0.6, 0.35, 1.0), "Arquivos Militares", "O que a fortaleza guardava sobre os mortais")
	_atualizar_objetivo(7.0)

func _parede_em(x: float) -> StaticBody2D:
	var p := StaticBody2D.new(); p.position = Vector2(x, 300); var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 700); c.shape = r; p.add_child(c); add_child(p)
	return p

func objetivo_atual() -> String:
	var faltam: Array = OBJETOS.keys().filter(func(k): return not vistos.has(k))
	if faltam.size() == 2: return "Examine o estandarte, à esquerda, e o registro sobre a mesa (%s)." % Controles.tecla("interagir")
	if faltam.size() == 1: return "Falta examinar o %s (%s)." % [OBJETOS[faltam[0]].nome, Controles.tecla("interagir")]
	return "Desça pela escada à direita até as Margens do Estige: o registro da família foi para a Cidade dos Condenados."

func _atualizar_objetivo(dur: float = 6.0) -> void:
	hud.mostrar_objetivo(objetivo_atual(), dur)

func _process(d: float) -> void:
	_t += d
	_perto = ""
	if not _ocupado and is_instance_valid(jogador):
		for k in OBJETOS:
			if absf(jogador.global_position.x - OBJETOS[k].x) < 70.0: _perto = k
		if _perto != "" and Input.is_action_just_pressed("interagir"): _examinar(_perto)
		if vistos.size() == OBJETOS.size() and not _saindo and jogador.global_position.x > ESCADA_X: _sair()
	queue_redraw()

func _controle(ligado: bool) -> void:
	jogador.set_physics_process(ligado)
	if jogador.has_node("Ataque"): jogador.get_node("Ataque").set_physics_process(ligado)
	if not ligado: jogador.velocity = Vector2.ZERO
	hud.bloquear_pausa = not ligado

func _examinar(k: String) -> void:
	_ocupado = true; _controle(false)
	var o: Dictionary = OBJETOS[k]
	jogador.get_node("Visual").scale.x = signf(o.x - jogador.global_position.x) if absf(o.x - jogador.global_position.x) > 4 else 1.0
	Audio.tocar("ui_navegar", -6.0, 0.0)
	var inset := _inset(o)
	dialogo.falar(o.falas)
	await dialogo.terminou
	var tw := create_tween(); tw.tween_property(inset, "modulate:a", 0.0, 0.4); tw.tween_callback(inset.get_parent().queue_free)
	vistos[k] = true
	if vistos.size() == OBJETOS.size() and is_instance_valid(_parede):
		_parede.queue_free(); Audio.tocar("portal_abre", -8.0, 0.0)
	_atualizar_objetivo(8.0)
	_ocupado = false; _controle(true)

func _inset(o: Dictionary) -> Control:
	var c := CanvasLayer.new(); c.layer = 21; add_child(c)
	# quadro na proporção das ilustrações (4:3, 640×480): a imagem inteira aparece, sem cortar o mastro nem a barra
	var raiz := Control.new(); raiz.position = Vector2(760, 30); raiz.size = Vector2(480, 446); raiz.modulate.a = 0.0; c.add_child(raiz)
	var p := Panel.new(); p.size = raiz.size
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.08, 0.05, 0.03, 0.95); sb.border_color = Color(0.82, 0.62, 0.32); sb.set_border_width_all(3); sb.set_corner_radius_all(4)
	p.add_theme_stylebox_override("panel", sb); raiz.add_child(p)
	if ResourceLoader.exists(o.img):
		var tr := TextureRect.new(); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; tr.clip_contents = true
		tr.texture = load(o.img); tr.position = Vector2(8, 8); tr.size = Vector2(464, 348); raiz.add_child(tr)   # expand_mode antes do tamanho
	var l := Label.new(); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.clip_text = true   # quebra antes de medir: a legenda cabe no quadro
	l.custom_minimum_size = Vector2(448, 0); l.position = Vector2(16, 362); l.size = Vector2(448, 76); l.text = o.legenda
	l.add_theme_font_size_override("font_size", 16); l.add_theme_color_override("font_color", Color(0.95, 0.85, 0.65)); raiz.add_child(l)
	create_tween().tween_property(raiz, "modulate:a", 1.0, 0.5)
	return raiz

func _draw() -> void:
	var p := 0.5 + 0.5 * sin(_t * 3.0)
	for k in OBJETOS:   # brilho discreto em quem ainda não foi examinado; perto, a tecla
		if vistos.has(k): continue
		var pos := Vector2(OBJETOS[k].x, CHAO - 150.0 if k != "registro" else CHAO - 8.0 - MESA_ALTURA)   # registro: sobre o livro da mesa
		draw_circle(pos, 10.0 + 3.0 * p, Color(1.0, 0.8, 0.45, 0.35 + 0.25 * p))
		if _perto == k and not _ocupado:
			var txt := "%s · examinar" % Controles.tecla("interagir")
			draw_string(_fonte, pos + Vector2(-60, -24), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, Color(1, 0.92, 0.75))
	if vistos.size() == OBJETOS.size():   # a escada chama
		var x: float = ESCADA_X - 50.0 + 8.0 * p
		draw_colored_polygon(PackedVector2Array([Vector2(x, CHAO - 120), Vector2(x + 24, CHAO - 104), Vector2(x, CHAO - 88)]), Color(0.6, 1.0, 0.75, 0.8))

func _sair() -> void:
	_saindo = true; _controle(false)
	var c := CanvasLayer.new(); c.layer = 30; add_child(c)
	var f := ColorRect.new(); f.color = Color(0.02, 0.05, 0.04, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(f)
	var tw := create_tween(); tw.tween_property(jogador, "global_position:x", ESCADA_X + 80.0, 0.7)
	tw.parallel().tween_property(f, "color:a", 1.0, 0.7)
	tw.tween_callback(func(): EstadoTeste.cena_atual = ESTIGE; EstadoTeste.salvar(); EstadoTeste.entrada_pendente = "estige"; get_tree().change_scene_to_file(ESTIGE))
