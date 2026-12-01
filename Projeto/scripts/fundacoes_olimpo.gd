extends Node2D
## Fundações do Olimpo (cena curta entre o elevador de Atlântida e as pontes da Área 09). Ensina o Salto da Maré.
## A corrente do elevador deixa o herói numa plataforma segura (halo calmo). Adiante, um vão: a borda de chegada fica
## mais alta (DESNIVEL) e acesa em dourado. O pulo simples não alcança; o segundo pulo (no ar, PULAR de novo) chega
## com folga. Cair devolve o herói à plataforma do elevador sem perder vida nem tentativa.
## Dica "No ar, aperte <pular> de novo": Fácil no primeiro contato com o vão; Médio e Difícil depois de duas quedas
## (sempre com a tecla configurada).
@export var fundos: Array[Texture2D] = []
@export var proxima_cena: String = "res://cenas/areas/area09_zeus.tscn"
@export var fase_id: String = "zeus"

const TELA := Vector2(1280, 720)
const Y_ELEVADOR := 560.0      # superfície da plataforma do elevador
const BORDA_ELEVADOR := 420.0  # fim da plataforma do elevador (começo do vão)
const VAO := 330.0             # largura do vão (ponto de partida aprovado; ajustado por teste a 30/60 FPS)
const DESNIVEL := 60.0         # a chegada fica mais alta
const QUEDA_Y := 760.0
const SAIDA_X := 1215.0
const TOPO_IMG := 40.0         # linha da colisão na arte da plataforma (meio da face de cima; ver subida_plat_*.png)
var X_CHEGADA: float = BORDA_ELEVADOR + VAO
var Y_CHEGADA: float = Y_ELEVADOR - DESNIVEL

var jogador: CharacterBody2D
var hud: CanvasLayer
var quedas: int = 0
var dica_mostrada: int = 0      # testes: 1 = dica do Salto exibida
var pousos: int = 0             # testes: pousos na borda de chegada
var saltos_usados: int = 0      # testes
var _t: float = 0.0
var _chegou: bool = false
var _saindo: bool = false
var _voltando: bool = false
var _contato: bool = false
var _corrente: float = 1.0      # brilho da corrente do elevador (some depois que o herói chega)
var _bolhas: Array = []

func _enter_tree() -> void:
	for a in [["mover_esquerda", [KEY_A, KEY_LEFT]], ["mover_direita", [KEY_D, KEY_RIGHT]], ["pular", [KEY_SPACE, KEY_W, KEY_UP]], ["atacar", [KEY_J]], ["interagir", [KEY_E]], ["magia", [KEY_K]]]:
		if InputMap.has_action(a[0]): continue
		InputMap.add_action(a[0])
		for k in a[1]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a[0], e)

func _ready() -> void:
	var cam := Camera2D.new(); cam.position = TELA / 2; add_child(cam); cam.make_current()
	var cen := Node2D.new(); cen.z_index = -10; add_child(cen)
	var bg := ColorRect.new(); bg.color = Color(0.55, 0.62, 0.72); bg.size = TELA; cen.add_child(bg)
	if fundos.size() > 0:   # céu de tempestade
		var s := Sprite2D.new(); s.texture = fundos[0]; s.position = TELA / 2; s.scale = TELA / fundos[0].get_size(); cen.add_child(s)
	if fundos.size() > 1:   # o Olimpo, alto e longe: as pontes e o palácio à direita (o destino), menor e esmaecido
		var o := Sprite2D.new(); o.texture = fundos[1]; o.position = Vector2(930, 190); o.scale = Vector2.ONE * 0.62; o.modulate = Color(0.86, 0.9, 1.0, 0.9); cen.add_child(o)
	var nuv := Node2D.new(); nuv.name = "Nuvens"; nuv.z_index = -5; add_child(nuv); nuv.draw.connect(_desenhar_nuvens.bind(nuv))
	_plataforma(0, 60.0, BORDA_ELEVADOR, Y_ELEVADOR)
	_plataforma(3, X_CHEGADA, 1260.0, Y_CHEGADA)
	var luz := Node2D.new(); luz.name = "Luzes"; add_child(luz); luz.draw.connect(_desenhar_luzes.bind(luz))
	for x in [40.0, 1265.0]:   # paredes invisíveis nas pontas
		var p := StaticBody2D.new(); p.position = Vector2(x, 300); var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 900); c.shape = r; p.add_child(c); add_child(p)
	jogador = load("res://cenas/jogador_referencia.tscn").instantiate()
	jogador.assentar_ao_entrar = EstadoTeste.entrada_pendente != "elevador"   # a corrente o ergue de propósito (subida preservada)
	jogador.position = Vector2(200, Y_ELEVADOR); add_child(jogador)
	var frente := Node2D.new(); frente.name = "Frente"; frente.z_index = 5; add_child(frente); frente.draw.connect(_desenhar_frente.bind(frente))
	EstadoTeste.entrar_cena(scene_file_path, fase_id)
	Audio.musica(fase_id)
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); add_child(hud)
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima); hud.set_tentativas(EstadoTeste.tentativas)
	hud.reinicio_gasta_tentativa = false
	hud.pedido_menu.connect(func(): get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn"))
	hud.pedido_reiniciar_area.connect(func(): get_tree().reload_current_scene())
	jogador.vida_alterada.connect(func(a, m): hud.set_vida(a, m))
	jogador.morreu.connect(func(): get_tree().reload_current_scene.call_deferred())
	jogador.get_node("Salto").usou.connect(func(): saltos_usados += 1)
	var veio_do_elevador: bool = EstadoTeste.entrada_pendente == "elevador"
	EstadoTeste.entrada_pendente = ""
	if veio_do_elevador:   # a corrente o deixa na plataforma: surge de baixo, dentro da coluna d'água
		hud.entrada(Color(0.75, 0.9, 1.0, 1.0), "Fundações do Olimpo", "A corrente o deixou sob as pontes do Olimpo")
		jogador.global_position.y = Y_ELEVADOR + 120.0
		jogador.set_physics_process(false); hud.bloquear_pausa = true
		var tw := create_tween(); tw.tween_interval(0.5)
		tw.tween_property(jogador, "global_position:y", Y_ELEVADOR - 2.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): jogador.set_physics_process(true); hud.bloquear_pausa = false; _objetivo())
	else:
		hud.entrada(Color(0.75, 0.9, 1.0, 1.0), "Fundações do Olimpo", "")
		_objetivo.call_deferred()

