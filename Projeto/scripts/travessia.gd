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
	for a in [["mover_esquerda", [KEY_A, KEY_LEFT]], ["mover_direita", [KEY_D, KEY_RIGHT]], ["pular", [KEY_SPACE, KEY_W, KEY_UP]], ["atacar", [KEY_J]], ["interagir", [KEY_E]]]:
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
	for i in PLATAFORMAS.size():
		_plataforma(i, PLATAFORMAS[i][0], PLATAFORMAS[i][1], PLATAFORMAS[i][2])
	var frente := Node2D.new(); frente.name = "AguaFrente"; add_child(frente)  # água e espuma por cima das bases
	frente.draw.connect(_desenhar_agua_frente.bind(frente))
	for x in [140.0, 1250.0]:
		var p := StaticBody2D.new(); p.position = Vector2(x, 300); var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 700); c.shape = r; p.add_child(c); add_child(p)
	jogador = load("res://cenas/jogador_referencia.tscn").instantiate()
	jogador.position = Vector2(220, 520); add_child(jogador)
	EstadoTeste.entrar_cena(scene_file_path, fase_id)
	Audio.musica(fase_id)
	var amb := Node2D.new(); amb.set_script(load("res://scripts/ambiente_fase.gd")); amb.modo = "poseidon"
	for p in PLATAFORMAS: amb.bordas.append([p[0] + 6.0, AGUA_Y + 2.0]); amb.bordas.append([p[1] - 6.0, AGUA_Y + 2.0])
	add_child(amb)
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); add_child(hud)
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima); hud.set_tentativas(EstadoTeste.tentativas)
	hud.reinicio_gasta_tentativa = false  # reiniciar a travessia é grátis (volta ao começo do trecho)
	hud.mostrar_objetivo("Atravesse até a cúpula de Atlântida. Na plataforma longa, pule as ondas.", 6.0)
	hud.pedido_menu.connect(func(): get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn"))
	hud.pedido_reiniciar_area.connect(func(): get_tree().reload_current_scene())
	jogador.vida_alterada.connect(func(a, m): hud.set_vida(a, m))
	jogador.morreu.connect(func(): get_tree().reload_current_scene.call_deferred())

## Plataforma: arte do piso de Poseidon com laterais e base quebradas (ferramentas/cenarios/plataformas_travessia.py).
## O topo da imagem é a superfície: alinhado com a colisão.
func _plataforma(i: int, x0: float, x1: float, y: float) -> void:
	var corpo := StaticBody2D.new(); corpo.position = Vector2(x0, y); corpo.collision_mask = 6; add_child(corpo)
	var larg: float = x1 - x0
	var s := Sprite2D.new(); s.texture = load("res://assets/cenario/poseidon/travessia_plat_%d.png" % i); s.centered = false
	s.scale = Vector2.ONE * (larg / s.texture.get_width()); s.position = Vector2(0, 3); corpo.add_child(s)
	var col := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(larg, 40); col.shape = r; col.position = Vector2(larg / 2, 20); corpo.add_child(col)

## Água translúcida na frente das bases + espuma decorativa (baixa, cinza-clara e achatada: não se confunde com a crista
## da onda perigosa, que fica em cima da plataforma, com contorno escuro e crista branca alta).
func _desenhar_agua_frente(n: Node2D) -> void:
	n.draw_rect(Rect2(0, AGUA_Y + 4, TELA.x, TELA.y - AGUA_Y), Color(0.05, 0.3, 0.48, 0.45))
	for p in PLATAFORMAS:
		var y: float = AGUA_Y + 4
		if p[2] + 100.0 < AGUA_Y: continue  # base não toca a água
		var x: float = p[0] - 14.0
		var k := 0
		while x < p[1] + 14.0:  # espuma irregular e achatada (elipses de tamanhos e alturas variados)
			var r := fmod(sin(k * 12.9898 + p[0]) * 43758.5453, 1.0); r = absf(r)
			var bal: float = sin(_t * (1.6 + r) + k * 1.7)
			var rx: float = 7.0 + 9.0 * r; var ry: float = 2.0 + 1.5 * r
			var pts := PackedVector2Array()
			for a in 13: pts.append(Vector2(x + cos(TAU * a / 12.0) * rx, y + 1.5 * bal + sin(TAU * a / 12.0) * ry))
			n.draw_colored_polygon(pts, Color(0.85, 0.92, 0.96, 0.25 + 0.25 * r))
			x += 8.0 + 10.0 * r; k += 1
		for lado in [p[0] - 4.0, p[1] + 4.0]:  # respingo nas quinas
			n.draw_circle(Vector2(lado, y - 3 - 3 * absf(sin(_t * 3.0 + lado))), 5.0, Color(0.9, 0.95, 1, 0.5))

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
	_mostrar_pule = _perigo_onda()
	queue_redraw(); if has_node("AguaFrente"): $AguaFrente.queue_redraw()

func _anunciar() -> void:
	_anunciando = true; Audio.tocar("aviso_carga", -8.0)
	hud.dica("Onda chegando! Espere o PULE! aparecer sobre você.", 4.0, "onda_travessia")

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

func _texto(pos: Vector2, txt: String, tam: int, c: Color) -> void:
	var f: Font = UiEstilo.fonte_titulo(800)
	var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string_outline(f, pos - Vector2(w / 2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 7, Color(0.05, 0.03, 0.02))
	draw_string(f, pos - Vector2(w / 2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)

func _seta_cima(c: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -14), c + Vector2(12, 2), c + Vector2(-12, 2)]), Color(1, 0.95, 0.8))
	draw_rect(Rect2(c.x - 4, c.y + 2, 8, 10), Color(1, 0.95, 0.8))

