extends Node2D
## Travessia de Poseidon (antes da arena): três plataformas sobre a água. Na plataforma longa, ondas saem da
## fonte à direita, sempre anunciadas (crista branca no chão + espuma + "PULE!" + som). Ensina a ler a crista e o
## momento do pulo antes do chefe. A onda daqui não tira vida: empurra. Cair na água volta à última plataforma
## pisada, sem gastar tentativa.
@export var fundos: Array[Texture2D] = []
@export var proxima_cena: String = "res://cenas/chefes/chefe_poseidon.tscn"
@export var fase_id: String = "poseidon"
@export var cor: Color = Color(0.25, 0.65, 1)
@export var intervalo_ondas: float = 1.9
@export var aviso_onda: float = 0.9
@export var velocidade_onda: float = 260.0

const TELA := Vector2(1280, 720)
const AGUA_Y := 612.0
const PORTAL_X := 1150.0
# plataformas: [x inicial, x final, y da superfície]
const PLATAFORMAS := [[150.0, 330.0, 574.0], [430.0, 560.0, 548.0], [650.0, 960.0, 510.0], [1050.0, 1240.0, 574.0]]
const LONGA := 2  # índice da plataforma com ondas

var jogador: CharacterBody2D
var hud: CanvasLayer
var _ultima: int = 0
var _t: float = 0.0
var _relogio_onda: float = 0.0
var _anunciando: bool = false
var _ondas_ativas: bool = false
var _primeira_feita: bool = false
var _terminou: bool = false
var ondas_lancadas: int = 0
var empurroes: int = 0
var quedas: int = 0

func _enter_tree() -> void:
	for a in [["mover_esquerda", [KEY_A, KEY_LEFT]], ["mover_direita", [KEY_D, KEY_RIGHT]], ["pular", [KEY_SPACE, KEY_W, KEY_UP]], ["atacar", [KEY_J]]]:
		if InputMap.has_action(a[0]): continue
		InputMap.add_action(a[0])
		for k in a[1]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a[0], e)

