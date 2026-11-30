extends Node2D
## Antecâmara da Fortaleza de Ares (entre os Portões e a arena). Composição própria: corredor abobadado pintado
## (ComfyUI, antecamara_fundo.png) e, à direita, a parede 3D (portao_ares_3d.gd, modelo "antecamara") com a seteira
## onde gira a engrenagem, as polias, os trilhos e a grade. Acertar a engrenagem: ela gira, a corrente estica e a
## grade sobe; a passagem só libera quando a grade passa da altura do herói.
## Uma grade fecha a passagem; o mecanismo que a ergue fica numa seteira atrás de um GUARDA DE ELITE parado no posto.
## - De frente, o escudo do guarda bloqueia a Bênção ("BLOQUEADO!") e a espada (faíscas): ele não cai.
## - Chegando perto, ele prepara uma estocada (mesmo aviso de Ares: faixa + setas + "RECUE"). Quem sai da faixa vê a
##   recuperação: corpo curvado, escudo baixo — a Bênção passa por cima dele, acerta o mecanismo e a grade sobe.
## - É o ciclo da arena (bloqueio pela frente, aviso, abertura na recuperação) antes de enfrentar Ares.
## - Previsível: sempre o mesmo posto, o mesmo alcance e o mesmo tempo; a 1ª estocada demora mais para dar tempo de
##   observar. Errar não custa nada (a magia só some); a estocada tira 1 de vida; morrer recomeça a própria sala.
## - Dica curta (Fácil) só se o jogador demorar ou tiver a magia bloqueada duas vezes.
const CHAO := 574.0
const POSTO := 860.0                         # onde o guarda fica (volta para cá depois de cada estocada)
const MEC := Vector2(902, 448)               # engrenagem na seteira pintada; o alvo cobre a altura da Bênção (pés − 95 = 479)
const GRADE_X := 1056.0                     # frente da grade (colisão), no batente do vão pintado
const GRADE_CENTRO := 1152.0                # centro do vão pintado (grade_antecamara.gd)
const SALA := "res://cenas/areas/antecamara_ares.tscn"
const ARENA := "res://cenas/chefes/chefe_ares.tscn"
const C := "res://assets/cenario/ares/"
const GUARDA := {"nome_exibicao": "Guarda de Elite", "personagem": "inimigo_ares", "vida_maxima": 99, "escala": 0.95,
	"tipo_ataque": "estocada", "escudo_frontal": true, "imune": true, "deixa_passar_magia": true, "velocidade": 0.0,
	"alcance_corpo": 110.0, "avanco_estocada": 140.0, "preparacao": 1.25, "duracao_golpe": 0.3, "recuperacao": 1.8,
	"intervalo": 1.1, "cor_ataque": Color(0.95, 0.3, 0.12, 1)}

