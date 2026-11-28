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
var _jorro: float = 9.0  # tempo desde a última onda (jorro da fonte)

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
var _espuma: Array = []      # [x, vida] — espuma que fica na plataforma depois que a onda passa e vai baixando
var _marca_espuma: float = 0.0
var passo_mostrado: int = 0  # testes: quantas vezes o aviso ofereceu o Passo junto do PULE!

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
	for i in fundos.size():  # água do fundo ondulando devagar (mais calma que nas Ruínas) e fundo um pouco mais escuro
		var t: Texture2D = fundos[i]
		var s := Sprite2D.new(); s.texture = t; s.position = TELA / 2; s.scale = Vector2(TELA.x / t.get_width(), TELA.y / t.get_height()); cen.add_child(s)
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/mar_vivo.gdshader")
		m.set_shader_parameter("area", Vector4(0.0, 0.3, 1.0, 1.0)); m.set_shader_parameter("forca", 0.55); m.set_shader_parameter("escurecer", 0.2 if i == 0 else 0.14)
		m.set_shader_parameter("tingir", Vector4(0.18, 0.42, 0.58, 0.3))  # mais perto do mar, mais fundo: azul de entardecer
		s.material = m
		# outro enquadramento da mesma ruína: aproxima o mar e a escadaria (canto de baixo à direita) — outro lugar
		s.scale *= 1.3; s.position = Vector2(TELA.x / 2 - 0.3 * TELA.x * 0.25, TELA.y / 2 - 0.3 * TELA.y / 2)
	for i in PLATAFORMAS.size():
		_plataforma(i, PLATAFORMAS[i][0], PLATAFORMAS[i][1], PLATAFORMAS[i][2])
	var dest := Node2D.new(); dest.name = "Destaques"; add_child(dest)  # quina molhada das plataformas + marcas de ponto seguro
	dest.draw.connect(_desenhar_destaques.bind(dest))
	var portal_t: Sprite2D = load("res://scripts/tripo_provisorio.gd").sprite("portal_atlantida", Vector2(PORTAL_X, PLATAFORMAS[3][2] + 4.0), 175.0)
	if portal_t != null: add_child(portal_t)   # provisório Tripo v017: entrada de Atlântida atrás do redemoinho do mergulho
	_altar()  # altar pintado (concha de pedra, tridente de bronze, rochas) — os efeitos de água vêm por cima
	var fonte := Node2D.new(); fonte.name = "Fonte"; add_child(fonte)  # fonte das ondas (por cima da plataforma longa)
	fonte.draw.connect(_desenhar_fonte.bind(fonte))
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
	hud.lembrar_poder.call_deferred()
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
	s.scale = Vector2.ONE * (larg / s.texture.get_width()); s.position = Vector2(0, 3)
	var nome_t: String = "plataforma_longa" if i == LONGA else "plataforma_curta"
	var quina: float = 26.6 if i == LONGA else 43.3   # quina frontal do topo no PNG (px), medida no render
	var tp: Texture2D = _tripo_tex(nome_t)
	if tp != null and i == LONGA:   # provisório Tripo v017: a laje fina por cima; a base pintada continua por baixo
		var kl: float = larg / tp.get_width()
		var laje := Sprite2D.new(); laje.texture = tp; laje.centered = false; laje.scale = Vector2.ONE * kl; laje.position = Vector2(0, 4.0 - quina * kl)
		corpo.add_child(s); corpo.add_child(laje); s = null
	elif tp != null:   # provisório Tripo v017: quina frontal do topo na linha da colisão; a base desce até a água
		var k: float = larg / tp.get_width(); var ky: float = maxf(k, (AGUA_Y + 10.0 - y + quina * k) / tp.get_height())
		s.texture = tp; s.scale = Vector2(k, ky); s.position = Vector2(0, 4.0 - quina * ky)
	if s != null: corpo.add_child(s)
	var col := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(larg, 40); col.shape = r; col.position = Vector2(larg / 2, 20); corpo.add_child(col)

