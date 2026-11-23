extends Node2D
## Arena de chefe reutilizável: monta cenário, chão, jogador, chefe e HUD.
## Na vitória, o protagonista absorve a essência (EstadoTeste.fase_essencia = indice_essencia).
@export var fundos: Array[Texture2D] = []
@export var piso: Texture2D
@export var primeiro_plano: Texture2D
@export var chefe_config: Dictionary = {}
@export var proxima_cena: String = "res://cenas/menu_inicial.tscn"
@export var titulo: String = "Santuário de Afrodite"
## Paralaxe leve guiada pela posição do jogador (câmera fixa): um fator por fundo e outro para o primeiro plano.
## Vazio = sem paralaxe (cenário de Afrodite). Ex.: [0.0, 0.015, 0.03] e paralaxe_frente = 0.06.
@export var paralaxe: Array[float] = []
@export var paralaxe_frente: float = 0.0
@export var cor_fundo: Color = Color(0.05, 0.05, 0.07)
## Modo área de exploração: se houver inimigos comuns, não há chefe. Cada item é um Dictionary com as
## propriedades de chefe.gd + "x" (posição inicial). Derrotados todos, abre um portal à direita → proxima_cena.
@export var inimigos_config: Array = []
@export var cor_portal: Color = Color(1, 0.85, 0.5)

var jogador: CharacterBody2D
var chefe: CharacterBody2D
var barra: ProgressBar
var vida_jogador: Label
var tela: Control
var resultado: String = ""
var _brilho: float = 0.0
var _camadas: Array = []  # [Sprite2D, fator]
var _restantes: int = 0
var _portal_aberto: bool = false
var _tempo: float = 0.0
const PORTAL_X := 1060.0
const TELA := Vector2(1280, 720)

func _enter_tree() -> void:
	for a in [["mover_esquerda", [KEY_A, KEY_LEFT]], ["mover_direita", [KEY_D, KEY_RIGHT]], ["pular", [KEY_SPACE, KEY_W, KEY_UP]], ["atacar", [KEY_J]]]:
		if InputMap.has_action(a[0]): continue
		InputMap.add_action(a[0])
		for k in a[1]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a[0], e)

func _ready() -> void:
	var cen := Node2D.new(); cen.z_index = -10; add_child(cen)
	var bg := ColorRect.new(); bg.color = cor_fundo; bg.size = TELA; bg.z_index = -1; cen.add_child(bg)
	for i in fundos.size():
		var fator: float = paralaxe[i] if i < paralaxe.size() else 0.0
		cen.add_child(_camada(fundos[i], fator))
	var chao := StaticBody2D.new(); chao.position = Vector2(190, 574); chao.collision_mask = 6; add_child(chao)
	if piso:
		var v := Sprite2D.new(); v.texture = piso; v.centered = false; v.position = Vector2(0, -4)
		var esc: float = 930.0 / piso.get_width()  # o piso sempre cobre a largura da arena
		v.scale = Vector2(esc, esc); chao.add_child(v)
	var col := CollisionShape2D.new(); var rs := RectangleShape2D.new(); rs.size = Vector2(897, 52); col.shape = rs; col.position = Vector2(464.5, 26); chao.add_child(col)
	for x in [200.0, 1110.0]:  # paredes invisíveis nas bordas da arena
		var p := StaticBody2D.new(); p.position = Vector2(x, 300); var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 700); c.shape = r; p.add_child(c); add_child(p)
	jogador = load("res://cenas/jogador_referencia.tscn").instantiate()
	jogador.position = Vector2(330, 520); add_child(jogador)
	jogador.collision_mask |= 4  # na arena o chefe bloqueia a passagem
	if inimigos_config.is_empty():
		chefe = _criar_inimigo(chefe_config, 960.0)
	else:
		for cfg in inimigos_config:
			var e := _criar_inimigo(cfg, float(cfg.get("x", 900.0)))
			e.morreu.connect(_inimigo_caiu)
			if chefe == null: chefe = e  # referência para nome, cor e HUD
		_restantes = inimigos_config.size()
	if primeiro_plano:
		var pp := _camada(primeiro_plano, paralaxe_frente); pp.z_index = 10; add_child(pp)
	_montar_hud()
	if inimigos_config.is_empty():
		chefe.vida_alterada.connect(func(a, m): barra.value = a)
		chefe.morreu.connect(_vitoria)
	jogador.vida_alterada.connect(func(a, m): vida_jogador.text = "VIDA %d / %d" % [a, m])
	jogador.morreu.connect(_derrota)