func _ready() -> void:
	var cam := Camera2D.new(); cam.position = TELA / 2; add_child(cam); cam.make_current()
	var cen := Node2D.new(); cen.z_index = -10; add_child(cen)
	var bg := ColorRect.new(); bg.color = Color(0.03, 0.12, 0.2); bg.size = TELA; cen.add_child(bg)
	for t in fundos:
		var s := Sprite2D.new(); s.texture = t; s.position = TELA / 2; s.scale = Vector2(TELA.x / t.get_width(), TELA.y / t.get_height()); cen.add_child(s)
	var piso: Texture2D = load("res://assets/cenario/poseidon/piso.png")
	for i in PLATAFORMAS.size():
		_plataforma(piso, PLATAFORMAS[i][0], PLATAFORMAS[i][1], PLATAFORMAS[i][2])
	for x in [140.0, 1250.0]:
		var p := StaticBody2D.new(); p.position = Vector2(x, 300); var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 700); c.shape = r; p.add_child(c); add_child(p)
	jogador = load("res://cenas/jogador_referencia.tscn").instantiate()
	jogador.position = Vector2(220, 520); add_child(jogador)
	EstadoTeste.entrar_cena(scene_file_path, fase_id)
	Audio.musica(fase_id)
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); add_child(hud)
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima); hud.set_tentativas(EstadoTeste.tentativas)
	hud.mostrar_objetivo("Atravesse até a cúpula de Atlântida. Na plataforma longa, pule as ondas.", 6.0)
	hud.pedido_menu.connect(func(): get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn"))
	hud.pedido_reiniciar_area.connect(func(): get_tree().reload_current_scene())
	jogador.vida_alterada.connect(func(a, m): hud.set_vida(a, m))
	jogador.morreu.connect(func(): get_tree().reload_current_scene.call_deferred())

## Plataforma: fatia da arte do piso de Poseidon (a borda de cima alinhada à colisão).
func _plataforma(tex: Texture2D, x0: float, x1: float, y: float) -> void:
	var corpo := StaticBody2D.new(); corpo.position = Vector2(x0, y); corpo.collision_mask = 6; add_child(corpo)
	var esc: float = 0.727; var topo: float = 32.0
	var larg: float = x1 - x0
	var s := Sprite2D.new(); s.texture = tex; s.centered = false; s.region_enabled = true
	s.region_rect = Rect2(fmod(x0 * 1.7, tex.get_width() - larg / esc), topo, larg / esc, tex.get_height() - topo)
	s.scale = Vector2(esc, esc); s.position = Vector2(0, 3); corpo.add_child(s)
	var col := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(larg, 40); col.shape = r; col.position = Vector2(larg / 2, 20); corpo.add_child(col)

func _physics_process(delta: float) -> void:
	_t += delta
	if _terminou or not is_instance_valid(jogador): return
	# última plataforma pisada (ponto de retorno)
	if jogador.is_on_floor():
		for i in PLATAFORMAS.size():
			var p: Array = PLATAFORMAS[i]
			if jogador.global_position.x >= p[0] and jogador.global_position.x <= p[1] and absf(jogador.global_position.y - p[2]) < 8:
				_ultima = i
	if jogador.global_position.y > AGUA_Y + 40:
		_cair_na_agua()
	# ondas: começam quando o jogador chega perto (da 2ª plataforma dá para assisti-las passando e escolher o momento);
	# cada uma é anunciada por aviso_onda segundos antes de sair da fonte.
	if not _ondas_ativas:
		_ondas_ativas = true; _relogio_onda = aviso_onda + 0.6  # ondas desde o início: dá para observá-las antes de chegar
	else:
		_relogio_onda -= delta
		if not _anunciando and _relogio_onda <= aviso_onda: _anunciar()
		if _relogio_onda <= 0.0:
			_anunciando = false; _relogio_onda = intervalo_ondas; _lancar_onda()
	if jogador.global_position.x > PORTAL_X - 30 and jogador.is_on_floor():
		_terminou = true; EstadoTeste.salvar(); Audio.tocar("portal_abre")
		print("TRAVESSIA fim t=%.1fs quedas=%d empurroes=%d ondas=%d" % [_t, quedas, empurroes, ondas_lancadas])
		get_tree().change_scene_to_file(proxima_cena)
	queue_redraw()

func _anunciar() -> void:
	_anunciando = true; Audio.tocar("aviso_carga", -8.0)
	hud.dica("Crista branca no chão = onda chegando. PULE quando ela estiver perto!", 4.0, "onda_travessia")

func _lancar_onda() -> void:
	var p: Array = PLATAFORMAS[LONGA]
	var o := Area2D.new(); o.set_script(load("res://scripts/onda.gd"))
	o.direcao = -1.0; o.cor = cor; o.dano = 0; o.altura = 44.0; o.velocidade = velocidade_onda
	o.x_min = p[0] + 30.0; o.x_max = p[1] + 40.0; o.empurrao = 460.0  # empurra para trás: perto da borda, cai na água (volta à plataforma anterior)
	o.global_position = Vector2(p[1] - 30.0, p[2]); add_child(o)
	o.empurrou.connect(func(): empurroes += 1)
	ondas_lancadas += 1
	Audio.tocar("golpe_inimigo", -6.0, 0.0)

func _cair_na_agua() -> void:
	quedas += 1
	Audio.tocar("projetil_impacto", -2.0)
	Efeitos.faiscas(Vector2(jogador.global_position.x, AGUA_Y), Color(0.7, 0.9, 1), 18)
	var p: Array = PLATAFORMAS[_ultima]
	jogador.global_position = Vector2(p[0] + 40.0 if _ultima < LONGA else p[0] + 30.0, p[2] - 4.0)
	jogador.velocity = Vector2.ZERO
	hud.dica("Caiu na água: você volta à última plataforma (não gasta tentativa).", 3.0, "agua_travessia")

func _draw() -> void:
	# água (abaixo das plataformas)
	draw_rect(Rect2(0, AGUA_Y, TELA.x, TELA.y - AGUA_Y), Color(0.05, 0.28, 0.45, 0.62))
	for i in 4:
		var pts := PackedVector2Array(); var y := AGUA_Y + 6 + i * 22
		for x in range(0, 1300, 20): pts.append(Vector2(x, y + 4 * sin(x * 0.03 + _t * (2.0 + i) + i)))
		draw_polyline(pts, Color(0.7, 0.9, 1, 0.35 - i * 0.07), 3.0 - i * 0.5, true)
	# fonte das ondas na ponta direita da plataforma longa
	var p: Array = PLATAFORMAS[LONGA]
	var fx: float = p[1] - 22.0; var fy: float = p[2]
	var forca: float = 0.0
	if _anunciando: forca = clampf(1.0 - _relogio_onda / aviso_onda, 0.0, 1.0)
	for k in 3:
		draw_circle(Vector2(fx + 6 * sin(_t * 5 + k), fy - 10 - k * 12 - 18 * forca), 6 + 3 * forca - k, Color(0.85, 0.95, 1, 0.5 + 0.4 * forca))
	if _anunciando:  # aviso = mesma linguagem da arena: faixa baixa, crista ondulada, espuma, "PULE!"
		var r := Rect2(p[0], fy - 44.0, p[1] - p[0], 44.0)
		draw_rect(r, Color(cor, 0.05 + 0.12 * forca))
		var crista := PackedVector2Array(); var x0: float = r.position.x
		while x0 <= r.end.x:
			crista.append(Vector2(x0, fy - 44.0 + 6.0 * sin(x0 * 0.05 + _t * 9.0))); x0 += 12.0
		draw_polyline(crista, Color(0, 0, 0, 0.45), 7.0, true)
		draw_polyline(crista, Color(0.9, 0.97, 1.0, 0.45 + 0.5 * forca), 3.0, true)
		var f: Font = UiEstilo.fonte_titulo(800); var txt := "PULE!"
		var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var tp := Vector2(r.get_center().x - w / 2, fy - 70)
		draw_string_outline(f, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0.05, 0.03, 0.02))
		draw_string(f, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.95, 0.8, 0.5 + 0.5 * forca))
	# portal para a cúpula
	var c := Vector2(PORTAL_X, 500); var pulso := 0.5 + 0.5 * sin(_t * 4.0)
	for i in 6:
		draw_arc(c, 40.0 + i * 9.0 + pulso * 6.0, -PI, PI, 48, Color(cor, 0.55 - i * 0.08), 6.0, true)
	draw_rect(Rect2(c.x - 30, c.y - 70, 60, 140), Color(cor, 0.25 + 0.2 * pulso))