## Água translúcida na frente das bases + espuma decorativa (baixa, cinza-clara e achatada: não se confunde com a crista
## da onda perigosa, que fica em cima da plataforma, com contorno escuro e crista branca alta).
func _desenhar_agua_frente(n: Node2D) -> void:
	n.draw_rect(Rect2(0, AGUA_Y + 4, TELA.x, TELA.y - AGUA_Y), Color(0.05, 0.3, 0.48, 0.45))
	for p in PLATAFORMAS:
		var y: float = AGUA_Y + 4
		if p[2] + 115.0 < AGUA_Y: continue  # base não toca a água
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
	_t += delta; _jorro += delta
	for nome in ["Fonte", "Destaques"]:
		var fn := get_node_or_null(nome)
		if fn: fn.queue_redraw()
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
		_mergulhar()
	_mostrar_pule = _perigo_onda()
	_marca_espuma -= delta
	if _marca_espuma <= 0.0:
		_marca_espuma = 0.07
		for n in get_children():
			if n is Area2D and "direcao" in n and n.get("_dissipando") != null and n._dissipando < 0.0: _espuma.append([n.global_position.x - n.direcao * 30.0, 1.0])
	for e in _espuma: e[1] -= delta / 1.4
	_espuma = _espuma.filter(func(e): return e[1] > 0.0)
	queue_redraw(); if has_node("AguaFrente"): $AguaFrente.queue_redraw()

