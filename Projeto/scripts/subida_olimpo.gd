extends Node2D
## Subida ao Olimpo (entre a área 09 e a arena de Zeus): uma escadaria de mármore que sobe das nuvens até o
## patamar diante do palácio, onde fica o portal. Começa no pé da escada (seguro), de onde se vê o primeiro raio
## cair no meio dos degraus (demonstração). Depois, enquanto o jogador está nos degraus, Zeus marca o chão onde ele
## está e o raio cai após o aviso: é preciso ler a marca e sair dela. Raio = 1 de vida. Sem vãos: não há queda.
## Sem vida = gasta 1 tentativa da fase (volta ao pé da escada); sem tentativas, a fase recomeça na área 09.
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
## Escadaria (assets/cenario/zeus/escadaria.png, arte em 3/4): posição/escala na tela e o caminho dos pés,
## medido no contorno da arte (pé no meio dos degraus): rampa A→B e patamar B→C.
const ESCADA_POS := Vector2(140, 220)
const ESCADA_ESC := 0.8
const CAMINHO := [Vector2(250, 736.7), Vector2(917.7, 313.6), Vector2(1270, 313.6)]
const PE_DA_ESCADA_X := 520.0   # antes disto: pé da escada (seguro, de onde se vê o raio de demonstração)
const PATAMAR_X := 917.7        # depois disto: patamar do palácio (seguro, portal)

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
		if i > 0:  # pontes do fundo afastadas (não parecem caminho); o templo perto da saída fica nítido
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/distancia_subida.gdshader"); s.material = m
	var nuv := Node2D.new(); nuv.name = "Nuvens"; nuv.z_index = -9; add_child(nuv)  # banco de nuvens sob as plataformas do meio
	nuv.draw.connect(_desenhar_nuvens.bind(nuv))
	_escadaria(cen)
	var dest := Node2D.new(); dest.name = "Destaques"; add_child(dest)  # quinas caminháveis e pontos de pouso
	dest.draw.connect(_desenhar_destaques.bind(dest))
	for x in [380.0, 1250.0]:
		var p := StaticBody2D.new(); p.position = Vector2(x, 300); var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 900); c.shape = r; p.add_child(c); add_child(p)
	jogador = load("res://cenas/jogador_referencia.tscn").instantiate()
	jogador.position = Vector2(430, _y_caminho(430.0) - 40.0); add_child(jogador)
	EstadoTeste.entrar_cena(scene_file_path, fase_id)
	Audio.musica(fase_id)
	var amb := Node2D.new(); amb.set_script(load("res://scripts/ambiente_fase.gd")); amb.modo = "zeus"; add_child(amb)
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); add_child(hud)
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima); hud.set_tentativas(EstadoTeste.tentativas)
	hud.lembrar_poder.call_deferred()
	hud.mostrar_objetivo("Suba a escadaria até o portal do palácio. Observe o primeiro raio daqui: a marca no chão mostra onde ele cai.", 7.0)
	hud.pedido_menu.connect(func(): get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn"))
	hud.pedido_reiniciar_area.connect(_reiniciar_area)
	hud.botao_resultado.connect(_continuar)
	jogador.vida_alterada.connect(func(a, m): hud.set_vida(a, m))
	jogador.morreu.connect(_derrota)

func _escadaria(cen: Node2D) -> void:
	var s := Sprite2D.new(); s.texture = load("res://assets/cenario/zeus/escadaria.png"); s.centered = false
	s.position = ESCADA_POS; s.scale = Vector2.ONE * ESCADA_ESC; cen.add_child(s)  # atrás das nuvens: a escada sobe delas
	var corpo := StaticBody2D.new(); corpo.collision_mask = 6; add_child(corpo)
	for k in CAMINHO.size() - 1:
		var c := CollisionShape2D.new(); var seg := SegmentShape2D.new(); seg.a = CAMINHO[k]; seg.b = CAMINHO[k + 1]; c.shape = seg; corpo.add_child(c)

## y do chão (caminho dos pés) num x da tela.
func _y_caminho(x: float) -> float:
	for k in CAMINHO.size() - 1:
		var a: Vector2 = CAMINHO[k]; var b: Vector2 = CAMINHO[k + 1]
		if x <= b.x or k == CAMINHO.size() - 2: return lerpf(a.y, b.y, clampf((x - a.x) / (b.x - a.x), 0.0, 1.0))
	return CAMINHO[-1].y

## Trecho onde o jogador está: 0 pé da escada, 1 e 2 degraus (metade de baixo/de cima), 3 patamar do palácio.
func _plataforma_do_jogador() -> int:
	var x: float = jogador.global_position.x
	if x < PE_DA_ESCADA_X: return 0
	if x >= PATAMAR_X: return 3
	return 1 if x < (PE_DA_ESCADA_X + PATAMAR_X) / 2.0 else 2

func _physics_process(delta: float) -> void:
	_t += delta
	if resultado != "" or not is_instance_valid(jogador) or jogador.derrotado: return
	if jogador.is_on_floor():
		var i := _plataforma_do_jogador()
		if i >= 0: _ultima = i
	if jogador.global_position.y > QUEDA_Y: _cair()  # (sem vãos na escadaria: só por segurança)
	_relogio -= delta
	if _relogio <= 0.0:
		var alvo := _escolher_alvo()
		if alvo != Vector2.INF:
			_raio(alvo); _relogio = preparacao_raio + intervalo_raio
		else: _relogio = 0.3
	if jogador.global_position.x > PORTAL_X - 30 and _ultima == 3 and jogador.is_on_floor():
		resultado = "vitoria"; EstadoTeste.salvar(); Audio.tocar("portal_abre")
		print("SUBIDA fim t=%.1fs raios=%d acertos=%d quedas=%d" % [_t, raios, acertos, quedas])
		EstadoTeste.entrada_pendente = "trono_zeus"  # a arena abre com o nome do lugar e o feixe no trono
		get_tree().change_scene_to_file(proxima_cena)
	queue_redraw()
	for nome in ["Nuvens", "Destaques"]: get_node(nome).queue_redraw()

## Primeiro raio: demonstração no meio da 1ª plataforma (o jogador ainda no patamar seguro).
## Depois: onde o jogador está, se ele estiver numa plataforma de subida (1 e 2) ou no ar sobre elas.
func _escolher_alvo() -> Vector2:
	if not _demo_feita:
		_demo_feita = true
		hud.dica("Marca no chão = o raio vai cair ALI. Saia da marca antes do clarão.", 4.5, "raio_subida", true)
		var xd: float = PE_DA_ESCADA_X + 140.0
		return Vector2(xd, _y_caminho(xd))
	var x: float = jogador.global_position.x
	if x >= PE_DA_ESCADA_X - 20.0 and x < PATAMAR_X:
		var xa: float = clampf(x, PE_DA_ESCADA_X + 20.0, PATAMAR_X - 30.0)
		return Vector2(xa, _y_caminho(xa))
	return Vector2.INF

func _raio(pos: Vector2) -> void:
	var r := Node2D.new(); r.set_script(load("res://scripts/raio_marcado.gd"))
	r.preparacao = preparacao_raio; r.position = pos; add_child(r)
	move_child(r, jogador.get_index())  # por cima das plataformas, atrás do herói (o herói continua visível no clarão)
	r.caiu.connect(func(ac): if ac: acertos += 1)
	raios += 1

func _cair() -> void:
	quedas += 1
	var xr: float = [430.0, 600.0, 760.0, 1000.0][_ultima]
	jogador.global_position = Vector2(xr, _y_caminho(xr) - 30.0); jogador.velocity = Vector2.ZERO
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

## Nuvens: banco denso sob as plataformas do meio (a altura aparece: abaixo delas só céu), mais ralo nas pontas.
var _puf: GradientTexture2D

func _desenhar_nuvens(n: Node2D) -> void:
	if _puf == null:  # tufo macio (gradiente radial): nuvem pintada, não bolhas
		var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_puf = GradientTexture2D.new(); _puf.gradient = g; _puf.fill = GradientTexture2D.FILL_RADIAL
		_puf.fill_from = Vector2(0.5, 0.5); _puf.fill_to = Vector2(1.0, 0.5); _puf.width = 128; _puf.height = 128
	for camada in 3:
		for i in 18:
			var base_x: float = 300.0 + i * 42.0
			var x: float = base_x + fmod(_t * (5.0 + camada * 4.0) + i * 17.0, 70.0) - 35.0
			var meio: float = clampf(1.0 - absf(base_x - 680.0) / 440.0, 0.0, 1.0)   # mais denso sob as plataformas do meio
			var y: float = 610.0 + camada * 38.0 + 12.0 * sin(i * 1.9 + _t * 0.3)
			var r: float = (70.0 + 30.0 * sin(i * 2.7 + camada)) * (0.75 + 0.45 * meio)
			var c := Color(0.95, 0.93, 0.98, (0.32 + 0.16 * camada) * (0.25 + 0.75 * meio))
			if camada == 0: c = Color(1.0, 0.93, 0.82, c.a)  # topo das nuvens pega a luz quente
			n.draw_texture_rect(_puf, Rect2(x - r, y - r * 0.62, r * 2, r * 1.24), false, c)

## Lugares seguros: halo calmo no pé da escada e no patamar do palácio; um brilho dourado corre pelos degraus.
func _desenhar_destaques(n: Node2D) -> void:
	if not EstadoTeste.com_dicas(): return  # destaques de caminho e textos de ajuda: só no Fácil
	for c in [Vector2(450.0, _y_caminho(450.0) + 6.0), Vector2(1010.0, CAMINHO[2].y + 6.0)]:
		var halo := PackedVector2Array()
		for a in 25: halo.append(c + Vector2(cos(TAU * a / 24.0) * 40.0, sin(TAU * a / 24.0) * 7.0))
		n.draw_colored_polygon(halo, Color(1.0, 0.9, 0.6, 0.12 + 0.05 * sin(_t * 2.0)))
	var f: float = fmod(_t * 0.25, 1.0)
	var px: float = lerpf(PE_DA_ESCADA_X, PATAMAR_X, f)
	n.draw_circle(Vector2(px, _y_caminho(px) + 4.0), 3.0, Color(1, 0.95, 0.75, 0.5 * sin(f * PI)))

func _draw() -> void:
	var c := Vector2(PORTAL_X, CAMINHO[2].y - 73.0); var pulso := 0.5 + 0.5 * sin(_t * 4.0)  # portal no topo
	for i in 6:
		draw_arc(c, 40.0 + i * 9.0 + pulso * 6.0, -PI, PI, 48, Color(cor, 0.55 - i * 0.08), 6.0, true)
	draw_rect(Rect2(c.x - 30, c.y - 70, 60, 140), Color(cor, 0.25 + 0.2 * pulso))