var jogador: CharacterBody2D
var guarda: CharacterBody2D
var hud: CanvasLayer
var mecanismo: StaticBody2D
var aberta: bool = false
var _grade_k: float = 0.0          # 0 fechada → 1 erguida
var _giro: float = 0.0
var _flash: float = 0.0
var _t: float = 0.0
var _parede: StaticBody2D
var parede3d: Node2D
var livre: bool = false            # a grade já passou da altura do herói
var _saindo: bool = false
var resultado: String = ""
var bloqueios: int = 0             # testes
var passagens: int = 0             # a magia passou por cima do guarda (testes)
var estocadas: int = 0
var _primeira: bool = true
var _dica_t: float = 0.0
var _dicas: Dictionary = {}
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
	var fundo := Sprite2D.new(); fundo.texture = load(C + "antecamara_fundo_v12.png"); fundo.centered = false; fundo.z_index = -10; add_child(fundo)
	# v12: grade e engrenagem pintadas, recortadas pelo vão e pela seteira da pintura (antes: parede 3D sobreposta)
	parede3d = Node2D.new(); parede3d.set_script(load("res://scripts/grade_antecamara.gd")); parede3d.z_index = -5; add_child(parede3d)
	parede3d.passagem_livre.connect(_passagem_livre)
	var chao := StaticBody2D.new(); chao.position = Vector2(0, CHAO); chao.collision_mask = 6; add_child(chao)
	var col := CollisionShape2D.new(); var rs := RectangleShape2D.new(); rs.size = Vector2(1400, 52); col.shape = rs; col.position = Vector2(640, 26); chao.add_child(col)
	_parede_em(150.0)
	_parede = _parede_em(GRADE_X)      # a grade (some quando ergue)
	mecanismo = StaticBody2D.new(); mecanismo.set_script(load("res://scripts/mecanismo_grade.gd")); mecanismo.position = MEC; add_child(mecanismo)
	mecanismo.acionado.connect(_abrir)
	jogador = load("res://cenas/jogador_referencia.tscn").instantiate(); jogador.position = Vector2(240, CHAO - 54); jogador.z_index = 2; add_child(jogador)
	jogador.ponto_de_retorno = jogador.position; jogador.collision_mask |= 4   # o guarda não deixa passar
	guarda = CharacterBody2D.new(); guarda.set_script(load("res://scripts/chefe.gd"))
	for k in GUARDA: guarda.set(k, GUARDA[k])
	guarda.position = Vector2(POSTO, CHAO - 54); add_child(guarda)
	guarda.tempo = 2.0   # a 1ª estocada só depois de o herói ter tempo de ver o guarda
	guarda.preparando.connect(_preparando); guarda.abriu_guarda.connect(func(): if hud and _primeira: hud.dica("Guarda aberta!", 2.0, "ante_abertura"))
	guarda.bloqueou.connect(func(): bloqueios += 1)
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); hud.name = "HUD"; add_child(hud)
	EstadoTeste.entrar_cena(SALA, "ares")
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima); hud.set_tentativas(EstadoTeste.tentativas)
	jogador.vida_alterada.connect(func(a, m): hud.set_vida(a, m))
	jogador.morreu.connect(_derrota)
	hud.botao_resultado.connect(_continuar)
	hud.pedido_menu.connect(func(): get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn"))
	hud.pedido_reiniciar_area.connect(func(): if EstadoTeste.gastar_tentativa(): get_tree().reload_current_scene() else: get_tree().change_scene_to_file("res://cenas/areas/area03_ares.tscn"))
	Audio.musica("ares"); Audio.ambiente("amb_ares_brasas", -20.0)
	if EstadoTeste.entrada_pendente != "":
		EstadoTeste.entrada_pendente = ""
		hud.entrada(Color(1.0, 0.55, 0.28, 1.0), "Antecâmara", "Uma grade guarda o caminho até Ares")
	hud.mostrar_objetivo("Abra a grade: o mecanismo fica na seteira, atrás do guarda.", 7.0)

func _parede_em(x: float) -> StaticBody2D:
	var p := StaticBody2D.new(); p.position = Vector2(x, 300); var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 700); c.shape = r; p.add_child(c); add_child(p)
	return p

func _preparando() -> void:
	estocadas += 1
	if _primeira and hud: hud.dica("Estocada! Saia da faixa.", 2.5, "ante_estocada")
	if guarda.preparacao > 1.0 and estocadas == 1: pass