## Perigo para o jogador: alguma onda vindo na direção dele, ainda não passou, e o contato está a ≤ JANELA_PULE s
## (considera a velocidade da onda + a do jogador indo de encontro a ela). Fica oculto na plataforma segura.
const JANELA_PULE := 0.7
var _mostrar_pule: bool = false
func _perigo_onda() -> bool:
	var p: Array = PLATAFORMAS[LONGA]
	var jx: float = jogador.global_position.x; var jy: float = jogador.global_position.y
	if jx < p[0] - 20 or jx > p[1] + 20 or jy < p[2] - 70 or jy > p[2] + 30: return false
	for n in get_children():
		if not (n is Area2D and "direcao" in n): continue
		var frente: float = n.global_position.x + n.direcao * 35.0
		var gap: float = (jx - n.direcao * 25.0 - frente) * n.direcao  # distância da frente da onda até o lado do jogador
		var passou: bool = (n.global_position.x - n.direcao * 35.0 - (jx + n.direcao * 25.0)) * n.direcao > 0.0
		if passou: continue
		# se o jogador está indo de encontro à onda, conta a velocidade máxima dele (ele está acelerando)
		var indo: bool = jogador.velocity.x * -n.direcao > 20.0
		var aprox: float = n.velocidade + (jogador.velocidade_maxima if indo else 0.0)
		if gap / maxf(aprox, 1.0) <= JANELA_PULE: return true
	if _anunciando:  # onda que ainda vai sair da fonte: conta o tempo que falta para ela sair
		var frente0: float = p[1] - 30.0 - 35.0
		var gap0: float = frente0 - (jx + 25.0)
		if gap0 > -40.0:
			var indo0: bool = jogador.velocity.x > 20.0
			var ttc: float = _relogio_onda + maxf(gap0, 0.0) / (velocidade_onda + (jogador.velocidade_maxima if indo0 else 0.0))
			if ttc <= JANELA_PULE: return true
	return false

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
	if _anunciando:  # preparação: caminho da onda marcado (fraco) + "ONDA CHEGANDO" na fonte
		var r := Rect2(p[0], fy - 44.0, p[1] - p[0], 44.0)
		draw_rect(r, Color(cor, 0.04 + 0.08 * forca))
		var crista := PackedVector2Array(); var x0: float = r.position.x
		while x0 <= r.end.x:
			crista.append(Vector2(x0, fy - 44.0 + 6.0 * sin(x0 * 0.05 + _t * 9.0))); x0 += 12.0
		draw_polyline(crista, Color(0, 0, 0, 0.3), 6.0, true)
		draw_polyline(crista, Color(0.9, 0.97, 1.0, 0.25 + 0.4 * forca), 2.5, true)
		_texto(Vector2(fx - 40, fy - 70 - 6 * forca), "ONDA CHEGANDO", 18, Color(0.85, 0.95, 1, 0.6 + 0.4 * forca))
	if _mostrar_pule:  # comando: só com perigo real (onda vindo na direção do jogador e perto)
		_texto(jogador.global_position + Vector2(0, -175), "PULE!", 26, Color(1, 0.95, 0.8))
		_seta_cima(jogador.global_position + Vector2(0, -205))
	# portal para a cúpula
	var c := Vector2(PORTAL_X, 500); var pulso := 0.5 + 0.5 * sin(_t * 4.0)
	for i in 6:
		draw_arc(c, 40.0 + i * 9.0 + pulso * 6.0, -PI, PI, 48, Color(cor, 0.55 - i * 0.08), 6.0, true)
	draw_rect(Rect2(c.x - 30, c.y - 70, 60, 140), Color(cor, 0.25 + 0.2 * pulso))
