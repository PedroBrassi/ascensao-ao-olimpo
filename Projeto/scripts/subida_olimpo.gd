extends Node2D
## Subida ao Olimpo (entre a área 09 e a arena de Zeus): três plataformas subindo até o portal.
## Começa num patamar seguro, de onde se vê o primeiro raio cair na 1ª plataforma (demonstração).
## Depois, enquanto o jogador está numa plataforma de subida, Zeus marca o chão onde ele está e o raio cai
## após o aviso: é preciso ler a marca e sair dela. Raio = 1 de vida. Queda nas nuvens = 1 de vida e volta à
## última plataforma pisada (regra diferente da travessia de Poseidon, explicada na tela). Sem vida = gasta
## 1 tentativa da fase (volta ao começo da subida); sem tentativas, a fase recomeça na área 09.
@export var fundos: Array[Texture2D] = []
@export var proxima_cena: String = "res://cenas/chefes/chefe_zeus.tscn"
@export var fase_id: String = "zeus"
@export var inicio_fase: String = "res://cenas/areas/area09_zeus.tscn"
@export var cor: Color = Color(1, 0.85, 0.3)
@export var preparacao_raio: float = 1.0
@export var intervalo_raio: float = 1.3

const TELA := Vector2(1280, 720)
const QUEDA_Y := 700.0
const PORTAL_X := 1175.0
# plataformas: [x inicial, x final, y da superfície]; 0 = patamar seguro, 3 = topo com o portal (seguro)
const PLATAFORMAS := [[140.0, 330.0, 574.0], [430.0, 610.0, 515.0], [690.0, 920.0, 450.0], [970.0, 1240.0, 385.0]]

var jogador: CharacterBody2D
var hud: CanvasLayer
var resultado: String = ""
var _ultima: int = 0
var _t: float = 0.0
var _relogio: float = 1.0
var _demo_feita: bool = false
var raios: int = 0
var acertos: int = 0
var quedas: int = 0

func _enter_tree() -> void:
	for a in [["mover_esquerda", [KEY_A, KEY_LEFT]], ["mover_direita", [KEY_D, KEY_RIGHT]], ["pular", [KEY_SPACE, KEY_W, KEY_UP]], ["atacar", [KEY_J]], ["interagir", [KEY_E]]]:
		if InputMap.has_action(a[0]): continue
		InputMap.add_action(a[0])
		for k in a[1]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a[0], e)

