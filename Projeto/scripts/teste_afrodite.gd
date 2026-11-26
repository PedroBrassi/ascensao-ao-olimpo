extends Node2D

@onready var inimigo = $EspinheiroEncantado
@onready var jogador = $JogadorReferencia
var mostrar_guias: bool = false
var hud: CanvasLayer
var _contou_derrota: bool = false
var espelho: Node2D
var _fase_combate: int = 0
var _vida_espinheiro: int = 0
var _vida_jogador: int = 0
var _apanhou_no_golpe: bool = false
const INICIO_JOGADOR := Vector2(230, 510)
const POS_ESPELHO := Vector2(345, 574)
## Tutorial da Fase 1 (revisão de 26/11): uma ação por vez, no lugar em que ela é usada.
##   entrada: objetivo da história (achar o espelho) → mover (some quando anda) → espelho (girar junto ao objeto;
##   o disco do portal pulsa "LEVE A LUZ ATÉ AQUI"; 2 giros sem acertar = dica) → confirmação (luz, som, mensagem,
##   placa "FALTA: VENCER O ESPINHEIRO") → pular a coluna caída (antes do perigo) → combate (aviso, guarda aberta,
##   dica do erro) → saída (placa "SANTUÁRIO DE AFRODITE →" e objetivo ligando à busca por respostas).
const COLUNA := Vector2(535, 574)       # coluna de mármore caída: o pulo é ensinado aqui, antes do Espinheiro
const CAMADA_COLUNA := 32               # só o herói colide (o Espinheiro passa por ela)
var _giros := 0; var _estado_espelho := -1; var _perto_espelho := false; var _portal_avisado := false; var _andou := false

func _enter_tree() -> void:
	# Ações locais deste projeto isolado, disponíveis também nos testes sem editor.
	_configurar_acao("mover_esquerda", [KEY_A, KEY_LEFT])
	_configurar_acao("mover_direita", [KEY_D, KEY_RIGHT])
	_configurar_acao("pular", [KEY_SPACE, KEY_W, KEY_UP])
	_configurar_acao("atacar", [KEY_J])
	_configurar_acao("interagir", [KEY_E])

func _ready() -> void:
	$Guias.visible = false
	# HUD do jogo (o painel antigo vira depuração: tecla G)
	$HUD/Painel.visible = false
	if has_node("Pausa"): $Pausa.queue_free()
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); add_child(hud)
	EstadoTeste.entrar_cena(scene_file_path, "jardim")  # "Continuar" volta aqui; o santuário começa com 3 tentativas
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima); hud.set_tentativas_livres()
	hud.set_contador(0 if inimigo.derrotado else 1, 1)
	# Puzzle do espelho (antes do santuário): a luz precisa acender o disco sobre o portal
	espelho = Node2D.new(); espelho.set_script(load("res://scripts/espelho_luz.gd")); espelho.position = POS_ESPELHO
	espelho.receptor = $Portal.global_position + $Portal/Visual.encaixe(); add_child(espelho)
	_montar_cenario()
	if EstadoTeste.espelho_resolvido: espelho.ja_resolvido(); _portal_parcial.call_deferred(false)
	espelho.ativado.connect(_espelho_ativado)
	$Portal/Legenda.offset_top = -268.0; $Portal/Legenda.offset_bottom = -244.0; $Portal/Legenda.offset_left = -150.0; $Portal/Legenda.offset_right = 110.0  # recuado para a esquerda: a coluna da frente cobre a borda direita
	jogador.global_position = INICIO_JOGADOR; jogador.ponto_de_retorno = INICIO_JOGADOR
	_vida_espinheiro = inimigo.vida; _vida_jogador = jogador.vida
	_montar_coluna()
	$Portal/Legenda.text = "FECHADO: ACENDA O DISCO"
	# objetivo da história ao entrar (aparece também para quem pulou o prólogo)
	if espelho.resolvido: _atualizar_objetivo(7.0)
	else: hud.mostrar_objetivo("Encontre o espelho de Afrodite: ele pode mostrar o que aconteceu e o caminho até Zeus.", 7.0)
	hud.dica("%s / %s · mover" % [Controles.tecla("mover_esquerda"), Controles.tecla("mover_direita")], 30.0, "mover")  # some quando o herói anda; a lista completa fica na pausa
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

