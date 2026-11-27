extends Node2D
## Primeiro desafio do Estige (roteiro aprovado, 27/11): a corrente do rio — a ordem antiga que barra portadores de
## essência — chicoteia o cais num ciclo fixo. Três bloqueios com o Escudo de Ares partem a corrente e liberam o caminho
## (só então as almas aparecem). Ensina o MOMENTO do bloqueio, sem combate.
##  · ciclo de CICLO s: o aviso (anel verde fechando na água, corrente acendendo, faixa na altura do peito) começa
##    AVISO s antes do golpe; o golpe varre a faixa x ZONA; atrás da coluna (x < ZONA.x) não chega.
##  · escudo erguido no golpe → bloqueio firme (o herói finca os pés: sem o recuo dos combates), um elo trinca.
##  · erro → o herói é jogado para trás da coluna; Fácil sem perder vida, Médio/Difícil 1 de vida. Os acertos ficam.
##  · dois erros → dica com a tecla configurada (Fácil). Com 0,9 s de escudo + 1,6 s de recarga o poder está sempre
##    pronto no aviso seguinte, mesmo depois de um bloqueio no último instante segurando até o fim.
signal partida
const CICLO := 3.7
const AVISO := 1.1
const ZONA := Vector2(360.0, 760.0)
const POSTE_X := 772.0
const COLUNA_X := 255.0
const ORIGEM := Vector2(600.0, 470.0)   # onde a corrente sai da água
const TEX_COLUNA := "res://assets/cenario/hades/coluna_quebrada.png"
var arena: Node2D
var jogador: Node2D
var hud: CanvasLayer
var y_chao: float = 655.0
var acertos: int = 0
var erros: int = 0
var golpes: int = 0
var pronto_no_aviso: Array = []      # testes: o Escudo estava pronto no começo de cada aviso?
var quebrada: bool = false
var _t: float = -2.6                  # espera o nome do lugar aparecer
var _fase: float = 0.0                # posição no ciclo
var _chicote: float = 0.0             # 1 = varrendo a faixa
var _brilho: float = 0.0
var _parede: StaticBody2D
var _tex_corrente: Texture2D
var _cacos: Array = []
var _estalo: float = 0.0

func iniciar(a: Node2D) -> void:
	arena = a; jogador = a.jogador; hud = a.hud; y_chao = a.y_chao
	z_index = -1
	_tex_corrente = load("res://assets/cenario/ares/corrente_s41.png")
	var col := Sprite2D.new(); col.z_index = -2
	if ResourceLoader.exists(TEX_COLUNA):
		col.texture = load(TEX_COLUNA); col.scale = Vector2.ONE * (250.0 / col.texture.get_height()); col.position = Vector2(COLUNA_X, y_chao - 122.0)   # mais alta que o herói: abrigo para observar
	add_child(col); col.set_meta("coluna", true)
	if quebrada: return   # já partida (retomada, morte): ficam a coluna e o poste com o toco da corrente
	_parede = StaticBody2D.new(); _parede.position = Vector2(POSTE_X - 6.0, 300)
	var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 760); c.shape = r; _parede.add_child(c); add_child(_parede)
	hud.mostrar_objetivo("Uma corrente do rio barra o cais. Observe de trás da coluna e bloqueie o golpe com o Escudo de Ares.", 8.0)

func _escudo() -> Node: return jogador.get_node_or_null("Escudo")

func _process(d: float) -> void:
	_estalo = maxf(_estalo - d * 2.0, 0.0)
	for k in _cacos:
		k[1].y += 600.0 * d; k[0].position += k[1] * d; k[0].rotation += k[2] * d; k[0].modulate.a = maxf(k[0].modulate.a - d * 0.6, 0.0)
	queue_redraw()
	if quebrada: return
	_t += d
	if _t < 0.0: return
	var antes: float = _fase
	_fase = fmod(_t, CICLO)
	if _fase < antes:   # começou um aviso
		_aviso()
	elif antes == 0.0 and _fase > 0.0 and golpes == 0 and pronto_no_aviso.is_empty(): _aviso()
	if antes < AVISO and _fase >= AVISO: _golpe()
	_brilho = clampf(_fase / AVISO, 0.0, 1.0) if _fase < AVISO else maxf(0.0, 1.0 - (_fase - AVISO) * 3.0)
	_chicote = clampf(1.0 - (_fase - AVISO) / 0.45, 0.0, 1.0) if _fase >= AVISO else 0.0