## Saída: o herói mergulha no portal — a água sobe da base da tela com bolhas e cobre tudo; a arena abre com o nome
## do lugar ("Abismo de Atlântida") numa cor de água funda: muda de lugar, não só de cenário.
func _mergulhar() -> void:
	var c := CanvasLayer.new(); c.layer = 19; add_child(c)
	var agua := ColorRect.new(); agua.color = Color(0.03, 0.2, 0.34, 0.0); agua.size = TELA; agua.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(agua)
	var tw := create_tween().set_parallel()
	tw.tween_property(jogador, "modulate:a", 0.0, 0.5)
	tw.tween_property(agua, "color:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	for i in 18:
		var b := ColorRect.new(); b.size = Vector2(6, 6) * randf_range(0.6, 1.6); b.color = Color(0.85, 0.95, 1, 0.7)
		b.position = Vector2(PORTAL_X + randf_range(-80, 80), 560 + randf_range(0, 80)); c.add_child(b)
		tw.tween_property(b, "position:y", b.position.y - randf_range(250, 520), 0.8).set_delay(randf() * 0.2)
	EstadoTeste.entrada_pendente = "cupula_poseidon"
	tw.chain().tween_callback(func(): get_tree().change_scene_to_file(proxima_cena))

## Silhuetas legíveis: brilho molhado na quina de cada plataforma; nas plataformas seguras (sem ondas) uma concha
## clara gravada na pedra e um halo calmo — ponto de espera. A longa (perigosa) não tem marca.
func _desenhar_destaques(n: Node2D) -> void:
	if not EstadoTeste.com_dicas(): return  # destaques de caminho e textos de ajuda: só no Fácil
	for i in PLATAFORMAS.size():
		var p: Array = PLATAFORMAS[i]
		var y: float = p[2] + 4.0
		var brilho: float = 0.28 + 0.1 * sin(_t * 1.5 + i)
		n.draw_line(Vector2(p[0] + 6, y), Vector2(p[1] - 6, y), Color(0.85, 0.97, 1.0, brilho), 2.0, true)
		var px: float = p[0] + fmod(_t * 60.0 + i * 90.0, p[1] - p[0])  # reflexo correndo pela quina
		n.draw_line(Vector2(px - 14, y), Vector2(px + 14, y), Color(1, 1, 1, 0.35), 2.0, true)
		if i == LONGA: continue
		var c := Vector2((p[0] + p[1]) / 2.0, p[2] + 14.0)
		var pulso: float = 0.5 + 0.5 * sin(_t * 2.0 + i)
		var halo := PackedVector2Array()
		for a in 25: halo.append(c + Vector2(cos(TAU * a / 24.0) * 30.0, sin(TAU * a / 24.0) * 6.0))
		n.draw_colored_polygon(halo, Color(0.5, 0.9, 1.0, 0.08 + 0.06 * pulso))
		for k in 5:  # concha: leque de 5 raias
			var ang: float = PI + PI * (k + 0.5) / 5.0
			n.draw_line(c + Vector2(0, 3), c + Vector2(cos(ang) * 11.0, sin(ang) * 6.0 + 3), Color(0.9, 0.98, 1.0, 0.45 + 0.25 * pulso), 1.5, true)
		n.draw_arc(c + Vector2(0, 3), 11.0, PI, TAU, 12, Color(0.9, 0.98, 1.0, 0.45 + 0.25 * pulso), 1.5, true)

func _anunciar() -> void:
	_anunciando = true; Audio.tocar("aviso_carga", -14.0); Audio.tocar("onda_acumular", -7.0)
	if EstadoTeste.poder_atual() == "hades": hud.dica("Onda chegando! Pule quando o PULE! aparecer — ou atravesse a crista com o Passo (%s)." % Controles.tecla("magia"), 4.5, "onda_travessia")
	else: hud.dica("Onda chegando! Espere o PULE! aparecer sobre você.", 4.0, "onda_travessia")

## O Passo é opção quando o herói tem o poder pronto, está de frente para a onda e o pouso (≈180 px adiante) ainda
## é plataforma longa (antes do altar) — perto da borda ou de costas para a onda, só o pulo.
func passo_possivel() -> bool:
	if not jogador.has_node("Passo"): return false
	var ps: Node = jogador.get_node("Passo")
	if not ps.pronto(): return false
	var p: Array = PLATAFORMAS[LONGA]
	var olha: float = signf(jogador.get_node("Visual").scale.x)
	var pouso: float = jogador.global_position.x + olha * 190.0
	var ok: bool = olha > 0.0 and pouso > p[0] + 10.0 and pouso < p[1] - 60.0
	if ok and _mostrar_pule: passo_mostrado += 1
	return ok

func _lancar_onda() -> void:
	var p: Array = PLATAFORMAS[LONGA]
	var o := Area2D.new(); o.set_script(load("res://scripts/onda.gd"))
	o.direcao = -1.0; o.cor = cor; o.dano = 0; o.altura = 52.0; o.velocidade = velocidade_onda   # crista = topo da colisão (46 px): o pulo passa com folga
	o.x_min = p[0] + 30.0; o.x_max = p[1] + 40.0; o.empurrao = 460.0  # empurra para trás: perto da borda, cai na água (volta à plataforma anterior)
	o.global_position = Vector2(p[1] - 30.0, p[2]); add_child(o)
	o.empurrou.connect(func(): empurroes += 1)
	ondas_lancadas += 1
	Audio.tocar("onda_impacto", -7.0, 0.0); _jorro = 0.0

## Fonte das ondas: altar pintado (assets/cenario/poseidon/fonte_ondas.png) — tridente de bronze sobre uma concha de
## pedra em rochas molhadas. Mesma linguagem da preparação de Poseidon: na contagem a água sobe em espiral até uma
## esfera sobre o tridente e a concha transborda; ao lançar, jorro + anel de espuma e a onda nasce ali.
const FONTE_ALTURA := 185.0   # altura do altar na tela
const FONTE_BORDA := 0.684    # borda da concha (fração da altura da arte)
const FONTE_EIXO := 0.51      # eixo do tridente (fração da largura da arte)

func _altar() -> void:
	var p: Array = PLATAFORMAS[LONGA]
	var fx: float = p[1] - 24.0; var fy: float = p[2] + 9.0
	var s := Sprite2D.new(); s.name = "Altar"; s.texture = load("res://assets/cenario/poseidon/fonte_ondas.png"); s.centered = false
	var eixo: float = FONTE_EIXO; var borda: float = FONTE_BORDA
	var ta: Texture2D = _tripo_tex("altar_tridente")
	if ta != null: s.texture = ta; eixo = 0.495; borda = 0.72   # provisório Tripo v017: eixo do tridente e água da concha
	var esc: float = FONTE_ALTURA / s.texture.get_height(); s.scale = Vector2.ONE * esc
	s.position = Vector2(fx - eixo * s.texture.get_width() * esc, fy - 22.0 - borda * FONTE_ALTURA); add_child(s)

## Modelos provisórios do Tripo (v017), renderizados na câmera do jogo: só com a variável TRIPO_V017=1 (revisão).
## A arte final não muda até a aprovação.
func _tripo_tex(nome: String) -> Texture2D:
	if OS.get_environment("TRIPO_V017") == "": return null
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/cenario/poseidon/tripo_v017/%s.png" % nome))
	return ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null

func _desenhar_fonte(n: Node2D) -> void:
	var p: Array = PLATAFORMAS[LONGA]
	var fx: float = p[1] - 24.0; var fy: float = p[2] + 9.0  # base da bacia sobre a face superior visível da pedra
	var forca: float = clampf(1.0 - _relogio_onda / aviso_onda, 0.0, 1.0) if _anunciando else 0.0
	var nivel: float = 4.0 + 8.0 * forca  # água na bacia sobe na contagem
	n.draw_rect(Rect2(fx - 26, fy - 24 - nivel * 0.3, 52, 3), Color(0.55, 0.85, 1.0, 0.35 + 0.35 * forca))  # a água da concha sobe na contagem
	if forca > 0.0:   # a água se acumula: uma cúpula de água cresce sobre a concha e transborda pelas bordas
		var borda := Vector2(fx, fy - 22.0 - FONTE_BORDA * FONTE_ALTURA * 0.0 - 4.0)
		var rx: float = 30.0 + 10.0 * forca; var ry: float = 4.0 + 22.0 * forca
		var cup := PackedVector2Array()
		for a in 17: cup.append(borda + Vector2(cos(PI + PI * a / 16.0) * rx, sin(PI + PI * a / 16.0) * ry))
		n.draw_colored_polygon(cup, Color(0.2, 0.55, 0.85, 0.35 + 0.3 * forca))
		n.draw_polyline(cup, Color(0.9, 0.98, 1.0, 0.5 + 0.4 * forca), 2.0, true)
		for lado in [-1.0, 1.0]:   # lençóis transbordando e escorrendo até a plataforma
			for i in 4:
				var yy: float = fmod(_t * 90.0 + i * 11.0, 26.0)
				n.draw_line(borda + Vector2(lado * (rx - 2.0), 0), borda + Vector2(lado * (rx + 3.0), 6.0 + yy), Color(0.75, 0.92, 1.0, (0.45 - i * 0.08) * forca), 2.5, true)
	for k in 3:  # borbulhas de sempre (a fonte está viva)
		n.draw_circle(Vector2(fx + 10 * sin(_t * 4 + k * 2.0), fy - 26 - fmod(_t * 30.0 + k * 9.0, 18.0)), 2.5 + forca, Color(0.85, 0.95, 1, 0.55))
	if forca > 0.0:  # espiral de gotas até a esfera sobre o tridente
		var cab := Vector2(fx, fy - 22.0 - FONTE_BORDA * FONTE_ALTURA - 14.0)  # logo acima das pontas do tridente
		for i in 14:
			var f: float = fmod(i / 14.0 + _t * (0.9 + forca), 1.0)
			if f > 0.25 + 0.75 * forca: continue
			var q := Vector2(fx + (24.0 * (1.0 - f)) * sin(_t * 8.0 + i * 1.4), lerpf(fy - 24, cab.y, f))
			n.draw_circle(q, 2.0 + 2.5 * f, Color(0.3, 0.65, 1.0, 0.7))
			n.draw_circle(q + Vector2(-1, -1), 1.0 + f, Color(1, 1, 1, 0.8))
		var rb: float = 6.0 + 16.0 * forca
		for i in 4:
			var a: float = _t * (3.0 + i) + i * 1.6
			n.draw_circle(cab + Vector2(cos(a), sin(a)) * rb * 0.3, rb * (0.7 + 0.08 * i), Color(0.25, 0.6, 0.95, 0.25))
		n.draw_arc(cab, rb * 0.6, _t * 8.0, _t * 8.0 + 2.4, 12, Color(1, 1, 1, 0.8), 2.0, true)
		for i in 5:  # transborda
			n.draw_circle(Vector2(fx - 34 - i * 3.0, fy - 18 + fmod(_t * 60.0 + i * 5.0, 18.0)), 2.0, Color(0.7, 0.9, 1, 0.6 * forca))
	if _jorro < 0.45:  # jorro do lançamento
		var sub: float = _jorro / 0.45
		var c := Vector2(fx - 20, fy)
		for i in 12:
			var ang: float = -PI / 2 + (i / 11.0 - 0.5) * 1.5
			var q := c + Vector2(cos(ang), sin(ang)) * 120.0 * sub * 0.6 + Vector2(0, 80.0 * sub * sub)
			n.draw_circle(q, 4.5 - 2.0 * sub, Color(0.3, 0.65, 1.0, 0.8 * (1.0 - sub)))
			n.draw_circle(q + Vector2(-1, -1), 2.0, Color(1, 1, 1, 0.9 * (1.0 - sub)))
		var pts := PackedVector2Array()
		for i in 25: pts.append(c + Vector2(cos(TAU * i / 24.0) * (20 + 70 * sub), sin(TAU * i / 24.0) * (5 + 8 * sub)))
		n.draw_polyline(pts, Color(1, 1, 1, 0.85 * (1.0 - sub)), 3.0, true)

func _cair_na_agua() -> void:
	quedas += 1
	Audio.tocar("projetil_impacto", -2.0)
	Efeitos.faiscas(Vector2(jogador.global_position.x, AGUA_Y), Color(0.7, 0.9, 1), 18)
	var p: Array = PLATAFORMAS[_ultima]
	jogador.global_position = Vector2(p[0] + 40.0 if _ultima < LONGA else p[0] + 30.0, p[2] - 4.0)
	jogador.velocity = Vector2.ZERO
	hud.dica("Caiu na água: você volta à última plataforma (não gasta tentativa).", 3.0, "agua_travessia")

func _texto(pos: Vector2, txt: String, tam: int, c: Color) -> void:
	if not EstadoTeste.com_dicas(): return  # destaques de caminho e textos de ajuda: só no Fácil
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
	if _anunciando:  # preparação: caminho da onda marcado (fraco) + "ONDA CHEGANDO" na fonte
		var r := Rect2(p[0], fy - 44.0, p[1] - p[0], 44.0)
		draw_rect(r, Color(cor, 0.04 + 0.08 * forca))
		var crista := PackedVector2Array(); var x0: float = r.position.x
		while x0 <= r.end.x:
			crista.append(Vector2(x0, fy - 44.0 + 6.0 * sin(x0 * 0.05 + _t * 9.0))); x0 += 12.0
		draw_polyline(crista, Color(0, 0, 0, 0.3), 6.0, true)
		draw_polyline(crista, Color(0.9, 0.97, 1.0, 0.25 + 0.4 * forca), 2.5, true)
		_texto(Vector2(fx - 40, fy - 178 - 6 * forca), "ONDA CHEGANDO", 18, Color(0.85, 0.95, 1, 0.6 + 0.4 * forca))
	# espuma deixada pela onda: lençol baixo que vai baixando e some (inofensiva)
	var pl: Array = PLATAFORMAS[LONGA]
	for e in _espuma:
		var a: float = e[1]
		draw_set_transform(Vector2(e[0], pl[2] - 1.0), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 14.0 * a + 4.0, Color(0.92, 0.97, 1.0, 0.28 * a))
		draw_set_transform(Vector2.ZERO)
		draw_circle(Vector2(e[0] + 6.0 * sin(e[0]), pl[2] - 2.0 - 3.0 * a), 2.5 * a + 0.5, Color(1, 1, 1, 0.5 * a))
	if _mostrar_pule:  # comando: só com perigo real (onda vindo na direção do jogador e perto)
		_texto(jogador.global_position + Vector2(0, -175), "PULE!", 26, Color(1, 0.95, 0.8))
		_seta_cima(jogador.global_position + Vector2(0, -205))
		if passo_possivel():   # a geometria deixa atravessar em névoa (sobra plataforma do outro lado da onda)
			_texto(jogador.global_position + Vector2(118, -178), "ou %s · Passo" % Controles.tecla("magia"), 17, Color(0.7, 1.0, 0.85))   # ao lado do PULE! (em cima sai da tela no pulo)
	# portal para a cúpula
	var c := Vector2(PORTAL_X, 500); var pulso := 0.5 + 0.5 * sin(_t * 4.0)
	for i in 6:
		draw_arc(c, 40.0 + i * 9.0 + pulso * 6.0, -PI, PI, 48, Color(cor, 0.55 - i * 0.08), 6.0, true)
	draw_rect(Rect2(c.x - 30, c.y - 70, 60, 140), Color(cor, 0.25 + 0.2 * pulso))