## Travessia: o herói caminha para dentro do redemoinho, encolhe e some; a luz rosa toma a tela e leva ao Santuário.
func atravessar_portal(depois: Callable) -> void:
	hud.bloquear_pausa = true
	var v: Node2D = jogador.get_node("Visual"); var alvo: Vector2 = $Portal.global_position
	jogador.process_mode = Node.PROCESS_MODE_DISABLED
	Audio.tocar("portal_abre", 0.0)
	var c := CanvasLayer.new(); c.layer = 30; add_child(c)
	var f := ColorRect.new(); f.color = Color(1, 0.86, 0.93, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(f)
	var tw := create_tween().set_parallel()
	tw.tween_property(jogador, "global_position:x", alvo.x, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(v, "scale", v.scale * 0.25, 0.7).set_delay(0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(v, "modulate", Color(2.0, 1.6, 1.9, 0.0), 0.7).set_delay(0.2)
	tw.tween_method(func(k: float): Efeitos.faiscas(alvo + Vector2(0, -100), Color(1, 0.75, 0.88), 6), 0.0, 1.0, 0.6).set_delay(0.3)
	tw.tween_property(f, "color:a", 1.0, 0.6).set_delay(0.55)
	tw.chain().tween_property(f, "color", Color(1, 0.8, 0.55, 1.0), 0.35)  # o rosa vira o dourado do fim de tarde do Santuário
	tw.chain().tween_callback(depois)

## Vida e luz do Jardim: fachos de sol, poeira, pétalas, halos atrás do que é interativo e folhagem ao vento.
func _montar_cenario() -> void:
	var amb := Node2D.new(); amb.set_script(load("res://scripts/ambiente_jardim.gd"))
	amb.destaques = [[POS_ESPELHO + Vector2(0, -80), 80.0, Color(1, 0.95, 0.75, 0.5)], [$Portal.global_position + Vector2(0, -105), 120.0, Color(1, 0.85, 0.92, 0.5)]]
	add_child(amb)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/balanco_folhagem.gdshader"); $PrimeiroPlano.material = m
	$PrimeiroPlano.modulate = Color(0.86, 0.84, 0.86)
	var ceu := ShaderMaterial.new(); ceu.shader = load("res://shaders/ceu_vivo.gdshader"); ceu.set_shader_parameter("mar_y", 0.575); $Cenario/CeuMar.material = ceu
	var cas := ShaderMaterial.new(); cas.shader = cas_shader(); cas.set_shader_parameter("deriva", 0.0); cas.set_shader_parameter("cascata", Vector4(0.205, 0.55, 0.24, 0.66)); $Cenario/Jardins.material = cas  # o mais próximo fica um pouco mais escuro: contraluz, profundidade
	# vinheta quente nas bordas (abaixo da folhagem da frente): o olhar vai para o centro do palco
	var g := Gradient.new(); g.colors = PackedColorArray([Color(0.25, 0.12, 0.1, 0.0), Color(0.25, 0.12, 0.1, 0.0), Color(0.22, 0.1, 0.08, 0.32)]); g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.45); t.fill_to = Vector2(1.05, 0.45); t.width = 256; t.height = 144
	var vin := Sprite2D.new(); vin.texture = t; vin.centered = false; vin.scale = Vector2(5, 5); vin.z_index = 9; add_child(vin)

## Coluna de mármore caída com rosas: obstáculo baixo (~40 px) entre o espelho e o Espinheiro, só para o herói.
func _montar_coluna() -> void:
	var corpo := StaticBody2D.new(); corpo.name = "Coluna"; corpo.position = COLUNA; corpo.collision_layer = CAMADA_COLUNA; corpo.collision_mask = 0; add_child(corpo)
	var s := Sprite2D.new(); s.texture = load("res://assets/cenario/afrodite/coluna_caida.png"); var esc: float = 150.0 / s.texture.get_width()
	s.scale = Vector2.ONE * esc; s.position = Vector2(0, -s.texture.get_height() * esc / 2.0 + 6.0); corpo.add_child(s)
	var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(112, 40); c.shape = r; c.position = Vector2(0, -20); corpo.add_child(c)
	move_child(corpo, jogador.get_index())  # atrás do herói
	jogador.collision_mask |= CAMADA_COLUNA

## Ensino passo a passo (mover, espelho, pular, saída): cada dica no momento e no lugar da ação.
func _tutorial_exploracao() -> void:
	if not is_instance_valid(jogador) or jogador.derrotado: return
	var x: float = jogador.global_position.x
	if not _andou and absf(x - INICIO_JOGADOR.x) > 40.0:
		_andou = true; hud.esconder_dica()
	# espelho: ao chegar perto, o objetivo vira a instrução da ação
	if not espelho.resolvido and not _perto_espelho and absf(x - POS_ESPELHO.x) < 110.0:
		_perto_espelho = true; _atualizar_objetivo(6.0)
	# giros: a cada giro errado conta; no 2º, a dica explica como ler o feixe
	if espelho.estado != _estado_espelho:
		if _estado_espelho >= 0 and not espelho.resolvido and not espelho._trajeto(espelho.ANGULOS[espelho.estado])[1]:
			_giros += 1
			if _giros >= 2: hud.dica("Veja onde a luz bate e continue girando até ela tocar o disco do portal.", 4.5, "espelho_errado")
		_estado_espelho = espelho.estado
	# pular: a coluna caída antes do perigo
	if x > COLUNA.x - 150.0 and x < COLUNA.x - 40.0 and jogador.is_on_floor():
		hud.dica("%s · pular a coluna" % Controles.tecla("pular"), 5.0, "pular")
	# saída: quando o portal libera, diz para onde ele leva
	if $Encontro.portal_aberto and not _portal_avisado:
		_portal_avisado = true
		$Portal/Legenda.text = "SANTUÁRIO DE AFRODITE  →"
		hud.dica("O portal leva ao Santuário de Afrodite.", 4.0)
		_atualizar_objetivo(7.0)

func cas_shader() -> Shader: return load("res://shaders/ceu_vivo.gdshader")

func _atualizar_objetivo(dur: float = 5.0) -> void:
	if not espelho.resolvido:
		hud.mostrar_objetivo("Gire o espelho (%s) até a luz tocar o disco sobre o portal." % Controles.tecla("interagir"), dur)
	elif not inimigo.derrotado:
		hud.mostrar_objetivo("O portal despertou. Vença o Espinheiro que guarda a passagem: observe o aviso, desvie e contra-ataque.", dur)
	else:
		hud.mostrar_objetivo("Entre no portal: ele leva ao Santuário de Afrodite, onde estão os espelhos que viram aquela noite.", dur)

func _espelho_ativado() -> void:
	EstadoTeste.espelho_resolvido = true; EstadoTeste.salvar()
	hud.dica("A luz despertou o portal!  Ainda falta vencer o guardião.", 4.0)
	_portal_parcial(true)
	_atualizar_objetivo(6.0)

## Disco aceso: o portal desperta pela metade (brilho rosado) e a legenda diz o que ainda falta.
func _portal_parcial(animar: bool) -> void:
	if inimigo.derrotado: return
	$Portal/Visual.definir_estado(1, animar)
	$Portal/Legenda.text = "FALTA: VENCER O ESPINHEIRO"

## Tutorial do ciclo de combate com o Espinheiro: observar o aviso → evitar → contra-atacar.
func _tutorial_combate() -> void:
	if inimigo.derrotado or not is_instance_valid(jogador): return
	var combate = inimigo.get_node("Combate")
	if inimigo.em_alerta: hud.dica("O Espinheiro te viu. Observe antes de atacar.", 3.0, "alerta")
	var f: int = combate.fase
	if f != _fase_combate:
		match f:
			1: hud.dica("Chão LARANJA = golpe chegando!  Pule (%s) ou recue." % Controles.tecla("pular"), 3.5, "aviso")
			2: _apanhou_no_golpe = false
			3:
				if _apanhou_no_golpe: hud.dica("Saia da área laranja antes do golpe. Depois contra-ataque.", 3.5)
				else: hud.dica("Agora!  Ataque com %s enquanto aparece ATAQUE!" % Controles.tecla("atacar"), 3.0, "abertura")
		_fase_combate = f
	if jogador.vida < _vida_jogador and f == 2: _apanhou_no_golpe = true
	_vida_jogador = jogador.vida
	if inimigo.vida < _vida_espinheiro:
		if f == 3: hud.dica("Isso!  Observar → evitar → contra-atacar.", 3.5, "acerto")
		_vida_espinheiro = inimigo.vida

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
		_atualizar_objetivo(4.5)
	if hud: _tutorial_combate(); _tutorial_exploracao()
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