func _objetivo() -> void:
	hud.mostrar_objetivo("Alcance a borda dourada: as pontes do Olimpo começam do outro lado do vão.", 6.0)

## Plataforma de mármore com raios dourados (subida_plat_N.png). A colisão fica em TOPO_IMG da arte.
func _plataforma(n: int, x0: float, x1: float, y: float) -> void:
	var corpo := StaticBody2D.new(); corpo.position = Vector2(x0, y); add_child(corpo)
	var larg: float = x1 - x0
	var s := Sprite2D.new(); s.texture = load("res://assets/cenario/zeus/subida_plat_%d.png" % n); s.centered = false
	s.scale = Vector2(larg / s.texture.get_width(), 1.0); s.position = Vector2(0, -TOPO_IMG); corpo.add_child(s)
	var col := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(larg, 40); col.shape = r; col.position = Vector2(larg / 2, 20); corpo.add_child(col)

func _physics_process(delta: float) -> void:
	_t += delta
	_corrente = move_toward(_corrente, 0.25, delta * 0.25)
	for b in _bolhas: b[0].y -= 90.0 * delta; b[0].x += sin(_t * 4.0 + b[0].y * 0.05) * 0.4; b[1] -= delta * 0.5
	_bolhas = _bolhas.filter(func(b): return b[1] > 0.0)
	if randf() < 0.4 * _corrente: _bolhas.append([Vector2(200 + randf_range(-24, 24), Y_ELEVADOR + 30), 1.0])
	for nome in ["Luzes", "Frente", "Nuvens"]:
		var n := get_node_or_null(nome)
		if n: n.queue_redraw()
	if _saindo or _voltando or not is_instance_valid(jogador): return
	var x: float = jogador.global_position.x
	# primeiro contato com o vão (Fácil): a dica entra antes do primeiro pulo
	if not _contato and jogador.is_on_floor() and x > BORDA_ELEVADOR - 70.0 and x < BORDA_ELEVADOR + 5.0:
		_contato = true
		if EstadoTeste.dificuldade == 0: _dica()
	if jogador.is_on_floor() and x >= X_CHEGADA - 30.0 and absf(jogador.global_position.y - Y_CHEGADA) < 6.0 and not _chegou:
		_chegou = true; pousos += 1
		Efeitos.faiscas(Vector2(maxf(x, X_CHEGADA + 10.0), Y_CHEGADA), Color(1.0, 0.85, 0.45), 14); Audio.tocar("pulo", -10.0)
		hud.esconder_dica()
		print("FUNDACOES pouso t=%.2f quedas=%d saltos=%d x=%.0f margem=%.0f" % [_t, quedas, saltos_usados, x, x - X_CHEGADA])
		hud.mostrar_objetivo("Siga pelas pontes até o Olimpo.", 4.0)
	if jogador.global_position.y > QUEDA_Y: _cair()
	if _chegou and x > SAIDA_X - 30.0 and jogador.is_on_floor(): _sair()

func _dica() -> void:
	if dica_mostrada > 0: return
	dica_mostrada = 1
	hud.dica("No ar, aperte %s de novo — Salto da Maré" % Controles.tecla("pular"), 7.0, "", false, true)

