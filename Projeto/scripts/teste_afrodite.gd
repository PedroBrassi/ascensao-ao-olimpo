extends Node2D

@onready var inimigo = $EspinheiroEncantado
@onready var jogador = $JogadorReferencia
var mostrar_guias: bool = false

func _enter_tree() -> void:
	# Ações locais deste projeto isolado, disponíveis também nos testes sem editor.
	_configurar_acao("mover_esquerda", [KEY_A, KEY_LEFT])
	_configurar_acao("mover_direita", [KEY_D, KEY_RIGHT])
	_configurar_acao("pular", [KEY_SPACE, KEY_W, KEY_UP])
	_configurar_acao("atacar", [KEY_J])

func _ready() -> void:
	$Guias.visible = false
	inimigo.get_node("DeteccaoJogador").mostrar_area = false
	var estado = get_node("/root/EstadoTeste")
	if estado.checkpoint_ativo:
		jogador.ponto_de_retorno = estado.posicao_checkpoint
		jogador.global_position = estado.posicao_checkpoint

func _configurar_acao(nome: StringName, teclas: Array) -> void:
	if InputMap.has_action(nome):
		return
	InputMap.add_action(nome)
	for tecla in teclas:
		var evento := InputEventKey.new()
		evento.physical_keycode = tecla
		InputMap.action_add_event(nome, evento)

func _unhandled_key_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.keycode == KEY_R:
			$Encontro.reiniciar()
		elif evento.keycode == KEY_N:
			$Encontro.nova_tentativa()
		elif evento.keycode == KEY_G:
			mostrar_guias = not mostrar_guias
			$Guias.visible = mostrar_guias
			inimigo.get_node("DeteccaoJogador").mostrar_area = mostrar_guias and not inimigo.derrotado
			queue_redraw()

func _draw() -> void:
	if not mostrar_guias:
		return
	for x in [610.0, 760.0, 910.0]:
		draw_line(Vector2(x, 385), Vector2(x, 574), Color(0.95, 0.8, 0.38, 0.6), 1.0)
	draw_line(Vector2(206, 574), Vector2(1103, 574), Color(0.5, 1, 0.8, 0.7), 2.0)

func _process(_delta: float) -> void:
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