func _aviso() -> void:
	var e := _escudo()
	pronto_no_aviso.append(e != null and e.disponivel() and e.recarga <= 0.0)
	Audio.tocar("aviso_carga", -12.0, 0.0)

func _golpe() -> void:
	golpes += 1
	Audio.tocar("correntes_irromper", -6.0, 0.05)
	if not is_instance_valid(jogador) or jogador.derrotado: return
	var x: float = jogador.global_position.x
	if x < ZONA.x or x > ZONA.y: return   # atrás da coluna (ou já passou): a corrente não alcança
	var e := _escudo()
	if e and e.erguido() and e.tentar_bloquear(true):   # firma os pés: sem recuo
		acertos += 1; _estalo = 1.0
		jogador._protecao = 0.25
		Efeitos.faiscas(jogador.global_position + Vector2(30, -90), Color(0.5, 1.0, 0.65), 22)
		if acertos >= 3: _partir()
		return
	erros += 1
	if EstadoTeste.dificuldade > 0: jogador.receber_dano(1)
	else: Efeitos.impacto(jogador.global_position + Vector2(0, -90), Color(0.5, 1, 0.6), false); Audio.tocar("jogador_dano", -4.0, 0.0)
	if not jogador.derrotado and jogador.has_method("empurrar"):
		jogador.empurrar(Vector2(-(x - COLUNA_X + 40.0) * 2.6, -180.0), 0.4)   # de volta para trás da coluna
	if erros == 2: hud.dica("%s · segure o Escudo quando o anel fechar" % Controles.tecla("magia"), 6.0, "", false, true)   # em toda dificuldade

func _partir() -> void:
	quebrada = true
	Audio.tocar("correntes_irromper", 0.0, 0.0); Audio.tocar("vidro_partir", -6.0, 0.0); Efeitos.tremer(10.0, 0.4)
	for i in 14:
		var s := Polygon2D.new(); s.polygon = PackedVector2Array([Vector2(-5, -3), Vector2(5, -3), Vector2(5, 3), Vector2(-5, 3)])
		s.color = Color(0.45, 0.9, 0.6, 0.9); s.position = Vector2(lerpf(ZONA.x, POSTE_X, i / 13.0), y_chao - 95.0); add_child(s)
		_cacos.append([s, Vector2(randf_range(-160, 160), randf_range(-260, -60)), randf_range(-9, 9)])
	if is_instance_valid(_parede): _parede.queue_free()
	EstadoTeste.corrente_estige = true; EstadoTeste.salvar()
	partida.emit()

func _draw() -> void:
	if quebrada: _poste(y_chao - 95.0)
	if not quebrada:
		var peito := y_chao - 95.0
		# anel do aviso: fecha sobre a água até o golpe
		if _fase < AVISO and _t >= 0.0:
			var k: float = _fase / AVISO
			var rr: float = lerpf(90.0, 14.0, k)
			var pts := PackedVector2Array()
			for i in 41: pts.append(ORIGEM + Vector2(cos(TAU * i / 40.0) * rr, sin(TAU * i / 40.0) * rr * 0.32))
			draw_polyline(pts, Color(0.5, 1.0, 0.65, 0.35 + 0.6 * k), 3.0, true)
			draw_line(Vector2(ZONA.x, peito), Vector2(ZONA.y, peito), Color(0.5, 1.0, 0.65, 0.12 + 0.25 * k), 18.0)   # faixa do golpe
		# corrente em repouso: da água até o poste (barra o cais); no golpe varre a faixa até a coluna
		var ponta: Vector2 = Vector2(POSTE_X, peito).lerp(Vector2(ZONA.x - 10.0, peito), _chicote)
		var argola := Vector2(POSTE_X - 22.0, peito)
		_corrente(ORIGEM, argola, 0.55 + 0.45 * _brilho)
		if _chicote > 0.0: _corrente(argola, ponta, 1.0)
		_poste(peito)
		for i in 3:   # os três elos que precisam trincar
			var c := Vector2(POSTE_X - 30 + i * 30, peito - 66)
			var rachado: bool = i < acertos
			draw_arc(c, 9.0, 0, TAU, 20, Color(1.0, 0.45, 0.3) if rachado else Color(0.55, 1.0, 0.7, 0.9), 3.0, true)
			if rachado: draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), Color(1, 0.8, 0.6), 2.0)
		if _estalo > 0.0: draw_circle(Vector2(POSTE_X - 30 + (acertos - 1) * 30, peito - 66), 16.0 * _estalo + 6.0, Color(1, 0.9, 0.6, 0.6 * _estalo))