func _physics_process(delta: float) -> void:
	_t += delta; _flash = maxf(_flash - delta * 1.5, 0.0)
	if aberta: _grade_k = minf(_grade_k + delta / 1.3, 1.0)
	if is_instance_valid(guarda): passagens = int(guarda.get_meta("passagens", 0))
	if is_instance_valid(guarda) and not aberta:
		# o guarda volta ao posto depois de cada estocada, sempre o mesmo lugar
		if guarda.fase == 0 and absf(guarda.global_position.x - POSTO) > 2.0:
			guarda.global_position.x = move_toward(guarda.global_position.x, POSTO, 150.0 * delta)
		if guarda.fase == 3 and _primeira: pass
		if guarda.fase == 0 and estocadas >= 1: _primeira = false
	# dicas só se demorar (Fácil)
	if not aberta and resultado == "" and EstadoTeste.com_dicas():
		_dica_t += delta
		if (bloqueios >= 2 or _dica_t > 14.0) and not _dicas.has("como"):
			_dicas["como"] = true
			hud.dica("Chegue perto para atrair a estocada, saia da faixa e lance a Bênção (%s) enquanto ele se recupera." % Controles.tecla("magia"), 6.0)
	if livre and not _saindo and is_instance_valid(jogador) and jogador.global_position.x > GRADE_X + 20.0: _sair()
	queue_redraw()

func _abrir() -> void:
	if aberta: return
	aberta = true; _flash = 1.0
	Efeitos.tremer(4.0, 0.3)
	parede3d.abrir()   # engrenagem gira → corrente estica → grade sobe (sons na própria peça)
	hud.esconder_dica()
	# o guarda reage: para e olha a grade subindo; quando a passagem libera, recua por ela para dentro da fortaleza
	guarda.contido = true

func _passagem_livre() -> void:
	livre = true
	if is_instance_valid(_parede): _parede.queue_free()
	if is_instance_valid(guarda):
		var tw := create_tween()
		tw.tween_callback(func(): guarda.contido = false; guarda.lado = 1.0; guarda.set_physics_process(false); guarda.sprite.flip_h = false; guarda.sprite.play("andar"))
		tw.tween_property(guarda, "global_position:x", GRADE_CENTRO + 60.0, 1.3)
		tw.parallel().tween_property(guarda, "modulate:a", 0.0, 0.6).set_delay(0.7)
		tw.tween_callback(guarda.queue_free)
	hud.mostrar_objetivo("A grade subiu. Siga até Ares: o escudo dele bloqueia pela frente como o do guarda.", 6.0)

func _sair() -> void:
	_saindo = true; hud.bloquear_pausa = true; jogador.process_mode = Node.PROCESS_MODE_DISABLED
	var c := CanvasLayer.new(); c.layer = 30; add_child(c)
	var f := ColorRect.new(); f.color = Color(0.12, 0.03, 0.02, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(f)
	var tw := create_tween(); tw.tween_property(f, "color:a", 1.0, 0.5)
	tw.tween_callback(func(): EstadoTeste.cena_atual = ARENA; EstadoTeste.salvar(); EstadoTeste.entrada_pendente = "ares"; get_tree().change_scene_to_file(ARENA))

func _derrota() -> void:
	if resultado != "": return
	resultado = "derrota"; hud.bloquear_pausa = true
	if is_instance_valid(guarda): guarda.set_physics_process(false)
	Audio.tocar("derrota")
	await get_tree().create_timer(1.6).timeout
	if EstadoTeste.gastar_tentativa():
		hud.set_tentativas(EstadoTeste.tentativas)
		hud.mostrar_resultado("TENTE NOVAMENTE", "A antecâmara recomeça. Deixe a estocada passar fora da faixa e use a recuperação do guarda.", "Tentar de novo")
	else:
		resultado = "fim_tentativas"; hud.set_tentativas(0)
		hud.mostrar_resultado("AS TENTATIVAS ACABARAM", "A fase recomeça nos Portões, com três tentativas e a vida completa.", "Recomeçar fase")

func _continuar() -> void:
	if resultado == "fim_tentativas": get_tree().change_scene_to_file("res://cenas/areas/area03_ares.tscn")
	else: get_tree().reload_current_scene()

func _draw() -> void:
	if _flash > 0.0: draw_circle(MEC, 40.0 + 80.0 * (1.0 - _flash), Color(1, 0.6, 0.3, 0.5 * _flash))