func _ready() -> void:
	var cam := Camera2D.new(); cam.position = TELA / 2; add_child(cam); cam.make_current()
	var cen := Node2D.new(); cen.z_index = -10; add_child(cen)
	var bg := ColorRect.new(); bg.color = Color(0.08, 0.07, 0.15); bg.size = TELA; cen.add_child(bg)
	for i in fundos.size():
		var t: Texture2D = fundos[i]
		var s := Sprite2D.new(); s.texture = t; s.position = TELA / 2; s.scale = Vector2(TELA.x / t.get_width(), TELA.y / t.get_height()); cen.add_child(s)
		if i > 0: s.modulate = Color(0.62, 0.62, 0.78, 0.5)  # pontes do fundo afastadas: não parecem caminho
	for i in PLATAFORMAS.size(): _plataforma(i)
	for x in [130.0, 1250.0]:
		var p := StaticBody2D.new(); p.position = Vector2(x, 300); var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 900); c.shape = r; p.add_child(c); add_child(p)
	jogador = load("res://cenas/jogador_referencia.tscn").instantiate()
	jogador.position = Vector2(200, 520); add_child(jogador)
	EstadoTeste.entrar_cena(scene_file_path, fase_id)
	Audio.musica(fase_id)
	var amb := Node2D.new(); amb.set_script(load("res://scripts/ambiente_fase.gd")); amb.modo = "zeus"; add_child(amb)
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); add_child(hud)
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima); hud.set_tentativas(EstadoTeste.tentativas)
	hud.mostrar_objetivo("Suba até o portal. Observe o primeiro raio daqui: a marca no chão mostra onde ele cai.", 7.0)
	hud.pedido_menu.connect(func(): get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn"))
	hud.pedido_reiniciar_area.connect(_reiniciar_area)
	hud.botao_resultado.connect(_continuar)
	jogador.vida_alterada.connect(func(a, m): hud.set_vida(a, m))
	jogador.morreu.connect(_derrota)

func _plataforma(i: int) -> void:
	var p: Array = PLATAFORMAS[i]
	var corpo := StaticBody2D.new(); corpo.position = Vector2(p[0], p[2]); corpo.collision_mask = 6; add_child(corpo)
	var larg: float = p[1] - p[0]
	var s := Sprite2D.new(); s.texture = load("res://assets/cenario/zeus/subida_plat_%d.png" % i); s.centered = false
	s.scale = Vector2.ONE * (larg / s.texture.get_width()); s.position = Vector2(0, 3); corpo.add_child(s)
	var col := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(larg, 40); col.shape = r; col.position = Vector2(larg / 2, 20); corpo.add_child(col)

func _plataforma_do_jogador() -> int:
	var x: float = jogador.global_position.x
	for i in PLATAFORMAS.size():
		var p: Array = PLATAFORMAS[i]
		if x >= p[0] - 10 and x <= p[1] + 10 and absf(jogador.global_position.y - p[2]) < 12: return i
	return -1

func _physics_process(delta: float) -> void:
	_t += delta
	if resultado != "" or not is_instance_valid(jogador) or jogador.derrotado: return
	if jogador.is_on_floor():
		var i := _plataforma_do_jogador()
		if i >= 0: _ultima = i
	if jogador.global_position.y > QUEDA_Y: _cair()
	_relogio -= delta
	if _relogio <= 0.0:
		var alvo := _escolher_alvo()
		if alvo != Vector2.INF:
			_raio(alvo); _relogio = preparacao_raio + intervalo_raio
		else: _relogio = 0.3
	if jogador.global_position.x > PORTAL_X - 30 and _ultima == 3 and jogador.is_on_floor():
		resultado = "vitoria"; EstadoTeste.salvar(); Audio.tocar("portal_abre")
		print("SUBIDA fim t=%.1fs raios=%d acertos=%d quedas=%d" % [_t, raios, acertos, quedas])
		get_tree().change_scene_to_file(proxima_cena)
	queue_redraw()

## Primeiro raio: demonstração no meio da 1ª plataforma (o jogador ainda no patamar seguro).
## Depois: onde o jogador está, se ele estiver numa plataforma de subida (1 e 2) ou no ar sobre elas.
func _escolher_alvo() -> Vector2:
	if not _demo_feita:
		_demo_feita = true
		hud.dica("Marca no chão = o raio vai cair ALI. Saia da marca antes do clarão.", 4.5, "raio_subida")
		var p1: Array = PLATAFORMAS[1]
		return Vector2((p1[0] + p1[1]) / 2.0, p1[2])
	var x: float = jogador.global_position.x
	for i in [1, 2]:
		var p: Array = PLATAFORMAS[i]
		if x >= p[0] - 30 and x <= p[1] + 30:
			return Vector2(clampf(x, p[0] + 45.0, p[1] - 45.0), p[2])
	return Vector2.INF

func _raio(pos: Vector2) -> void:
	var r := Node2D.new(); r.set_script(load("res://scripts/raio_marcado.gd"))
	r.preparacao = preparacao_raio; r.cor = cor; r.position = pos; add_child(r)
	r.caiu.connect(func(ac): if ac: acertos += 1)
	raios += 1

func _cair() -> void:
	quedas += 1
	var p: Array = PLATAFORMAS[_ultima]
	jogador.global_position = Vector2(p[0] + 40.0, p[2] - 4.0); jogador.velocity = Vector2.ZERO
	hud.dica("Queda nas nuvens: −1 de vida e volta à última plataforma. Sem vida, gasta 1 tentativa.", 4.0, "queda_subida")
	jogador._protecao = 0.0
	jogador.receber_dano(1)

func _derrota() -> void:
	if resultado != "": return
	resultado = "derrota"; hud.bloquear_pausa = true
	Audio.tocar("derrota")
	await get_tree().create_timer(1.5).timeout
	if EstadoTeste.gastar_tentativa():
		hud.set_tentativas(EstadoTeste.tentativas)
		hud.mostrar_resultado("TENTE NOVAMENTE", "Restam %d tentativas nesta fase. A subida recomeça do patamar seguro." % EstadoTeste.tentativas, "Recomeçar subida")
	else:
		resultado = "fim_tentativas"; hud.set_tentativas(0)
		hud.mostrar_resultado("AS TENTATIVAS ACABARAM", "A fase recomeça na entrada do Olimpo, com três tentativas.", "Recomeçar fase")

func _reiniciar_area() -> void:
	if EstadoTeste.gastar_tentativa(): get_tree().reload_current_scene()
	else: get_tree().change_scene_to_file(inicio_fase)

func _continuar() -> void:
	if resultado == "fim_tentativas": get_tree().change_scene_to_file(inicio_fase)
	else: get_tree().reload_current_scene()

func _draw() -> void:
	var c := Vector2(PORTAL_X, 312); var pulso := 0.5 + 0.5 * sin(_t * 4.0)  # portal no topo
	for i in 6:
		draw_arc(c, 40.0 + i * 9.0 + pulso * 6.0, -PI, PI, 48, Color(cor, 0.55 - i * 0.08), 6.0, true)
	draw_rect(Rect2(c.x - 30, c.y - 70, 60, 140), Color(cor, 0.25 + 0.2 * pulso))