## Poste de amarração do cais: pedra lavrada com cinta e argola de ferro (onde a corrente prende) e sombra de contato.
## Fica também depois que a corrente parte (com um toco de elos pendurado).
func _poste(peito: float) -> void:
	var x := POSTE_X; var base := y_chao
	draw_set_transform(Vector2(x + 6, base + 2), 0.0, Vector2(1.0, 0.22))   # sombra de contato na calçada
	for i in 4: draw_circle(Vector2.ZERO, 56.0 - i * 11.0, Color(0, 0, 0, 0.16 + 0.09 * i))
	draw_set_transform(Vector2.ZERO)
	var pedra := Color(0.34, 0.38, 0.36); var luz := Color(0.58, 0.66, 0.62); var esc := Color(0.05, 0.06, 0.06)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 32, base), Vector2(x + 32, base), Vector2(x + 27, base - 16), Vector2(x - 27, base - 16)]), pedra.darkened(0.15))   # sapata
	draw_colored_polygon(PackedVector2Array([Vector2(x - 21, base - 16), Vector2(x + 21, base - 16), Vector2(x + 17, peito - 34), Vector2(x - 17, peito - 34)]), pedra)   # fuste afunilado
	draw_colored_polygon(PackedVector2Array([Vector2(x - 21, peito - 34), Vector2(x + 21, peito - 34), Vector2(x + 14, peito - 48), Vector2(x - 14, peito - 48)]), luz.darkened(0.1))   # topo chanfrado
	draw_line(Vector2(x - 15, base - 16), Vector2(x - 12, peito - 34), Color(luz, 0.8), 2.0)   # aresta iluminada pela água
	draw_line(Vector2(x + 6, base - 30), Vector2(x + 2, base - 52), Color(esc, 0.7), 1.5)    # rachadura
	for k in 4: draw_rect(Rect2(x - 15, base - 18 - k * 9, 30, 9), Color(0, 0, 0, 0.05 * (4 - k)))   # umidade escurecendo o pé
	draw_rect(Rect2(x - 20, peito - 8, 40, 14), Color(0.12, 0.12, 0.13)); draw_rect(Rect2(x - 20, peito - 8, 40, 3), Color(0.42, 0.42, 0.44, 0.8))   # cinta de ferro
	draw_arc(Vector2(x - 22, peito), 9.0, 0, TAU, 16, esc, 6.0, true); draw_arc(Vector2(x - 22, peito), 9.0, 0, TAU, 16, Color(0.4, 0.42, 0.44), 2.5, true)   # argola
	if quebrada:   # o que sobrou da corrente: três elos pendurados na argola
		for i in 3: draw_arc(Vector2(x - 22, peito + 14 + i * 13), 6.0, 0, TAU, 10, Color(0.45, 0.6, 0.5, 0.8), 2.5, true)

func _corrente(a: Vector2, b: Vector2, brilho: float) -> void:
	var dist := a.distance_to(b); if dist < 2.0: return
	var dir := (b - a) / dist; var n := int(dist / 18.0)
	for i in n:
		var p := a + dir * (i * 18.0 + 9.0)
		var vert: bool = i % 2 == 0
		var w: float = 11.0 if vert else 5.0
		draw_set_transform(p, dir.angle(), Vector2.ONE)
		draw_arc(Vector2.ZERO, 8.0, 0, TAU, 12, Color(0.4, 0.95, 0.6, 0.35 * brilho), w, true)
		draw_arc(Vector2.ZERO, 8.0, 0, TAU, 12, Color(0.75, 1.0, 0.85, 0.9 * brilho), 2.0, true)
	draw_set_transform(Vector2.ZERO)