func _criar_inimigo(cfg: Dictionary, x: float) -> CharacterBody2D:
	var e := CharacterBody2D.new(); e.set_script(load("res://scripts/chefe.gd"))
	for k in cfg:
		if k != "x": e.set(k, cfg[k])
	e.position = Vector2(x, 520); add_child(e)
	return e

func _inimigo_caiu() -> void:
	_restantes -= 1
	barra.value = _restantes
	if _restantes <= 0 and resultado == "":
		_portal_aberto = true
		var aviso: Label = get_node_or_null("HUD/Aviso")
		if aviso: aviso.text = "O caminho está livre →"

## Sprite que cobre a tela; com paralaxe fica um pouco maior para não mostrar a borda ao deslocar.
func _camada(tex: Texture2D, fator: float) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = tex; s.centered = true; s.position = TELA / 2
	var folga: float = 1.0 + absf(fator) * 1.4
	s.scale = Vector2(TELA.x / tex.get_width(), TELA.y / tex.get_height()) * folga
	if fator != 0.0: _camadas.append([s, fator])
	return s

func _montar_hud() -> void:
	var hud := CanvasLayer.new(); hud.name = "HUD"; add_child(hud)
	var nome := Label.new(); nome.text = titulo if not inimigos_config.is_empty() else "%s — %s" % [titulo, chefe.nome_exibicao.to_upper()]
	nome.position = Vector2(340, 18); nome.add_theme_font_size_override("font_size", 22); hud.add_child(nome)
	barra = ProgressBar.new(); barra.position = Vector2(340, 52); barra.size = Vector2(600, 18)
	barra.max_value = chefe.vida_maxima; barra.value = chefe.vida_maxima; barra.show_percentage = false
	if not inimigos_config.is_empty():
		barra.max_value = inimigos_config.size(); barra.value = inimigos_config.size()
		var aviso := Label.new(); aviso.name = "Aviso"; aviso.text = "Derrote os inimigos para seguir"
		aviso.position = Vector2(340, 74); aviso.add_theme_font_size_override("font_size", 16); hud.add_child(aviso)
	var sb := StyleBoxFlat.new(); sb.bg_color = chefe.cor_ataque if inimigos_config.is_empty() else cor_portal; barra.add_theme_stylebox_override("fill", sb)
	hud.add_child(barra)
	vida_jogador = Label.new(); vida_jogador.text = "VIDA %d / %d" % [jogador.vida_maxima, jogador.vida_maxima]
	vida_jogador.position = Vector2(24, 18); vida_jogador.add_theme_font_size_override("font_size", 20); hud.add_child(vida_jogador)
	var ajuda := Label.new(); ajuda.text = "A/D mover · Espaço pular · J atacar · fique atento ao aviso antes de cada golpe"
	ajuda.position = Vector2(24, 690); ajuda.modulate = Color(1, 1, 1, 0.7); hud.add_child(ajuda)
	tela = Control.new(); tela.visible = false; tela.set_anchors_preset(Control.PRESET_FULL_RECT); hud.add_child(tela)
	var fundo := ColorRect.new(); fundo.color = Color(0, 0, 0, 0.6); fundo.set_anchors_preset(Control.PRESET_FULL_RECT); tela.add_child(fundo)
	var t := Label.new(); t.name = "Titulo"; t.position = Vector2(340, 250); t.size = Vector2(600, 60); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.add_theme_font_size_override("font_size", 36); tela.add_child(t)
	var d := Label.new(); d.name = "Descricao"; d.position = Vector2(340, 320); d.size = Vector2(600, 80); d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tela.add_child(d)
	var b := Button.new(); b.name = "Botao"; b.position = Vector2(540, 420); b.size = Vector2(200, 44); tela.add_child(b)
	b.pressed.connect(_continuar)

