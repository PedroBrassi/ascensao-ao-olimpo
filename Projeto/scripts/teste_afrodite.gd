extends Node2D

@onready var inimigo = $EspinheiroEncantado
@onready var jogador = $JogadorReferencia
var mostrar_guias: bool = false
var hud: CanvasLayer
var _contou_derrota: bool = false

func _enter_tree() -> void:
	# Ações locais deste projeto isolado, disponíveis também nos testes sem editor.
	_configurar_acao("mover_esquerda", [KEY_A, KEY_LEFT])
	_configurar_acao("mover_direita", [KEY_D, KEY_RIGHT])
	_configurar_acao("pular", [KEY_SPACE, KEY_W, KEY_UP])
	_configurar_acao("atacar", [KEY_J])

func _ready() -> void:
	$Guias.visible = false
	# HUD do jogo (o painel antigo vira depuração: tecla G)
	$HUD/Painel.visible = false
	if has_node("Pausa"): $Pausa.queue_free()
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); add_child(hud)
	EstadoTeste.entrar_cena(scene_file_path, "jardim")  # "Continuar" volta aqui; o santuário começa com 3 tentativas
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima); hud.set_tentativas_livres()
	hud.set_contador(0 if inimigo.derrotado else 1, 1)
	hud.mostrar_objetivo("Derrote o Espinheiro e siga até o portal à direita.", 6.0)
	if not EstadoTeste.dica_mostrada:
		EstadoTeste.dica_mostrada = true; hud.mostrar_dica_controles()
	jogador.vida_alterada.connect(func(a, m): hud.set_vida(a, m))
	hud.pedido_reiniciar_area.connect(func(): $Encontro.reiniciar())
	hud.pedido_menu.connect(func(): $Encontro.voltar_menu())
	var cam := Camera2D.new(); cam.position = Vector2(640, 360); add_child(cam); cam.make_current()
	_estilizar_resultado()
	Audio.musica("afrodite"); Audio.ligar_botoes($HUD/Resultado)
	inimigo.get_node("DeteccaoJogador").mostrar_area = false
	var estado = get_node("/root/EstadoTeste")
	if estado.checkpoint_ativo:
		jogador.ponto_de_retorno = estado.posicao_checkpoint
		jogador.global_position = estado.posicao_checkpoint

func _estilizar_resultado() -> void:
	var t: Control = $HUD/Resultado
	t.theme = UiEstilo.tema()
	var sb := StyleBoxTexture.new(); sb.texture = load("res://assets/interface/painel.png")
	sb.texture_margin_left = 48; sb.texture_margin_right = 48; sb.texture_margin_top = 44; sb.texture_margin_bottom = 44
	t.get_node("Caixa").add_theme_stylebox_override("panel", sb)
	t.get_node("Titulo").add_theme_font_override("font", UiEstilo.fonte_titulo(700))
	t.get_node("Titulo").add_theme_color_override("font_color", UiEstilo.OURO)

func _configurar_acao(nome: StringName, teclas: Array) -> void:
	if InputMap.has_action(nome):
		return
	InputMap.add_action(nome)
	for tecla in teclas:
		var evento := InputEventKey.new()
		evento.physical_keycode = tecla
		InputMap.action_add_event(nome, evento)

func _unhandled_key_input(evento: InputEvent) -> void:
	if not EstadoTeste.modo_dev(): return  # R, N e G são atalhos de desenvolvimento (só no editor)
	if evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.keycode == KEY_R:
			$Encontro.reiniciar()
		elif evento.keycode == KEY_N:
			$Encontro.nova_tentativa()
		elif evento.keycode == KEY_G:
			mostrar_guias = not mostrar_guias
			$Guias.visible = mostrar_guias
			$HUD/Painel.visible = mostrar_guias  # painel de depuração
			inimigo.get_node("DeteccaoJogador").mostrar_area = mostrar_guias and not inimigo.derrotado
			queue_redraw()

func _draw() -> void:
	if not mostrar_guias:
		return
	for x in [610.0, 760.0, 910.0]:
		draw_line(Vector2(x, 385), Vector2(x, 574), Color(0.95, 0.8, 0.38, 0.6), 1.0)
	draw_line(Vector2(206, 574), Vector2(1103, 574), Color(0.5, 1, 0.8, 0.7), 2.0)

func _process(_delta: float) -> void:
	if hud and inimigo.derrotado and not _contou_derrota:
		_contou_derrota = true; hud.set_contador(0, 1)
		hud.mostrar_objetivo("O caminho está livre: alcance o portal à direita.", 3.5)
	if hud: hud.bloquear_pausa = $Encontro.resultado != ""
	var sensor = inimigo.get_node("DeteccaoJogador")
	var estado: String = "PATRULHA"
	if inimigo.em_alerta:
		estado = "PERSEGUINDO" if inimigo.perseguindo else ("LIMITE SEGURO" if inimigo.limite_seguro else "OBSERVANDO DE PERTO")
	var combate = inimigo.get_node("Combate")
	if combate.ocupado:
		estado = combate.nome_estado()
	if inimigo.derrotado:
		estado = "ESPINHEIRO DERROTADO — SAÍDA LIBERADA"
	elif inimigo.atordoamento > 0:
		estado = "ESPINHEIRO ATINGIDO"
	$HUD/Painel/VidaInimigo.text = "ESPINHEIRO %d / %d" % [inimigo.vida, inimigo.vida_maxima]
	$HUD/Painel/BarraInimigo.max_value = inimigo.vida_maxima
	$HUD/Painel/BarraInimigo.value = inimigo.vida
	var movimento: String = "walk" if inimigo.sprite.animation == &"walk" else "idle"
	$HUD/Painel/Estado.text = "%s  |  %s  |  Deslocamento: %+.1f px" % [estado, movimento, inimigo.global_position.x - inimigo.origem_x]

	if not is_instance_valid(jogador):
		$HUD/Painel/Vida.text = "Jogador indisponível · R para reiniciar"
		$HUD/Painel/BarraVida.value = 0
		return
	$HUD/Painel/BarraVida.max_value = jogador.vida_maxima
	$HUD/Painel/BarraVida.value = jogador.vida
	$HUD/Painel/Vida.text = "DERROTA — pressione R para tentar novamente" if jogador.derrotado else "VIDA %d / %d%s" % [jogador.vida, jogador.vida_maxima, " · proteção temporária" if jogador.invulneravel() else ""]

	if get_node("/root/EstadoTeste").checkpoint_ativo and not jogador.derrotado:
		$HUD/Painel/Vida.text += " · checkpoint ativo"

	$HUD/Painel/Salvamento.text = get_node("/root/EstadoTeste").mensagem