## Caiu no vão: as nuvens devolvem o herói à plataforma do elevador, sem perder vida nem tentativa.
func _cair() -> void:
	_voltando = true; quedas += 1
	print("FUNDACOES queda %d" % quedas)
	Audio.tocar("onda_quebrar", -14.0, 0.05)
	jogador.set_physics_process(false); jogador.velocity = Vector2.ZERO
	var c := CanvasLayer.new(); c.layer = 19; add_child(c)
	var f := ColorRect.new(); f.color = Color(0.92, 0.95, 1.0, 0.0); f.size = TELA; f.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(f)
	var tw := create_tween()
	tw.tween_property(f, "color:a", 0.85, 0.25)
	tw.tween_callback(func():
		jogador.global_position = Vector2(BORDA_ELEVADOR - 150.0, Y_ELEVADOR - 2.0); jogador.assentar()
		jogador.get_node("Visual").scale.x = 1.0)
	tw.tween_property(f, "color:a", 0.0, 0.35)
	tw.tween_callback(func():
		c.queue_free(); jogador.set_physics_process(true); _voltando = false
		if quedas >= 2 and EstadoTeste.dificuldade > 0: _dica())

func _sair() -> void:
	_saindo = true
	EstadoTeste.cena_atual = proxima_cena; EstadoTeste.salvar()
	print("FUNDACOES saida t=%.2f quedas=%d" % [_t, quedas])
	var c := CanvasLayer.new(); c.layer = 19; add_child(c)
	var f := ColorRect.new(); f.color = Color(1.0, 0.95, 0.82, 0.0); f.size = TELA; c.add_child(f)
	var tw := create_tween(); tw.tween_property(f, "color:a", 1.0, 0.6)
	tw.tween_callback(func(): EstadoTeste.entrada_pendente = "fundacoes"; get_tree().change_scene_to_file(proxima_cena))

# ---------- desenho ----------
func _desenhar_nuvens(n: Node2D) -> void:   # mar de nuvens abaixo das plataformas: a altura aparece
	for k in 26:
		var x: float = fmod(k * 61.0 + _t * (6.0 + (k % 3) * 3.0), TELA.x + 200.0) - 100.0
		var y: float = 650.0 + (k % 4) * 18.0 + sin(_t * 0.7 + k) * 4.0
		var r: float = 60.0 + (k % 5) * 14.0
		n.draw_circle(Vector2(x, y), r, Color(0.93, 0.95, 1.0, 0.55))
	n.draw_rect(Rect2(0, 700, TELA.x, 30), Color(0.93, 0.95, 1.0, 0.8))

func _desenhar_luzes(n: Node2D) -> void:
	# corrente do elevador: coluna d'água e luz subindo das nuvens até a plataforma; esmaece depois da chegada
	var a: float = _corrente
	for i in 4: n.draw_rect(Rect2(200 - 40 + i * 9, Y_ELEVADOR - 330, 80 - i * 18, 330), Color(0.6, 0.88, 1.0, (0.05 + 0.04 * i) * a))
	for b in _bolhas:
		n.draw_arc(b[0], 3.0, 0, TAU, 10, Color(0.95, 1, 1, 0.7 * b[1] * a), 1.2, true)
	# halo calmo da plataforma segura
	var pulso: float = 0.5 + 0.5 * sin(_t * 1.6)
	var c := Vector2(240, Y_ELEVADOR + 4)
	var halo := PackedVector2Array()
	for k in 33: halo.append(c + Vector2(cos(TAU * k / 32.0) * 120.0, sin(TAU * k / 32.0) * 14.0))
	n.draw_colored_polygon(halo, Color(0.6, 0.9, 1.0, 0.1 + 0.06 * pulso))

func _desenhar_frente(n: Node2D) -> void:
	# borda de chegada acesa em dourado: sempre visível (é o alvo do salto), pulsa mais forte enquanto não se chega
	var y: float = Y_CHEGADA + 2.0
	var forca: float = 0.55 if _chegou else 0.75 + 0.25 * sin(_t * 3.0)
	n.draw_line(Vector2(X_CHEGADA + 4, y), Vector2(X_CHEGADA + 120, y), Color(1.0, 0.82, 0.38, forca), 4.0, true)
	n.draw_line(Vector2(X_CHEGADA + 4, y - 1), Vector2(X_CHEGADA + 4, y + 58), Color(1.0, 0.82, 0.38, forca * 0.8), 3.0, true)
	for k in 3:
		var s := Vector2(X_CHEGADA + 18 + k * 34, y - 6 - 4.0 * sin(_t * 2.0 + k))
		n.draw_circle(s, 2.4, Color(1.0, 0.92, 0.6, forca))
	# quina da plataforma do elevador: brilho frio (de onde se pula)
	n.draw_line(Vector2(BORDA_ELEVADOR - 60, Y_ELEVADOR + 2), Vector2(BORDA_ELEVADOR - 4, Y_ELEVADOR + 2), Color(0.85, 0.97, 1.0, 0.45), 2.0, true)