func _vitoria() -> void:
	if resultado != "": return
	resultado = "vitoria"
	jogador.set_physics_process(false); jogador.velocity = Vector2.ZERO
	await get_tree().create_timer(2.2).timeout
	_brilho = 1.0
	EstadoTeste.fase_essencia = maxi(EstadoTeste.fase_essencia, chefe.indice_essencia)
	if EstadoTeste.has_method("salvar"): EstadoTeste.salvar()
	await get_tree().create_timer(1.6).timeout
	_mostrar("ESSÊNCIA DE %s ABSORVIDA" % chefe.nome_exibicao.to_upper(), "Uma nova marca percorre o corpo do mortal.", "Continuar")

func _derrota() -> void:
	if resultado != "": return
	resultado = "derrota"
	for e in get_tree().get_nodes_in_group(&"inimigos"): e.set_physics_process(false)
	if is_instance_valid(chefe): chefe.set_physics_process(false)
	await get_tree().create_timer(2.0).timeout
	_mostrar("TENTE NOVAMENTE", "Observe o aviso antes de cada golpe e ataque durante a recuperação.", "Recomeçar")

func _mostrar(titulo_tela: String, desc: String, botao: String) -> void:
	tela.get_node("Titulo").text = titulo_tela
	tela.get_node("Descricao").text = desc
	tela.get_node("Botao").text = botao
	tela.show(); tela.get_node("Botao").grab_focus()

func _continuar() -> void:
	if resultado == "vitoria":
		get_tree().change_scene_to_file(proxima_cena)
	else:
		get_tree().reload_current_scene()

func _process(delta: float) -> void:
	_tempo += delta
	if _portal_aberto:
		queue_redraw()
		if is_instance_valid(jogador) and jogador.global_position.x > PORTAL_X - 40 and resultado == "":
			resultado = "vitoria"
			if EstadoTeste.has_method("salvar"): EstadoTeste.salvar()
			get_tree().change_scene_to_file(proxima_cena)
	if is_instance_valid(jogador):
		var dx: float = jogador.global_position.x - TELA.x / 2
		for c in _camadas:
			c[0].position.x = lerpf(c[0].position.x, TELA.x / 2 - dx * c[1], 0.15)
	if _brilho > 0:
		_brilho = maxf(_brilho - delta * 0.6, 0.0)
		queue_redraw()

func _draw() -> void:
	if _portal_aberto:  # portal de luz na cor da fase
		var c := Vector2(PORTAL_X, 500); var pulso := 0.5 + 0.5 * sin(_tempo * 4.0)
		for i in 6:
			draw_arc(c, 40.0 + i * 9.0 + pulso * 6.0, -PI, PI, 48, Color(cor_portal, 0.55 - i * 0.08), 6.0, true)
		draw_rect(Rect2(c.x - 30, c.y - 70, 60, 140), Color(cor_portal, 0.25 + 0.2 * pulso))
	if _brilho > 0 and is_instance_valid(jogador):
		var c: Color = chefe.cor_ataque
		draw_circle(jogador.global_position + Vector2(0, -85), 40 + 260 * (1.0 - _brilho), Color(c, 0.45 * _brilho))
		draw_line(chefe.global_position + Vector2(0, -85), jogador.global_position + Vector2(0, -85), Color(c, _brilho), 6)
